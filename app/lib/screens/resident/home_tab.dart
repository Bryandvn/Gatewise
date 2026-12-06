import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/ui.dart';
import 'resident_shell.dart';
import 'wallet_sheets.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final shell = ResidentShell.of(context);
    final active = app.passes.where((p) => p.state == PassState.active).length;
    final owed = app.house?.levyOwed ?? 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        const _Header(),
        const _WalletCard(),
        const BlockedNote(),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.42,
          children: [
            _Tile(bg: G.gold, fg: G.goldInk, icon: Icons.key_rounded, title: 'Visitor access', sub: 'Generate code →', onTap: shell.newPass),
            _Tile(bg: G.tile, fg: G.ink, icon: Icons.bolt_rounded, title: 'Buy power', sub: 'Pay from wallet →', onTap: () => shell.go(ResTab.power)),
            _Tile(
              bg: G.peach,
              fg: const Color(0xFF3D1F00),
              icon: Icons.receipt_long_rounded,
              title: 'Levy and bills',
              sub: owed > 0 ? '${naira(owed)} due' : 'Paid up',
              subColor: owed > 0 ? const Color(0xFFB02A15) : const Color(0xFF0B6B35),
              onTap: () => shell.go(ResTab.profile),
            ),
            _Tile(
              bg: G.sage,
              fg: const Color(0xFF2F3B12),
              icon: Icons.badge_rounded,
              title: 'Visitor passes',
              sub: '$active active',
              onTap: () => shell.go(ResTab.passes),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Latest',
                style: archivo(size: 14, weight: FontWeight.w600, color: G.mute),
              ),
              if (app.tx.isNotEmpty)
                GestureDetector(
                  onTap: () => showHistory(context),
                  child: Text(
                    'View all',
                    style: archivo(size: 14, weight: FontWeight.w700, color: G.em),
                  ),
                ),
            ],
          ),
        ),
        if (app.tx.isEmpty) const Empty('No transactions yet. Top up your wallet to get started.'),
        for (final (i, t) in app.tx.take(3).indexed) TxTile(t, last: i == app.tx.take(3).length - 1),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    final p = app.profile!;
    final today = startOfToday();
    final fresh = app.visits.any((v) => v.createdAt.isAfter(today));
    return Row(
      children: [
        Avatar(p.initials, url: p.avatarUrl),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('House ${app.house?.number ?? ''} · ${app.estate?.shortName ?? ''}', style: archivo(size: 12, color: G.mute)),
              Text('Hi, ${p.firstName}', style: archivo(size: 18, weight: FontWeight.w700, spacing: -.4)),
            ],
          ),
        ),
        Material(
          color: G.soft,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => showVisits(context),
            child: SizedBox(
              width: 42,
              height: 42,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(Icons.notifications_none_rounded, color: G.ink, size: 22, semanticLabel: 'Gate activity'),
                  if (fresh)
                    Positioned(
                      top: 9,
                      right: 10,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: G.coral, shape: BoxShape.circle),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class Avatar extends StatelessWidget {
  final String text;
  final double size;

  /// Profile photo. Falls back to the initials if missing or it fails to load.
  final String? url;
  const Avatar(this.text, {super.key, this.size = 42, this.url});
  @override
  Widget build(BuildContext context) {
    final initials = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: G.gold, shape: BoxShape.circle),
      child: Text(
        text,
        style: archivo(size: size * .33, weight: FontWeight.w800, color: G.goldInk),
      ),
    );
    if (url == null || url!.isEmpty) return initials;
    return ClipOval(
      child: Image.network(
        url!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => initials,
        loadingBuilder: (_, child, progress) => progress == null ? child : initials,
      ),
    );
  }
}

class _WalletCard extends StatefulWidget {
  const _WalletCard();
  @override
  State<_WalletCard> createState() => _WalletCardState();
}

class _WalletCardState extends State<_WalletCard> {
  bool _hide = false;
  @override
  Widget build(BuildContext context) {
    final bal = app.balance;
    final kobo = ((bal % 1) * 100).round().toString().padLeft(2, '0');
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [G.emLight, G.em, G.ink], stops: [0, .45, 1]),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(right: -48, top: -48, child: Icon(Icons.shield_outlined, size: 150, color: Colors.white.withValues(alpha: .08))),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => setState(() => _hide = !_hide),
                child: Row(
                  children: [
                    Text('Wallet balance', style: archivo(size: 13, color: const Color(0xFFBCDCCD))),
                    const SizedBox(width: 6),
                    Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 15, color: const Color(0xFFBCDCCD)),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              _hide
                  ? Text(
                      '₦ ••••••',
                      style: archivo(size: 36, weight: FontWeight.w800, color: Colors.white),
                    )
                  : Text.rich(
                      TextSpan(
                        text: naira(bal.floor()),
                        style: archivo(size: 36, weight: FontWeight.w800, color: Colors.white, spacing: -1),
                        children: [
                          TextSpan(
                            text: '.$kobo',
                            style: archivo(size: 20, weight: FontWeight.w800, color: const Color(0xFF8CC5AB)),
                          ),
                        ],
                      ),
                    ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(99)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded, size: 13, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      'Topped up ${naira(app.toppedUpMonth)} this month',
                      style: archivo(size: 12, weight: FontWeight.w600, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GwButton('Top up', icon: Icons.add_rounded, tone: Tone.gold, height: 46, onPressed: () async => showTopup(context)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GwButton('History', icon: Icons.schedule_rounded, tone: Tone.glass, height: 46, onPressed: () async => showHistory(context)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final Color bg, fg;
  final Color? subColor;
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;
  const _Tile({required this.bg, required this.fg, required this.icon, required this.title, required this.sub, required this.onTap, this.subColor});
  @override
  Widget build(BuildContext context) => Material(
    color: bg,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .6), borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 20, color: fg),
            ),
            const Spacer(),
            Text(
              title,
              style: archivo(size: 15, weight: FontWeight.w700, color: fg),
            ),
            Text(
              sub,
              style: archivo(size: 12, weight: subColor != null ? FontWeight.w600 : FontWeight.w400, color: subColor ?? fg),
            ),
          ],
        ),
      ),
    ),
  );
}
