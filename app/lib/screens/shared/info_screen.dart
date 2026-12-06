import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/ui.dart';

/// A simple page for things that are not built yet (or legal text still to be published).
class InfoScreen extends StatelessWidget {
  final String title, message;
  final IconData icon;
  const InfoScreen({super.key, required this.title, required this.icon, this.message = "We're still building this. It will be here soon."});

  const InfoScreen.terms({super.key})
    : title = 'Terms of Service',
      icon = Icons.description_outlined,
      message = 'Our Terms of Service will be published here. Ask your estate office if you have questions before then.';

  const InfoScreen.privacy({super.key})
    : title = 'Privacy Policy',
      icon = Icons.privacy_tip_outlined,
      message = 'Our Privacy Policy will be published here. It explains what we collect, why, and how to ask us to delete it.';

  static void open(BuildContext context, Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        children: [
          const Align(alignment: Alignment.centerLeft, child: BackBtn()),
          const SizedBox(height: 22),
          h2(title),
          const SizedBox(height: 40),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: G.mint, shape: BoxShape.circle),
              child: Icon(icon, size: 38, color: G.em),
            ),
          ),
          const SizedBox(height: 20),
          muted(message, size: 15, align: TextAlign.center),
        ],
      ),
    ),
  );
}
