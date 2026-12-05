import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/ui.dart';
import 'resident_shell.dart';
import 'wallet_sheets.dart';

const discos = {
  'Eko DisCo': 'eko-electric',
  'Ikeja Electric': 'ikeja-electric',
  'Abuja DisCo': 'abuja-electric',
  'Ibadan DisCo': 'ibadan-electric',
  'Enugu DisCo': 'enugu-electric',
  'PH DisCo': 'portharcourt-electric',
  'Kano DisCo': 'kano-electric',
  'Kaduna DisCo': 'kaduna-electric',
  'Jos DisCo': 'jos-electric',
  'Benin DisCo': 'benin-electric',
};

class PowerTab extends StatefulWidget {
  final PowerPurchase? lastToken;
  const PowerTab({super.key, this.lastToken});
  @override
  State<PowerTab> createState() => _PowerTabState();
}

class _PowerTabState extends State<PowerTab> {
  int _meter = 0, _amt = 10000;
  late final _amtCtl = TextEditingController(text: '$_amt');

  String _meterName(String? id) => app.meters.where((m) => m.id == id).firstOrNull?.label ?? 'Meter';

  void _setAmt(int v) => setState(() {
    _amt = v;
    _amtCtl.text = '$v';
  });

  void _buy(Meter m) {
    final shell = ResidentShell.of(context);
    payFromWallet(context, 'Buy ${naira(_amt)} power', _amt.toDouble(), () async {
      final pp = await app.buyPower(m, _amt);
      shell.showToken(pp);
      toast('Paid. Your token is ready.');
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final t = widget.lastToken;
    if (_meter >= app.meters.length) _meter = 0;
    final m = app.meters.isEmpty ? null : app.meters[_meter];
    final q = powerQuote(_amt);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            h2('Buy power', size: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: G.mint, borderRadius: BorderRadius.circular(99)),
              child: Text(
                'Wallet ${naira(app.balance)}',
                style: archivo(size: 12, weight: FontWeight.w600, color: G.em),
              ),
            ),
          ],
        ),
        if (t != null) _TokenCard(t, meterName: _meterName(t.meterId)),
        GwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  h3('Meter'),
                  TextButton(
                    onPressed: () => _addMeter(context),
                    child: Text(
                      '+ Add meter',
                      style: archivo(size: 14, weight: FontWeight.w700, color: G.em),
                    ),
                  ),
                ],
              ),
              if (app.meters.isEmpty)
                const Empty('Add your prepaid meter number to buy power.')
              else
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.1,
                  children: [
                    for (final (i, x) in app.meters.indexed)
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _meter = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: i == _meter ? const Color(0xFFFFF6D6) : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: i == _meter ? const Color(0xFFC99A00) : G.line, width: 1.5),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                x.label,
                                overflow: TextOverflow.ellipsis,
                                style: archivo(size: 14, weight: FontWeight.w700),
                              ),
                              Text(x.meterNumber, style: archivo(size: 12, color: G.mute)),
                              Text(x.disco, style: archivo(size: 12, color: G.mute)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              const FieldLabel('Amount (₦)'),
              TextField(
                controller: _amtCtl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(hintText: 'Minimum ₦1,000'),
                onChanged: (v) => setState(() => _amt = int.tryParse(v) ?? 0),
              ),
              const SizedBox(height: 8),
              Seg<int>(options: const [(5000, '₦5k'), (10000, '₦10k'), (20000, '₦20k'), (50000, '₦50k')], value: _amt, onChanged: _setAmt),
              SumTable([
                ('Energy at about ₦${tariff.toStringAsFixed(2)}/kWh', naira(q.energy)),
                ('VAT 7.5%', naira(q.vatAmount)),
                ('Service fee', naira(_amt > 0 ? serviceFee : 0)),
                ('You get about ${q.units.toStringAsFixed(1)} kWh', naira(_amt)),
              ], boldFrom: 3),
              const SizedBox(height: 14),
              GwButton(
                'Pay ${naira(_amt)} from wallet',
                icon: Icons.bolt_rounded,
                tone: Tone.gold,
                onPressed: _amt < 1000 || m == null ? null : () async => _buy(m),
              ),
            ],
          ),
        ),
        GwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              h3('Purchase history'),
              if (app.buys.isEmpty) const Empty('No tokens yet.'),
              for (final (i, b) in app.buys.indexed)
                Row3(
                  last: i == app.buys.length - 1,
                  title: b.token,
                  titleStyle: archivo(size: 14, weight: FontWeight.w700),
                  subtitle: '${_meterName(b.meterId)} · ${dateTime(b.createdAt)}${b.simulated ? ' · test' : ''}',
                  trailing: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(naira(b.amount), style: archivo(size: 14, weight: FontWeight.w700)),
                      Text('${b.units.toStringAsFixed(1)} kWh', style: archivo(size: 12, color: G.mute)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _addMeter(BuildContext context) {
    final label = TextEditingController(), number = TextEditingController();
    String disco = discos.keys.first;
    showGwSheet(
      context,
      (ctx, setS) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          h3('Add a prepaid meter'),
          const FieldLabel('Name'),
          TextField(
            controller: label,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'e.g. Main house'),
          ),
          const FieldLabel('Meter number'),
          TextField(
            controller: number,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: '11 to 13 digits'),
          ),
          const FieldLabel('Electricity company'),
          DropdownButtonFormField<String>(
            initialValue: disco,
            items: [for (final d in discos.keys) DropdownMenuItem(value: d, child: Text(d))],
            onChanged: (v) => setS(() => disco = v ?? disco),
          ),
          if (app.cfg.vtpass) Padding(padding: const EdgeInsets.only(top: 8), child: muted('We check the meter number before saving.', size: 13)),
          const SizedBox(height: 14),
          GwButton(
            'Save meter',
            onPressed: () async {
              final l = label.text.trim(), n = number.text.trim();
              if (l.isEmpty || n.length < 6) throw AppError('Add a name and a valid meter number');
              final v = await Api.post('verify-meter', {'meter_number': n, 'service': discos[disco]});
              await app.addMeter(l, n, disco);
              setState(() => _meter = app.meters.length - 1);
              if (ctx.mounted) Navigator.pop(ctx);
              final name = v['name'] as String? ?? '';
              toast(v['checked'] == true && name.isNotEmpty ? 'Meter saved: $name' : 'Meter saved');
            },
          ),
        ],
      ),
    );
  }
}

