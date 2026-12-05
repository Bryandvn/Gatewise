import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/ui.dart';
import '../guard/guard_screen.dart';
import '../manager/manager_screen.dart';
import 'home_tab.dart';
import 'wallet_sheets.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final p = app.profile!;
    final owed = app.house?.levyOwed ?? 0;
    final roleName = p.role == 'manager'
        ? 'Manager'
        : p.role == 'guard'
        ? 'Guard'
        : 'Resident';
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        Row(
          children: [
            Avatar(p.initials, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.fullName, style: archivo(size: 20, weight: FontWeight.w700)),
                  muted('House ${app.house?.number ?? ''} · ${prettyPhone(p.phone)}'),
                ],
              ),
            ),
          ],
        ),
        GwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              h3('Service charge'),
              const SizedBox(height: 6),
              if (owed > 0) ...[
                Text.rich(
                  TextSpan(
                    text: 'Outstanding ',
                    children: [
                      TextSpan(
                        text: naira(owed),
                        style: archivo(weight: FontWeight.w700, color: const Color(0xFFB02A15)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GwButton('Pay ${naira(owed)} from wallet', onPressed: () async => payLevy(context)),
              ] else
                Row(children: [const Tag('Paid up'), const SizedBox(width: 8), muted('Nothing due right now')]),
            ],
          ),
        ),
        GwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              h3('Your estate'),
              Row3(
                last: true,
                title: app.estate?.name ?? '',
                subtitle: 'House ${app.house?.number ?? ''}',
                trailing: p.role == 'resident' ? Tag(roleName) : Tag(roleName, bg: const Color(0xFFFFF3C4), fg: const Color(0xFF8A6400)),
              ),
            ],
          ),
        ),
        if (p.isStaff)
          GwCard(
            color: G.soft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                h3('Staff tools'),
                const SizedBox(height: 8),
                GwButton(
                  'Open guard app',
                  icon: Icons.shield_outlined,
                  onPressed: () async => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GuardScreen())),
                ),
                if (p.role == 'manager') ...[
                  const SizedBox(height: 8),
                  GwButton(
                    'Open estate manager',
                    icon: Icons.list_alt_rounded,
                    tone: Tone.line,
                    onPressed: () async => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ManagerScreen())),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 12),
        GwButton(
          'Sign out',
          icon: Icons.logout_rounded,
          tone: Tone.ghost,
          onPressed: () async {
            navKey.currentState?.popUntil((r) => r.isFirst);
            await app.signOut();
          },
        ),
      ],
    );
  }
}
