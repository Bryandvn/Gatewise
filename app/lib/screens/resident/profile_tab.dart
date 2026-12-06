import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../widgets/ui.dart';
import '../guard/guard_screen.dart';
import '../manager/manager_screen.dart';
import '../shared/info_screen.dart';
import 'edit_profile_screen.dart';
import 'home_tab.dart';
import 'wallet_sheets.dart';

final _appInfo = PackageInfo.fromPlatform();

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _uploading = false;

  void _open(Widget screen) => InfoScreen.open(context, screen);
  void _soon(String title, IconData icon) => _open(InfoScreen(title: title, icon: icon));

  Future<void> _changePhoto() async {
    if (_uploading) return;
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, maxHeight: 600, imageQuality: 85);
    if (x == null) return;
    setState(() => _uploading = true);
    try {
      final ext = x.name.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
      await app.setAvatar(await x.readAsBytes(), ext);
      toast('Profile photo updated');
    } catch (e) {
      toast(friendly(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Delete your account?', style: archivo(size: 19, weight: FontWeight.w700)),
        content: muted(
          'This permanently removes your profile, wallet history, meters and visitor codes. Any money left in your wallet will be lost. This cannot be undone.',
          size: 15,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: archivo(weight: FontWeight.w600, color: G.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Delete account', style: archivo(weight: FontWeight.w700, color: G.bad)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await app.deleteAccount();
      navKey.currentState?.popUntil((r) => r.isFirst);
      toast('Your account has been deleted');
    } catch (e) {
      toast(friendly(e));
    }
  }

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
    final estateName = app.estate?.name ?? 'your estate';
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        Row(
          children: [
            Expanded(child: h2('Profile', size: 24)),
            Material(
              color: G.soft,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _soon('Help Center', Icons.headset_mic_outlined),
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(Icons.headset_mic_outlined, color: G.ink, size: 21, semanticLabel: 'Help'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ---------- header ----------
        Row(
          children: [
            GestureDetector(
              onTap: _changePhoto,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Avatar(p.initials, size: 72, url: p.avatarUrl),
                  if (_uploading)
                    Positioned.fill(
                      child: Container(
                        decoration: const BoxDecoration(color: Color(0x660A3326), shape: BoxShape.circle),
                        child: const Center(
                          child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                        ),
                      ),
                    ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: G.em,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.photo_camera_rounded, size: 13, color: Colors.white, semanticLabel: 'Change photo'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.fullName.isEmpty ? 'Your name' : p.fullName, style: archivo(size: 20, weight: FontWeight.w700, spacing: -.4)),
                  if (app.house != null) Text('House ${app.house!.number}', style: archivo(size: 14, weight: FontWeight.w600, color: G.em)),
                  const SizedBox(height: 2),
                  muted(p.role == 'resident' ? 'Resident of $estateName' : '$roleName at $estateName'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: GwButton(
                'Edit Profile',
                icon: Icons.edit_outlined,
                height: 46,
                onPressed: () async => _open(const EditProfileScreen()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GwButton(
                'Switch Estate',
                icon: Icons.swap_horiz_rounded,
                height: 46,
                tone: Tone.line,
                onPressed: () async => _soon('Switch Estate', Icons.swap_horiz_rounded),
              ),
            ),
          ],
        ),

        // ---------- account information ----------
        GwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              h3('Account information'),
              const SizedBox(height: 4),
              Row3(
                leading: _icon(Icons.phone_outlined),
                title: 'Phone',
                subtitle: prettyPhone(p.phone),
              ),
              Row3(
                last: true,
                leading: _icon(Icons.mail_outline_rounded),
                title: 'Email',
                subtitle: (p.email ?? '').isEmpty ? 'Not added yet' : p.email!,
              ),
            ],
          ),
        ),

        if (p.role == 'resident')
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

        // ---------- configurations ----------
        _section('Configurations', [
          _item(Icons.card_giftcard_rounded, 'Referrals', onTap: () => _soon('Referrals', Icons.card_giftcard_rounded)),
          _item(Icons.group_add_outlined, 'Join Requests', onTap: () => _soon('Join Requests', Icons.group_add_outlined)),
          _item(Icons.help_outline_rounded, 'Help Center', onTap: () => _soon('Help Center', Icons.help_outline_rounded)),
          _item(
            Icons.dark_mode_outlined,
            'Toggle Theme',
            subtitle: app.darkTheme ? 'Dark · coming soon' : 'Light',
            last: true,
            trailing: Switch(value: app.darkTheme, onChanged: app.setDarkTheme),
            onTap: () => app.setDarkTheme(!app.darkTheme),
          ),
        ]),

        // ---------- security ----------
        _section('Security', [
          _item(
            Icons.fingerprint_rounded,
            'Biometric validation',
            subtitle: 'Coming soon',
            trailing: Switch(value: app.biometric, onChanged: app.setBiometric),
            onTap: () => app.setBiometric(!app.biometric),
          ),
          _item(Icons.devices_outlined, 'Linked Devices', onTap: () => _soon('Linked Devices', Icons.devices_outlined)),
          _item(Icons.pin_outlined, 'Change PIN', onTap: () => _soon('Change PIN', Icons.pin_outlined)),
          _item(
            Icons.logout_rounded,
            'Log out',
            danger: true,
            onTap: () async {
              navKey.currentState?.popUntil((r) => r.isFirst);
              await app.signOut();
            },
          ),
          _item(Icons.delete_outline_rounded, 'Delete account', danger: true, last: true, onTap: _confirmDelete),
        ]),

        // ---------- legal ----------
        _section('Legal', [
          _item(Icons.description_outlined, 'Terms & Conditions', onTap: () => _open(const InfoScreen.terms())),
          _item(Icons.privacy_tip_outlined, 'Privacy Policy', last: true, onTap: () => _open(const InfoScreen.privacy())),
        ]),

        const SizedBox(height: 20),
        FutureBuilder<PackageInfo>(
          future: _appInfo,
          builder: (context, snap) => Center(
            child: Text(
              snap.hasData ? 'Gatewise v${snap.data!.version} (${snap.data!.buildNumber})' : 'Gatewise',
              style: archivo(size: 12, color: G.mute),
            ),
          ),
        ),
      ],
    );
  }

  Widget _section(String title, List<Widget> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 22, left: 4),
        child: Text(title.toUpperCase(), style: archivo(size: 12, weight: FontWeight.w700, color: G.mute, spacing: .8)),
      ),
      GwCard(
        margin: const EdgeInsets.only(top: 8),
        child: Column(children: items),
      ),
    ],
  );

  Widget _icon(IconData i, {bool danger = false}) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(color: danger ? G.badBg : G.mint, borderRadius: BorderRadius.circular(11)),
    child: Icon(i, size: 19, color: danger ? G.bad : G.em),
  );

  Widget _item(IconData icon, String title, {String subtitle = '', Widget? trailing, VoidCallback? onTap, bool danger = false, bool last = false}) => Row3(
    leading: _icon(icon, danger: danger),
    title: title,
    subtitle: subtitle,
    titleColor: danger ? G.bad : null,
    last: last,
    onTap: onTap,
    trailing: trailing ?? (danger ? null : const Icon(Icons.chevron_right_rounded, color: G.mute)),
  );
}