class _TokenCard extends StatelessWidget {
  final PowerPurchase t;
  final String meterName;
  const _TokenCard(this.t, {required this.meterName});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
    decoration: BoxDecoration(color: G.tokenBg, borderRadius: BorderRadius.circular(22)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Token ready · $meterName', style: archivo(size: 13, color: G.tokenInk)),
        const SizedBox(height: 6),
        SelectableText(
          t.token,
          style: archivo(size: 24, weight: FontWeight.w800, color: Colors.white, spacing: .7, height: 1.3),
        ),
        const SizedBox(height: 6),
        Text(
          '${t.units.toStringAsFixed(1)} kWh · ${naira(t.amount)} · ${dateTime(t.createdAt)}',
          style: archivo(size: 13, weight: FontWeight.w600, color: G.gold),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: GwButton(
                'Copy token',
                tone: Tone.gold,
                height: 46,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: t.token.replaceAll(' ', '')));
                  toast('Token copied');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GwButton(
                'Send',
                icon: Icons.chat_rounded,
                tone: Tone.wa,
                height: 46,
                onPressed: () => openWhatsApp('Electricity token for $meterName:\n${t.token}\n${t.units.toStringAsFixed(1)} kWh'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          t.simulated ? 'Test token: it will not load on a real meter.' : 'Type the 20 digits on your meter keypad and press Enter.',
          style: archivo(size: 12, color: G.tokenInk),
        ),
      ],
    ),
  );
}
