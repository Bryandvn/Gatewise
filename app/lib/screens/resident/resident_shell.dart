import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/ui.dart';
import 'home_tab.dart';
import 'passes_tab.dart';
import 'power_tab.dart';
import 'profile_tab.dart';
import 'wallet_sheets.dart';

enum ResTab { home, passes, power, profile }

/// The resident app: four tabs and a centre button for a new visitor code.
class ResidentShell extends StatefulWidget {
  const ResidentShell({super.key});
  @override
  State<ResidentShell> createState() => ResidentShellState();

  static ResidentShellState of(BuildContext c) => c.findAncestorStateOfType<ResidentShellState>()!;
}

class ResidentShellState extends State<ResidentShell> with WidgetsBindingObserver {
  ResTab tab = ResTab.home;

  /// The pass shown big on the Passes tab (just made, or tapped in the list).
  Pass? shownPass;
  PowerPurchase? lastToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // back from Paystack checkout in the browser
    if (state == AppLifecycleState.resumed) checkPendingTopup();
  }

  Future<void> refresh() async {
    try {
      await app.loadResident();
    } catch (e) {
      toast(friendly(e));
    }
  }

  void go(ResTab t) {
    setState(() {
      if (t != ResTab.passes) shownPass = null;
      if (t != ResTab.power) lastToken = null;
      tab = t;
    });
    refresh();
  }

  void showPass(Pass? p) => setState(() => shownPass = p);
  void showToken(PowerPurchase? t) => setState(() => lastToken = t);

  void newPass() => setState(() {
    shownPass = null;
    tab = ResTab.passes;
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: G.em,
          onRefresh: refresh,
          child: IndexedStack(
            index: tab.index,
            children: [
              const HomeTab(),
              PassesTab(shownPass: shownPass),
              PowerTab(lastToken: lastToken),
              const ProfileTab(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _NavBar(tab: tab, onTab: go, onFab: newPass),
    ),
  );
}

class _NavBar extends StatelessWidget {
  final ResTab tab;
  final ValueChanged<ResTab> onTab;
  final VoidCallback onFab;
  const _NavBar({required this.tab, required this.onTab, required this.onFab});

  Widget _item(ResTab t, IconData icon, String label) {
    final on = tab == t;
    final c = on ? G.em : const Color(0xFF72827A);
    return Expanded(
      child: InkWell(
        onTap: () => onTab(t),
        child: Padding(
          padding: const EdgeInsets.only(top: 9, bottom: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: c, size: 22),
              const SizedBox(height: 3),
              Text(
                label,
                style: archivo(size: 12, weight: on ? FontWeight.w700 : FontWeight.w600, color: c),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFEAF1ED))),
    ),
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _item(ResTab.home, Icons.home_rounded, 'Home'),
        _item(ResTab.passes, Icons.key_rounded, 'Passes'),
        Expanded(
          child: Transform.translate(
            offset: const Offset(0, -14),
            child: Align(
              heightFactor: 1,
              child: Semantics(
                label: 'New visitor code',
                button: true,
                child: GestureDetector(
                  onTap: onFab,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: G.em,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: const [BoxShadow(color: Color(0x990E5E45), blurRadius: 18, offset: Offset(0, 10), spreadRadius: -8)],
                    ),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                  ),
                ),
              ),
            ),
          ),
        ),
        _item(ResTab.power, Icons.bolt_rounded, 'Power'),
        _item(ResTab.profile, Icons.person_rounded, 'Profile'),
      ],
    ),
  );
}
