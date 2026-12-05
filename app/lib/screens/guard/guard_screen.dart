import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/ui.dart';
import 'offline_store.dart';

/// The guard's gate app: type or scan a visitor code, see a big green or red answer, let them in.
/// Works without network by checking a list of passes saved on the phone.
class GuardScreen extends StatefulWidget {
  const GuardScreen({super.key});
  @override
  State<GuardScreen> createState() => _GuardScreenState();
}

class _GuardScreenState extends State<GuardScreen> {
  int _tab = 0;
  String _entry = '';
  bool _online = true, _checking = false;
  int _saved = 0, _queued = 0;
  List<GateEvent> _log = [];
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _counts() async {
    _saved = (await OfflineStore.passes()).length;
    _queued = (await OfflineStore.queue()).length;
  }

  /// Downloads today's passes, uploads offline entries, loads the log.
  Future<void> _refresh({bool announce = false}) async {
    try {
      final list = asList(await db.rpc('guard_offline_list'));
      await OfflineStore.savePasses(list);
      await _syncQueue();
      final rows = await db
          .from('gate_events')
          .select('*, houses(number)')
          .gte('created_at', startOfToday().toUtc().toIso8601String())
          .order('created_at', ascending: false)
          .limit(100);
      _log = asList(rows).map((j) => GateEvent.fromJson(j)).toList();
      _online = true;
    } catch (e) {
      if (isNetworkError(e)) {
        _online = false;
      } else {
        toast(friendly(e));
      }
    }
    await _counts();
    if (mounted) setState(() {});
    if (announce) toast(_online ? 'Online. Saved $_saved passes for offline checks.' : 'Still offline. Using saved passes.');
  }

  Future<void> _syncQueue() async {
    final q = await OfflineStore.queue();
    if (q.isEmpty) return;
    final left = <Map<String, dynamic>>[];
    for (final it in q) {
      try {
        await db.rpc('record_entry', params: {'p_pass': it['pass_id'], 'p_direction': it['dir'], 'p_gate': 'Main gate', 'p_offline': true, 'p_at': it['at']});
      } catch (e) {
        if (isNetworkError(e)) left.add(it);
      }
    }
    await OfflineStore.saveQueue(left);
    final done = q.length - left.length;
    if (done > 0) toast('$done offline ${done == 1 ? 'entry' : 'entries'} uploaded');
  }

  void _key(String k) {
    setState(() {
      if (k == 'C') {
        _entry = '';
      } else if (k == '⌫') {
        if (_entry.isNotEmpty) _entry = _entry.substring(0, _entry.length - 1);
      } else if (_entry.length < 6) {
        _entry += k;
      }
    });
  }

