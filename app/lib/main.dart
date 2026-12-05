import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'core/theme.dart';
import 'data/app_state.dart';
import 'screens/guard/guard_screen.dart';
import 'screens/manager/manager_screen.dart';
import 'screens/onboarding/finish_profile_screen.dart';
import 'screens/onboarding/setup_missing_screen.dart';
import 'screens/onboarding/splash_screen.dart';
import 'screens/onboarding/welcome_screen.dart';
import 'screens/resident/resident_shell.dart';
import 'widgets/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false; // Archivo is bundled in assets/google_fonts
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));
  if (Env.ready) {
    await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabaseAnonKey);
    app.boot();
  }
  runApp(const GatewiseApp());
}

class GatewiseApp extends StatelessWidget {
  const GatewiseApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Gatewise',
    debugShowCheckedModeBanner: false,
    theme: gatewiseTheme(),
    navigatorKey: navKey,
    scaffoldMessengerKey: messengerKey,
    home: Env.ready ? const Root() : const SetupMissingScreen(),
  );
}

/// Picks the screen for where the person is: splash, onboarding, finish sign up, or the app for their role.
class Root extends StatelessWidget {
  const Root({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      if (!app.booted) return const SplashScreen();
      if (app.session == null) return const WelcomeScreen();
      if (!app.profileComplete) return const FinishProfileScreen();
      return switch (app.profile!.role) {
        'guard' => const GuardScreen(),
        'manager' => const ManagerScreen(),
        _ => const ResidentShell(),
      };
    },
  );
}
