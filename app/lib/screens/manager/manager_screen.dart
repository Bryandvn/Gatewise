import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/env.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/ui.dart';
import '../guard/guard_screen.dart';
import '../resident/resident_shell.dart';

class _Person {
  final String id, fullName, role;
  final String? phone, houseId;
  String get displayRole => role;
  _Person(Map<String, dynamic> j) : id = j['id'], fullName = (j['full_name'] ?? '') as String, role = j['role'], phone = j['phone'], houseId = j['house_id'];
}

/// Estate manager: live gate log, levy control, power sales, people and roles.
class ManagerScreen extends StatefulWidget {
  const ManagerScreen({super.key});
  @override
  State<ManagerScreen> createState() => _ManagerScreenState();
}

class _ManagerScreenState extends State<ManagerScreen> {
  int _tab = 0;
  List<GateEvent> _log = [];
  List<House> _houses = [];
  List<_Person> _people = [];
  List<PowerDay> _stats = [];
  RealtimeChannel? _chan;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    if (_chan != null) db.removeChannel(_chan!);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait<dynamic>([
        db
            .from('gate_events')
            .select('*, houses(number)')
            .gte('created_at', startOfToday().toUtc().toIso8601String())
            .order('created_at', ascending: false)
            .limit(200),
        db.from('houses').select().order('number'),
        db.from('profiles').select('id, full_name, phone, role, house_id').order('created_at'),
        db.rpc('manager_power_stats'),
      ]);
      _log = asList(r[0]).map((j) => GateEvent.fromJson(j)).toList();
      _houses = asList(r[1]).map(House.fromJson).toList()..sort((a, b) => _natural(a.number, b.number));
      _people = asList(r[2]).map(_Person.new).toList();
      _stats = r[3] == null ? [] : asList(r[3]).map(PowerDay.fromJson).toList();
      _listen();
      if (mounted) setState(() {});
    } catch (e) {
      toast(friendly(e));
    }
  }

  int _natural(String a, String b) {
    final x = int.tryParse(a), y = int.tryParse(b);
    return x != null && y != null ? x.compareTo(y) : a.compareTo(b);
  }

  void _listen() {
    final eid = app.profile?.estateId;
    if (_chan != null || eid == null) return;
    _chan = db
        .channel('gate-$eid')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'gate_events',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'estate_id', value: eid),
          callback: (p) {
            final ev = p.newRecord;
            if (_log.any((x) => x.id == ev['id'])) return;
            final h = _houses.where((x) => x.id == ev['house_id']).firstOrNull;
            if (mounted) setState(() => _log.insert(0, GateEvent.fromJson(ev, houseNumber: h?.number)));
          },
        )
        .subscribe();
  }

  String _namesFor(String hid) => _people.where((p) => p.houseId == hid && p.role != 'guard').map((p) => p.fullName).join(', ');

  Future<void> _setHouse(House h, {double? owed, bool? blocked}) async {
    final r = House.fromJson(asMap(await db.rpc('manager_set_house', params: {'p_house': h.id, 'p_owed': owed, 'p_blocked': blocked})));
    setState(() {
      h.levyOwed = r.levyOwed;
      h.blocked = r.blocked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_tab) {
      0 => _logTab(),
      1 => _levyTab(),
      2 => _powerTab(),
      _ => _peopleTab(),
    };
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(color: G.em, onRefresh: _load, child: body),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFEAF1ED))),
        ),
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 8),
        child: Row(
          children: [
            for (final (i, l) in ['Log', 'Levy', 'Power', 'People'].indexed)
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() => _tab = i);
                    _load();
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 4),
                    child: Text(
                      l,
                      textAlign: TextAlign.center,
                      style: archivo(size: 13, weight: FontWeight.w600, color: _tab == i ? G.em : const Color(0xFF72827A)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _head(String t) => [Text('${app.estate?.name ?? ''} · Manager', style: archivo(size: 12, color: G.mute)), h2(t, size: 24)];

  Widget _kpis(List<(String, String)> items) => GridView.count(
    crossAxisCount: 2,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.only(top: 14),
    mainAxisSpacing: 10,
    crossAxisSpacing: 10,
    childAspectRatio: 1.9,
    children: [
      for (final (v, l) in items)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: G.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                child: Text(v, style: archivo(size: 24, weight: FontWeight.w800)),
              ),
              Text(l, style: archivo(size: 12, color: G.mute)),
            ],
          ),
        ),
    ],
  );

  Widget _logTab() {
    final ins = _log.where((l) => l.isIn).length, outs = _log.length - ins;
    final owing = _houses.where((h) => h.levyOwed > 0);
    final owedTotal = owing.fold<double>(0, (a, h) => a + h.levyOwed);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        ..._head('Live gate log'),
        _kpis([
          ('$ins', 'Entries today'),
          ('${(ins - outs).clamp(0, 1 << 30)}', 'Visitors inside now'),
          (naira(owedTotal), 'Levy owed · ${owing.length} homes'),
          (naira(_stats.isEmpty ? 0 : _stats.last.total), 'Power sold today'),
        ]),
        GwCard(
          child: Column(
            children: [
              if (_log.isEmpty) const Empty('No entries yet today. New entries appear here live.'),
              for (final (i, l) in _log.indexed)
                Row3(
                  last: i == _log.length - 1,
                  leading: DirTag(l.isIn),
                  title: l.visitorName,
                  subtitle: 'House ${l.houseNumber ?? '?'} · ${l.gate}${l.offline ? ' · offline' : ''}',
                  trailing: Text(timeOf(l.createdAt), style: archivo(size: 13, color: G.mute)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _levyTab() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
    children: [
      ..._head('Levy control'),
      const SizedBox(height: 6),
      muted('Set what each house owes. Switch on to stop a household making new visitor codes.'),
      GwCard(
        child: Column(
          children: [
            if (_houses.isEmpty) const Empty('No houses yet. They appear when residents sign up.'),
            for (final (i, h) in _houses.indexed)
              Row3(
                key: ValueKey(h.id),
                last: i == _houses.length - 1,
                title: 'House ${h.number}',
                subtitle: _namesFor(h.id).isEmpty ? 'No resident yet' : _namesFor(h.id),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 104,
                      child: _OwedField(
                        house: h,
                        onSave: (v) => _setHouse(h, owed: v).then((_) => toast('House ${h.number} now owes ${naira(v)}')).catchError((e) => toast(friendly(e))),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Switch(
                      value: h.blocked,
                      onChanged: (v) => _setHouse(h, blocked: v)
                          .then((_) => toast('House ${h.number} ${h.blocked ? 'blocked from' : 'can now make'} visitor codes'))
                          .catchError((e) => toast(friendly(e))),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      if (_houses.isNotEmpty) ...[
        const SizedBox(height: 12),
        GwButton('Charge ${naira(app.estate?.levyAmount)} levy to every house', tone: Tone.line, onPressed: () async => _chargeAll()),
      ],
    ],
  );

  void _chargeAll() {
    final amt = app.estate?.levyAmount ?? 0;
    showGwSheet(
      context,
      (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          h3('Charge levy to all houses?'),
          const SizedBox(height: 6),
          muted('Adds ${naira(amt)} to what each of the ${_houses.length} houses owes. Houses are not blocked automatically.'),
          const SizedBox(height: 14),
          GwButton(
            'Charge ${_houses.length} houses',
            onPressed: () async {
              for (final h in _houses) {
                await _setHouse(h, owed: h.levyOwed + amt);
              }
              if (ctx.mounted) Navigator.pop(ctx);
              toast('Levy added to every house');
            },
          ),
          const SizedBox(height: 8),
          GwButton('Cancel', tone: Tone.ghost, onPressed: () async => Navigator.pop(ctx)),
        ],
      ),
    );
  }

  Widget _powerTab() {
    final totals = _stats.map((s) => s.total).toList();
    final week = totals.fold<double>(0, (a, b) => a + b);
    final mx = totals.fold<double>(1, (a, b) => b > a ? b : a);
    final count = _stats.fold<int>(0, (a, s) => a + s.purchases);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        ..._head('Power vending'),
        _kpis([(naira(week), 'Sold this week'), ('$count', 'Tokens bought')]),
        GwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              h3('Daily sales'),
              for (final (i, s) in _stats.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Row(
                    children: [
                      SizedBox(width: 44, child: Text(i == _stats.length - 1 ? 'Today' : DateFormat('E').format(s.day), style: archivo(size: 13))),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: Stack(
                            children: [
                              Container(height: 14, color: const Color(0xFFE5EEE9)),
                              FractionallySizedBox(
                                widthFactor: (s.total / mx).clamp(0, 1),
                                child: Container(
                                  height: 14,
                                  decoration: BoxDecoration(color: G.gold, borderRadius: BorderRadius.circular(7)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 80,
                        child: Text(naira(s.total), textAlign: TextAlign.right, style: archivo(size: 13)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _peopleTab() {
    final e = app.estate;
    final me = app.profile!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        ..._head('People'),
        GwCard(
          color: G.mint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              h3('Estate code'),
              GestureDetector(
                onLongPress: () async {
                  await Clipboard.setData(ClipboardData(text: e?.joinCode ?? ''));
                  toast('Estate code copied');
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    e?.joinCode ?? '',
                    style: archivo(size: 30, weight: FontWeight.w800, spacing: 2.4, color: G.em),
                  ),
                ),
              ),
              muted('Residents enter this code when they sign up.', size: 13),
              const SizedBox(height: 10),
              GwButton(
                'Invite residents',
                icon: Icons.chat_rounded,
                tone: Tone.wa,
                onPressed: () => openWhatsApp('Join ${e?.name} on Gatewise: ${Env.apiBase}\nSign up with estate code ${e?.joinCode} and your house number.'),
              ),
            ],
          ),
        ),
        GwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              h3('Everyone'),
              for (final (i, p) in _people.indexed)
                Row3(
                  last: i == _people.length - 1,
                  title: p.fullName.isEmpty ? 'No name yet' : p.fullName,
                  subtitle: [
                    if (_houses.any((h) => h.id == p.houseId)) 'House ${_houses.firstWhere((h) => h.id == p.houseId).number}',
                    prettyPhone(p.phone),
                  ].where((s) => s.isNotEmpty).join(' · '),
                  trailing: p.id == me.id
                      ? const Tag('You')
                      : DropdownButton<String>(
                          value: p.role,
                          underline: const SizedBox(),
                          style: archivo(size: 14, color: G.ink),
                          items: const [
                            DropdownMenuItem(value: 'resident', child: Text('Resident')),
                            DropdownMenuItem(value: 'guard', child: Text('Guard')),
                            DropdownMenuItem(value: 'manager', child: Text('Manager')),
                          ],
                          onChanged: (v) async {
                            if (v == null || v == p.role) return;
                            try {
                              final r = _Person(asMap(await db.rpc('manager_set_role', params: {'p_user': p.id, 'p_role': v})));
                              setState(() => _people[i] = r);
                              toast('${r.fullName.isEmpty ? 'User' : r.fullName} is now a ${r.role}');
                            } catch (e) {
                              toast(friendly(e));
                            }
                          },
                        ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GwButton(
          'Open guard app',
          icon: Icons.shield_outlined,
          onPressed: () async => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GuardScreen())),
        ),
        if (app.house != null) ...[
          const SizedBox(height: 8),
          GwButton(
            'My resident app',
            icon: Icons.home_rounded,
            tone: Tone.line,
            onPressed: () async => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ResidentShell())),
          ),
        ],
        const SizedBox(height: 8),
        GwButton(
          Navigator.of(context).canPop() ? 'Back' : 'Sign out',
          tone: Tone.ghost,
          onPressed: () async {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              await app.signOut();
            }
          },
        ),
      ],
    );
  }
}

/// Amount a house owes. Saves when the manager finishes typing.
class _OwedField extends StatefulWidget {
  final House house;
  final void Function(double) onSave;
  const _OwedField({required this.house, required this.onSave});
  @override
  State<_OwedField> createState() => _OwedFieldState();
}

class _OwedFieldState extends State<_OwedField> {
  late final _c = TextEditingController(text: widget.house.levyOwed > 0 ? widget.house.levyOwed.round().toString() : '');
  @override
  Widget build(BuildContext context) => TextField(
    controller: _c,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    style: archivo(size: 14),
    decoration: const InputDecoration(hintText: '₦0', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
    onSubmitted: (v) => widget.onSave(double.tryParse(v) ?? 0),
    onTapOutside: (_) {
      FocusScope.of(context).unfocus();
      final v = double.tryParse(_c.text) ?? 0;
      if (v != widget.house.levyOwed) widget.onSave(v);
    },
  );
}