  Future<void> _check(String code) async {
    if (_checking) return;
    setState(() => _checking = true);
    CheckResult r;
    try {
      if (_online) {
        try {
          final rows = asList(await db.rpc('verify_pass', params: {'p_code': code}));
          r = rows.isEmpty ? CheckResult(status: 'invalid') : CheckResult.fromJson(rows.first);
        } catch (e) {
          if (!isNetworkError(e)) rethrow;
          _online = false;
          r = await OfflineStore.check(code);
        }
      } else {
        r = await OfflineStore.check(code);
      }
    } catch (e) {
      toast(friendly(e));
      if (mounted) setState(() => _checking = false);
      return;
    }
    if (!mounted) return;
    setState(() => _checking = false);
    final dir = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _ResultScreen(r: r, code: code),
      ),
    );
    if (dir != null) await _record(r, dir);
    setState(() => _entry = '');
  }

  Future<void> _record(CheckResult r, String dir) async {
    final at = DateTime.now();
    var offline = !_online;
    if (_online) {
      try {
        await db.rpc('record_entry', params: {'p_pass': r.passId, 'p_direction': dir});
      } catch (e) {
        if (!isNetworkError(e)) {
          toast(friendly(e));
          return;
        }
        _online = false;
        offline = true;
      }
    }
    if (offline) await OfflineStore.enqueue(r.passId!, dir, at);
    if (dir == 'in' && r.kind == 'once') await OfflineStore.markUsed(r.passId!, at);
    _log.insert(0, GateEvent.local(visitorName: r.visitorName ?? '', direction: dir, houseNumber: r.houseNumber, offline: offline));
    await _counts();
    setState(() {});
    toast(dir == 'in' ? '${r.visitorName} let in. Host notified in the app.' : '${r.visitorName} exit recorded.');
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const _ScanScreen()));
    if (code == null) return;
    setState(() => _entry = code);
    await _check(code);
  }

  Future<void> _exit() async {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      await app.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pushed = Navigator.of(context).canPop();
    return Theme(
      data: Theme.of(context).copyWith(scaffoldBackgroundColor: G.gBg),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Focus(
            focusNode: _focus,
            autofocus: true,
            onKeyEvent: (_, e) {
              if (_tab != 0 || e is! KeyDownEvent) return KeyEventResult.ignored;
              final ch = e.character;
              if (ch != null && RegExp(r'^\d$').hasMatch(ch)) {
                _key(ch);
                return KeyEventResult.handled;
              }
              if (e.logicalKey == LogicalKeyboardKey.backspace) {
                _key('⌫');
                return KeyEventResult.handled;
              }
              if (e.logicalKey == LogicalKeyboardKey.enter && _entry.length == 6) {
                _check(_entry);
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: _tab == 0 ? _verifyView() : _logView(),
          ),
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF111816),
            border: Border(top: BorderSide(color: G.gLine)),
          ),
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 8),
          child: Row(
            children: [
              _navBtn('Verify', _tab == 0, () => setState(() => _tab = 0)),
              _navBtn("Today's log", _tab == 1, () {
                setState(() => _tab = 1);
                _refresh();
              }),
              _navBtn(pushed ? 'Back' : 'Sign out', false, _exit),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navBtn(String label, bool on, VoidCallback onTap) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: archivo(size: 13, weight: FontWeight.w600, color: on ? G.gold : G.gMute),
        ),
      ),
    ),
  );

  Widget _verifyView() {
    final note = !_online
        ? 'No network. Checking against $_saved saved passes. ${_queued > 0 ? '$_queued entries will upload when back online.' : 'Entries upload when back online.'}'
        : _queued > 0
        ? '$_queued offline entries waiting to upload.'
        : null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Main gate',
                    style: archivo(size: 20, weight: FontWeight.w700, color: Colors.white),
                  ),
                  Text('Guard: ${app.profile?.fullName ?? ''}', style: archivo(size: 13, color: G.gMute)),
                ],
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () => _refresh(announce: true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: _online ? const Color(0xFF103B22) : const Color(0xFF3D2F05), borderRadius: BorderRadius.circular(99)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: _online ? const Color(0xFF5BE08F) : G.gold, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _online ? 'Online' : 'Offline',
                      style: archivo(size: 13, weight: FontWeight.w700, color: _online ? const Color(0xFF5BE08F) : G.gold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(note, style: archivo(size: 14, color: G.gold)),
          ),
        Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: G.gPanel, borderRadius: BorderRadius.circular(18)),
          child: Text(
            _entry.isEmpty ? '······' : _entry.padRight(6, '·'),
            textAlign: TextAlign.center,
            style: archivo(size: 44, weight: FontWeight.w800, spacing: 7, color: _entry.isEmpty ? const Color(0xFF4B5955) : Colors.white),
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.8,
          children: [
            for (final k in ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', '⌫'])
              Material(
                color: G.gKey,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _key(k),
                  child: Center(
                    child: k == '⌫'
                        ? const Icon(Icons.backspace_outlined, color: Colors.white, semanticLabel: 'Delete')
                        : Text(
                            k,
                            style: archivo(size: 28, weight: FontWeight.w600, color: Colors.white),
                          ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _bigBtn(_checking ? 'Checking…' : 'Check code', G.gold, G.goldInk, _entry.length == 6 && !_checking ? () => _check(_entry) : null),
        const SizedBox(height: 8),
        _bigBtn('Scan QR', G.gKey, Colors.white, _scan, icon: Icons.qr_code_scanner_rounded),
      ],
    );
  }

  Widget _logView() {
    final ins = _log.where((l) => l.isIn).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            h2('Today at the gate', size: 24, color: Colors.white),
            Text('$ins in', style: archivo(color: G.gMute)),
          ],
        ),
        const SizedBox(height: 8),
        if (_log.isEmpty) const Empty('No entries yet today.', color: G.gMute),
        for (final (i, l) in _log.indexed)
          Row3(
            last: i == _log.length - 1,
            lineColor: G.gLine,
            leading: DirTag(l.isIn),
            title: l.visitorName,
            titleColor: Colors.white,
            subColor: G.gMute,
            subtitle: 'House ${l.houseNumber ?? '?'} · ${l.gate}${l.offline ? ' · offline' : ''}',
            trailing: Text(timeOf(l.createdAt), style: archivo(size: 13, color: G.gMute)),
          ),
      ],
    );
  }
}

