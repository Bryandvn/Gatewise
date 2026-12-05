import 'package:material_ui/material_ui.dart';

import '../../widgets/ui.dart';

/// Shown when the app was started without env.json, so it has no Supabase keys.
class SetupMissingScreen extends StatelessWidget {
  const SetupMissingScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Wordmark(size: 40),
            const SizedBox(height: 18),
            h2('Almost there'),
            const SizedBox(height: 8),
            muted(
              'The app has no database keys. Copy env.example.json to env.json, fill in your Supabase URL and anon key, '
              'then run with:\n\nflutter run --dart-define-from-file=env.json',
              size: 15,
            ),
          ],
        ),
      ),
    ),
  );
}
