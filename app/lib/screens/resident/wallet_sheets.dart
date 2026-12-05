import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../widgets/ui.dart';

/// Paystack reference waiting to be checked when the person comes back to the app.
String? pendingTopupRef;

Future<void> checkPendingTopup() async {
  final ref = pendingTopupRef;
  if (ref == null) return;
  pendingTopupRef = null;
  try {
    final r = await Api.post('topup-verify', {'reference': ref});
    toast(r['status'] == 'success' ? '${naira(r['amount'] as num?)} added to your wallet' : 'Payment was not completed');
    await app.loadResident();
  } catch (e) {
    toast(friendly(e));
  }
}

void showTopup(BuildContext context) {
  int amt = 20000;
  final ctl = TextEditingController(text: '$amt');
  final c = app.cfg;
  showGwSheet(context, (ctx, setS) {
    final label = c.paystack ? 'Pay ${naira(amt)}' : 'Add ${naira(amt)} test money';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        h3('Top up wallet'),
        const SizedBox(height: 4),
        muted(
          c.paystack
              ? 'Pay securely by card, bank transfer or USSD.'
              : c.testTopup
              ? 'Test mode: no real money moves.'
              : 'Top-ups are not switched on yet.',
        ),
        const SizedBox(height: 12),
        Seg<int>(
          options: const [(5000, '₦5k'), (10000, '₦10k'), (20000, '₦20k'), (50000, '₦50k')],
          value: amt,
          onChanged: (v) => setS(() {
            amt = v;
            ctl.text = '$v';
          }),
        ),
        const FieldLabel('Or enter amount (₦)'),
        TextField(controller: ctl, keyboardType: TextInputType.number, onChanged: (v) => setS(() => amt = int.tryParse(v.replaceAll(RegExp(r'\D'), '')) ?? 0)),
        const SizedBox(height: 14),
        GwButton(
          label,
          tone: Tone.gold,
          onPressed: (c.paystack || c.testTopup)
              ? () async {
                  if (amt < 100) throw AppError('Minimum top-up is ₦100');
                  final r = await Api.post('topup-init', {'amount': amt});
                  if (r['mode'] == 'paystack') {
                    pendingTopupRef = r['reference'] as String?;
                    if (ctx.mounted) Navigator.pop(ctx);
                    await launchUrl(Uri.parse(r['url'] as String), mode: LaunchMode.externalApplication);
                    return;
                  }
                  await app.loadResident();
                  if (ctx.mounted) Navigator.pop(ctx);
                  toast('${naira(r['credited'] as num?)} added to your wallet');
                }
              : null,
        ),
        const SizedBox(height: 8),
        GwButton('Cancel', tone: Tone.ghost, onPressed: () async => Navigator.pop(ctx)),
      ],
    );
  });
}

/// Confirms a payment from the wallet, or offers a top-up when the balance is too low.
void payFromWallet(BuildContext context, String title, double amount, Future<void> Function() run) {
  if (app.balance < amount) {
    showGwSheet(
      context,
      (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          h3('Not enough in wallet'),
          const SizedBox(height: 6),
          muted('You need ${naira(amount)} and have ${naira(app.balance)}.'),
          const SizedBox(height: 14),
          GwButton(
            'Top up wallet',
            tone: Tone.gold,
            onPressed: () async {
              Navigator.pop(ctx);
              showTopup(context);
            },
          ),
        ],
      ),
    );
    return;
  }
  showGwSheet(
    context,
    (ctx, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        h3(title),
        SumTable([('From wallet', naira(app.balance)), ('Amount', naira(amount)), ('Left after', naira(app.balance - amount))], boldFrom: 2),
        const SizedBox(height: 16),
        GwButton(
          'Pay ${naira(amount)}',
          onPressed: () async {
            await run();
            if (ctx.mounted) Navigator.pop(ctx);
          },
        ),
        const SizedBox(height: 8),
        GwButton('Cancel', tone: Tone.ghost, onPressed: () async => Navigator.pop(ctx)),
      ],
    ),
  );
}

void showHistory(BuildContext context) => showGwSheet(
  context,
  (ctx, _) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      h3('Wallet history'),
      const SizedBox(height: 4),
      muted('Topped up ${naira(app.toppedUpMonth)} this month'),
      const SizedBox(height: 6),
      if (app.tx.isEmpty) const Empty('Nothing yet.'),
      for (final (i, t) in app.tx.indexed) TxTile(t, last: i == app.tx.length - 1),
    ],
  ),
);

void showVisits(BuildContext context) => showGwSheet(
  context,
  (ctx, _) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      h3('Gate activity'),
      const SizedBox(height: 4),
      muted('Your visitors at the gate'),
      const SizedBox(height: 6),
      if (app.visits.isEmpty) const Empty('No visitors yet.'),
      for (final (i, v) in app.visits.indexed)
        Row3(last: i == app.visits.length - 1, leading: DirTag(v.isIn), title: v.visitorName, subtitle: '${v.gate} · ${dateTime(v.createdAt)}'),
    ],
  ),
);

void payLevy(BuildContext context) {
  final owed = app.house?.levyOwed ?? 0;
  if (owed <= 0) return;
  payFromWallet(context, 'Pay service charge', owed, () async {
    await app.payLevy();
    toast('Service charge paid. Visitor codes active again.');
  });
}

/// Red banner when the house is blocked for unpaid service charge.
class BlockedNote extends StatelessWidget {
  const BlockedNote({super.key});
  @override
  Widget build(BuildContext context) {
    final h = app.house;
    if (h == null || !h.blocked) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE9E4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: G.coral, width: 1.5),
      ),
      child: Text.rich(
        TextSpan(
          style: archivo(size: 14),
          children: [
            TextSpan(
              text: 'Visitor codes paused. ',
              style: archivo(size: 14, weight: FontWeight.w700, color: const Color(0xFFB02A15)),
            ),
            if (h.levyOwed > 0) ...[
              TextSpan(text: 'Service charge of ${naira(h.levyOwed)} is due. '),
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: GestureDetector(
                  onTap: () => payLevy(context),
                  child: Text(
                    'Pay now',
                    style: archivo(size: 14, weight: FontWeight.w700, color: G.em).copyWith(decoration: TextDecoration.underline),
                  ),
                ),
              ),
            ] else
              const TextSpan(text: 'Contact your estate office.'),
          ],
        ),
      ),
    );
  }
}