Widget _bigBtn(String label, Color bg, Color fg, VoidCallback? onTap, {IconData? icon}) => Opacity(
  opacity: onTap == null ? .45 : 1,
  child: Material(
    color: bg,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: SizedBox(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, color: fg, size: 24), const SizedBox(width: 8)],
            Text(
              label,
              style: archivo(size: 19, weight: FontWeight.w800, color: fg),
            ),
          ],
        ),
      ),
    ),
  ),
);

/// Full-screen green (let in) or red (denied). Pops with 'in', 'out' or null.
class _ResultScreen extends StatelessWidget {
  final CheckResult r;
  final String code;
  const _ResultScreen({required this.r, required this.code});

  @override
  Widget build(BuildContext context) {
    final ok = r.valid;
    const big = {'valid': 'Valid', 'used': 'Used', 'expired': 'Expired', 'revoked': 'Revoked', 'invalid': 'Invalid'};
    final why = switch (r.status) {
      'used' => 'One-time pass already used${r.usedAt != null ? ' at ${timeOf(r.usedAt!)}' : ''}.',
      'expired' => 'Pass ended ${r.validUntil != null ? dateTime(r.validUntil!) : ''}.',
      'revoked' => 'The host cancelled this pass.',
      _ => 'This code is not on the estate list.',
    };
    final canExit = r.status == 'used' || (r.kind == 'window' && r.passId != null);
    return Scaffold(
      backgroundColor: ok ? G.ok : G.bad,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 116,
                  height: 116,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), shape: BoxShape.circle),
                  child: Icon(ok ? Icons.check_rounded : Icons.close_rounded, size: 64, color: Colors.white),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(99)),
                  child: Text(
                    ok ? 'Access granted' : 'Access denied',
                    style: archivo(size: 14, weight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                big[r.status] ?? 'Invalid',
                textAlign: TextAlign.center,
                style: archivo(size: 76, weight: FontWeight.w800, color: Colors.white, spacing: -3.8, height: .95),
              ),
              const SizedBox(height: 12),
              if (r.visitorName != null) ...[
                Text(
                  r.visitorName!,
                  textAlign: TextAlign.center,
                  style: archivo(size: 26, weight: FontWeight.w700, color: Colors.white),
                ),
                Text(
                  'Visiting House ${r.houseNumber} · ${r.hostName}',
                  textAlign: TextAlign.center,
                  style: archivo(size: 19, color: Colors.white),
                ),
              ] else
                Text(
                  'Code $code',
                  textAlign: TextAlign.center,
                  style: archivo(size: 24, weight: FontWeight.w700, color: Colors.white),
                ),
              const SizedBox(height: 8),
              Text(
                '${ok ? (r.kind == 'once' ? 'One-time pass' : 'Valid until ${dateTime(r.validUntil!)}') : why}${r.offline ? ' · checked offline' : ''}',
                textAlign: TextAlign.center,
                style: archivo(size: 15, color: Colors.white.withValues(alpha: .9)),
              ),
              const SizedBox(height: 22),
              if (ok)
                _bigBtn('Let in', Colors.white, G.okInk, () => Navigator.pop(context, 'in'))
              else if (canExit)
                _bigBtn('Record exit', Colors.white, const Color(0xFFB51D21), () => Navigator.pop(context, 'out')),
              const SizedBox(height: 8),
              _bigBtn('Back', Colors.black.withValues(alpha: .2), Colors.white, () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanScreen extends StatefulWidget {
  const _ScanScreen();
  @override
  State<_ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<_ScanScreen> {
  bool _done = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              "Point at the visitor's QR code",
              style: archivo(size: 18, weight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: MobileScanner(
                  onDetect: (capture) {
                    if (_done) return;
                    for (final b in capture.barcodes) {
                      final m = RegExp(r'\b(\d{6})\b').firstMatch(b.rawValue ?? '');
                      if (m != null) {
                        _done = true;
                        Navigator.pop(context, m[1]);
                        return;
                      }
                    }
                  },
                  errorBuilder: (context, error) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Camera not available. Type the code instead.',
                        textAlign: TextAlign.center,
                        style: archivo(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _bigBtn('Cancel', G.gKey, Colors.white, () => Navigator.pop(context)),
          ],
        ),
      ),
    ),
  );
}
