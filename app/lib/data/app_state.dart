import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/ui.dart';
import 'api.dart';
import 'models.dart';

/// Everything the app knows about the signed-in person. Screens listen to it and rebuild.
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState I = AppState._();

  bool booted = false;
  ServerConfig cfg = const ServerConfig();
  Profile? profile;
  Estate? estate;
  House? house;

  double balance = 0, toppedUpMonth = 0;
  List<WalletTx> tx = [];
  List<Pass> passes = [];
  List<Meter> meters = [];
  List<PowerPurchase> buys = [];
  List<GateEvent> visits = [];

  /// Kept between sign up and the OTP screen.
  SignupDraft? signupDraft;

  /// Settings saved on this device. The dark palette and the biometric lock are not built yet,
  /// so these only remember the choice for now.
  bool darkTheme = false, biometric = false;

  RealtimeChannel? _houseChannel;
  StreamSubscription<AuthState>? _authSub;

  Session? get session => db.auth.currentSession;
  bool get profileComplete => profile?.estateId != null && profile?.houseId != null;

  Future<void> boot() async {
    final started = DateTime.now();
    Api.config().then((c) => cfg = c);
    try {
      final prefs = await SharedPreferences.getInstance();
      darkTheme = prefs.getBool(_darkKey) ?? false;
      biometric = prefs.getBool(_bioKey) ?? false;
    } catch (_) {}
    _authSub = db.auth.onAuthStateChange.listen((s) {
      if (s.event == AuthChangeEvent.signedOut) {
        _clear();
        notifyListeners();
      }
    });
    if (session != null) {
      try {
        await enterApp();
      } catch (e) {
        toast(friendly(e));
      }
    }
    final wait = const Duration(milliseconds: 1600) - DateTime.now().difference(started);
    if (!wait.isNegative) await Future.delayed(wait);
    booted = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> loadProfile() async {
    final uid = db.auth.currentUser!.id;
    var row = await db.from('profiles').select().eq('id', uid).maybeSingle();
    if (row == null) {
      // the database trigger that makes the profile can take a moment
      await Future.delayed(const Duration(milliseconds: 800));
      row = await db.from('profiles').select().eq('id', uid).maybeSingle();
    }
    profile = row == null ? null : Profile.fromJson(row);
    if (profile?.estateId == null) {
      estate = null;
      house = null;
      return;
    }
    final e = await db.from('estates').select().eq('id', profile!.estateId!).maybeSingle();
    final h = profile!.houseId == null ? null : await db.from('houses').select().eq('id', profile!.houseId!).maybeSingle();
    estate = e == null ? null : Estate.fromJson(e);
    house = h == null ? null : House.fromJson(h);
  }

  /// Loads what the person needs after sign in. The root screen then picks the right app for their role.
  Future<void> enterApp() async {
    await loadProfile();
    if (profileComplete && profile!.role == 'resident') await loadResident();
    notifyListeners();
  }

  Future<void> loadResident() async {
    final hid = profile?.houseId;
    if (hid == null) return;
    final results = await Future.wait<dynamic>([
      db.rpc('wallet_summary'),
      db.from('wallet_tx').select().order('created_at', ascending: false).limit(50),
      db.from('passes').select().eq('house_id', hid).order('created_at', ascending: false).limit(40),
      db.from('meters').select().order('created_at'),
      db.from('power_purchases').select().order('created_at', ascending: false).limit(20),
      db.from('houses').select().eq('id', hid).maybeSingle(),
      db.from('gate_events').select().eq('house_id', hid).order('created_at', ascending: false).limit(20),
    ]);
    final ws = (results[0] as List).isEmpty ? <String, dynamic>{} : asMap((results[0] as List).first);
    balance = double.tryParse('${ws['balance'] ?? 0}') ?? 0;
    toppedUpMonth = double.tryParse('${ws['topped_up_month'] ?? 0}') ?? 0;
    final hourAgo = DateTime.now().subtract(const Duration(hours: 1));
    tx = asList(results[1]).map(WalletTx.fromJson).where((t) => t.status != 'pending' || t.createdAt.isAfter(hourAgo)).toList();
    passes = asList(results[2]).map(Pass.fromJson).toList();
    meters = asList(results[3]).map(Meter.fromJson).toList();
    buys = asList(results[4]).map(PowerPurchase.fromJson).toList();
    if (results[5] != null) house = House.fromJson(asMap(results[5]));
    visits = asList(results[6]).map((j) => GateEvent.fromJson(j)).toList();
    _listenForVisitors(hid);
    notifyListeners();
  }

  /// Live "your visitor just arrived" alerts.
  void _listenForVisitors(String hid) {
    if (_houseChannel != null) return;
    _houseChannel = db
        .channel('house-$hid')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'gate_events',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'house_id', value: hid),
          callback: (payload) {
            final ev = GateEvent.fromJson(payload.newRecord);
            if (visits.any((v) => v.id == ev.id)) return;
            visits.insert(0, ev);
            toast(ev.isIn ? '${ev.visitorName} just arrived at ${ev.gate}' : '${ev.visitorName} has left the estate');
            notifyListeners();
          },
        )
        .subscribe();
  }

  Future<void> sendOtp(String phone) => db.auth.signInWithOtp(phone: phone, shouldCreateUser: true);

  Future<void> verifyOtp(String phone, String code) async {
    await db.auth.verifyOTP(phone: phone, token: code, type: OtpType.sms);
    await loadProfile();
    final d = signupDraft;
    if (!profileComplete && d != null && d.code.isNotEmpty) {
      await db.rpc(
        'complete_profile',
        params: {
          'p_name': d.name,
          'p_join_code': d.code,
          'p_house': d.house,
          'p_first_name': d.first,
          'p_last_name': d.last,
          'p_email': d.email,
          'p_address': d.address,
          'p_country': d.country,
        },
      );
    }
    await enterApp();
    if (profileComplete) {
      signupDraft = null;
      toast('Welcome to Gatewise, ${profile!.firstName}');
    }
  }

  Future<void> completeProfile(String name, String code, String house) async {
    await db.rpc('complete_profile', params: {'p_name': name, 'p_join_code': code, 'p_house': house});
    await enterApp();
    toast('Welcome to Gatewise, ${profile!.firstName}');
  }

  Future<void> updateProfile({required String first, required String last, required String email, required String address, required String country}) async {
    final row = await db.rpc(
      'update_my_profile',
      params: {'p_first_name': first, 'p_last_name': last, 'p_email': email, 'p_address': address, 'p_country': country},
    );
    profile = Profile.fromJson(asMap(row));
    notifyListeners();
  }

  /// Uploads a new profile photo to the avatars bucket (`avatars/<user id>/...`) and removes the old ones.
  Future<void> setAvatar(Uint8List bytes, String ext) async {
    final uid = db.auth.currentUser!.id;
    final bucket = db.storage.from('avatars');
    final old = await bucket.list(path: uid);
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await bucket.uploadBinary(path, bytes, fileOptions: FileOptions(upsert: true, contentType: ext == 'png' ? 'image/png' : 'image/jpeg'));
    final row = await db.rpc('set_my_avatar', params: {'p_url': bucket.getPublicUrl(path)});
    profile = Profile.fromJson(asMap(row));
    notifyListeners();
    if (old.isNotEmpty) {
      try {
        await bucket.remove([for (final f in old) '$uid/${f.name}']);
      } catch (_) {}
    }
  }

  /// Deletes the sign-in and everything that belongs to it, then signs out.
  Future<void> deleteAccount() async {
    final uid = db.auth.currentUser!.id;
    try {
      final bucket = db.storage.from('avatars');
      final files = await bucket.list(path: uid);
      if (files.isNotEmpty) await bucket.remove([for (final f in files) '$uid/${f.name}']);
    } catch (_) {}
    await db.rpc('delete_my_account');
    await signOut();
  }

  Future<void> setDarkTheme(bool on) async {
    darkTheme = on;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(_darkKey, on);
  }

  Future<void> setBiometric(bool on) async {
    biometric = on;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(_bioKey, on);
  }

  Future<Pass> createPass(String visitor, String kind, int hours) async {
    final p = Pass.fromJson(asMap(await db.rpc('create_pass', params: {'p_visitor': visitor, 'p_kind': kind, 'p_hours': hours})));
    passes.insert(0, p);
    notifyListeners();
    return p;
  }

  Future<void> payLevy() async {
    await db.rpc('pay_levy');
    await loadResident();
  }

  Future<PowerPurchase> buyPower(Meter m, int amount) async {
    final j = await Api.post('buy-power', {'meter_id': m.id, 'amount': amount});
    await loadResident();
    return PowerPurchase.fromJson(j);
  }

  Future<Meter> addMeter(String label, String number, String disco) async {
    final row = await db.from('meters').insert({'user_id': profile!.id, 'label': label, 'meter_number': number, 'disco': disco}).select().single();
    final m = Meter.fromJson(row);
    meters.add(m);
    notifyListeners();
    return m;
  }

  Future<void> signOut() async {
    try {
      await db.auth.signOut();
    } catch (_) {}
    _clear();
    notifyListeners();
  }

  void _clear() {
    final ch = _houseChannel;
    if (ch != null) db.removeChannel(ch);
    _houseChannel = null;
    profile = null;
    estate = null;
    house = null;
    balance = toppedUpMonth = 0;
    tx = [];
    passes = [];
    meters = [];
    buys = [];
    visits = [];
  }
}

final app = AppState.I;

const _darkKey = 'pref_dark_theme', _bioKey = 'pref_biometric';

/// What the person typed on the sign up screen, kept until the OTP is verified.
class SignupDraft {
  final String first, last, email, address, country, house, code;
  const SignupDraft({
    required this.first,
    required this.last,
    required this.email,
    required this.address,
    required this.country,
    required this.house,
    required this.code,
  });
  String get name => '$first $last'.trim();
}

/// Used to close pushed screens when the person signs in or out.
final navKey = GlobalKey<NavigatorState>();
