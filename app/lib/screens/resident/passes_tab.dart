import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/ui.dart';
import 'resident_shell.dart';
import 'wallet_sheets.dart';

class PassesTab extends StatelessWidget {
  final Pass? shownPass;
  const PassesTab({super.key, this.shownPass});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final shell = ResidentShell.of(context);
    final shown = shownPass;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        h2('Visitor passes', size: 24),
        const BlockedNote(),
        if (shown != null) _PassCard(shown) else const _NewPassForm(),
        GwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              h3('Your passes'),
              if (app.passes.isEmpty) const Empty('No passes yet.'),
              for (final (i, p) in app.passes.indexed)
                Row3(
                  last: i == app.passes.length - 1,
                  title: p.visitorName,
                  subtitle: '${p.code} · ${p.once ? 'One-time' : 'Window'} · until ${dateTime(p.validUntil)}',
                  trailing: Tag.forPass(p),
                  onTap: () => shell.showPass(p),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

String _waText(Pass p) {
  final first = p.visitorName.split(' ').first;
  return 'Hi $first, here is your gate pass for ${app.estate?.name ?? 'the estate'}.\n\n'
      'Code: ${p.code}\nHost: House ${app.house?.number} (${app.profile?.fullName})\n'
      '${p.once ? 'One-time entry, valid until ' : 'Valid until '}${dateTime(p.validUntil)}\n\n'
      'Show this code to the guard at the gate.';
}

class _PassCard extends StatelessWidget {
  final Pass p;
  const _PassCard(this.p);
  @override
  Widget build(BuildContext context) {
    final shell = ResidentShell.of(context);
    const sub = Color(0xFFBCDCCD);
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: G.em, borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Text('Gate pass for', style: archivo(size: 13, color: sub)),
          Text(
            p.visitorName,
            style: archivo(size: 19, weight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            '${p.code.substring(0, 3)} ${p.code.substring(3)}',
            style: archivo(size: 44, weight: FontWeight.w800, spacing: 4.4, color: Colors.white, height: 1.1),
          ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: QrImageView(
              data: p.code,
              size: 132,
              padding: EdgeInsets.zero,
              eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: G.ink),
              dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: G.ink),
              semanticsLabel: 'QR code for ${p.code}',
            ),
          ),
          Text('${p.once ? 'One-time entry · ' : ''}valid until ${dateTime(p.validUntil)}', style: archivo(size: 13, color: sub)),
          const SizedBox(height: 12),
          GwButton('Share on WhatsApp', icon: Icons.chat_rounded, tone: Tone.wa, onPressed: () => openWhatsApp(_waText(p))),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GwButton(
                  'Copy code',
                  tone: Tone.glass,
                  height: 46,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: p.code));
                    toast('Code copied');
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GwButton('New pass', tone: Tone.glass, height: 46, onPressed: () async => shell.newPass()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NewPassForm extends StatefulWidget {
  const _NewPassForm();
  @override
  State<_NewPassForm> createState() => _NewPassFormState();
}

class _NewPassFormState extends State<_NewPassForm> {
  final _name = TextEditingController();
  String _type = 'once', _win = 'today';

  int get _hours => switch (_win) {
    '2h' => 2,
    '3d' => 72,
    '7d' => 168,
    _ => (() {
      final n = DateTime.now();
      final end = DateTime(n.year, n.month, n.day, 23, 59);
      return (end.difference(n).inMinutes / 60).ceil().clamp(1, 24);
    })(),
  };

  @override
  Widget build(BuildContext context) {
    final blocked = app.house?.blocked ?? false;
    return GwCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          h3('Invite a visitor'),
          const FieldLabel('Visitor name'),
          TextField(
            controller: _name,
            enabled: !blocked,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'e.g. Tunde Adebayo'),
          ),
          const FieldLabel('Pass type'),
          Seg<String>(
            options: const [('once', 'One-time'), ('window', 'Time window')],
            value: _type,
            enabled: !blocked,
            onChanged: (v) => setState(() => _type = v),
          ),
          FieldLabel(_type == 'once' ? 'Expires' : 'Valid for'),
          Seg<String>(
            options: const [('2h', '2 hours'), ('today', 'Today'), ('3d', '3 days'), ('7d', '7 days')],
            value: _win,
            enabled: !blocked,
            onChanged: (v) => setState(() => _win = v),
          ),
          const SizedBox(height: 16),
          GwButton(
            'Generate code',
            icon: Icons.key_rounded,
            tone: Tone.gold,
            onPressed: blocked
                ? null
                : () async {
                    final n = _name.text.trim();
                    if (n.isEmpty) throw AppError('Add the visitor’s name');
                    final shell = ResidentShell.of(context);
                    final p = await app.createPass(n, _type, _hours);
                    _name.clear();
                    shell.showPass(p);
                  },
          ),
        ],
      ),
    );
  }
}
