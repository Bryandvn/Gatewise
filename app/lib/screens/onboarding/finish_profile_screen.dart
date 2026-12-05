import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../widgets/ui.dart';

/// Signed in but not yet linked to an estate and house.
class FinishProfileScreen extends StatefulWidget {
  const FinishProfileScreen({super.key});
  @override
  State<FinishProfileScreen> createState() => _FinishProfileScreenState();
}

class _FinishProfileScreenState extends State<FinishProfileScreen> {
  late final _name = TextEditingController(text: app.signupDraft?.name ?? app.profile?.fullName ?? '');
  late final _house = TextEditingController(text: app.signupDraft?.house ?? '');
  late final _code = TextEditingController(text: app.signupDraft?.code ?? '');

  Future<void> _submit() async {
    final name = _name.text.trim(), house = _house.text.trim(), code = _code.text.trim().toUpperCase();
    if (name.isEmpty || house.isEmpty || code.isEmpty) throw AppError('Fill in every field');
    await app.completeProfile(name, code, house);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Step 2 of 2',
              style: archivo(weight: FontWeight.w600, color: G.mute),
            ),
          ),
          const SizedBox(height: 20),
          h2('Join your estate'),
          const SizedBox(height: 6),
          muted('Tell us where you live. Your estate office gives you the estate code.'),
          const FieldLabel('Full name'),
          TextField(controller: _name, textCapitalization: TextCapitalization.words),
          Row(
            children: [
              Expanded(
                flex: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('House no.'),
                    TextField(controller: _house),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Estate code'),
                    TextField(controller: _code, textCapitalization: TextCapitalization.characters),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          GwButton('Finish', onPressed: _submit),
          const SizedBox(height: 8),
          GwButton('Sign out', tone: Tone.ghost, onPressed: app.signOut),
        ],
      ),
    ),
  );
}
