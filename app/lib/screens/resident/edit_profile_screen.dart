import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../widgets/ui.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final p = app.profile!;
  late final _first = TextEditingController(text: p.first.isNotEmpty ? p.first : p.firstName);
  late final _last = TextEditingController(text: p.last);
  late final _email = TextEditingController(text: p.email ?? '');
  late final _address = TextEditingController(text: p.address);
  late final _phone = TextEditingController(text: prettyPhone(p.phone));
  late String _country = p.country.isEmpty ? 'Nigeria' : p.country;

  @override
  void initState() {
    super.initState();
    for (final c in [_first, _last, _email]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _address, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _valid => _first.text.trim().isNotEmpty && _last.text.trim().isNotEmpty && (_email.text.trim().isEmpty || isEmail(_email.text));

  Future<void> _save() async {
    if (!_valid) throw AppError('Add your first and last name and a valid email');
    await app.updateProfile(
      first: _first.text.trim(),
      last: _last.text.trim(),
      email: _email.text.trim().toLowerCase(),
      address: _address.text.trim(),
      country: _country,
    );
    toast('Profile updated');
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        children: [
          const Align(alignment: Alignment.centerLeft, child: BackBtn()),
          const SizedBox(height: 20),
          h2('Edit profile'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('First name'),
                    TextField(controller: _first, textCapitalization: TextCapitalization.words),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Last name'),
                    TextField(controller: _last, textCapitalization: TextCapitalization.words),
                  ],
                ),
              ),
            ],
          ),
          const FieldLabel('Email'),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              hintText: 'you@example.com',
              errorText: _email.text.trim().isNotEmpty && !isEmail(_email.text) ? 'Enter a valid email address' : null,
            ),
          ),
          const FieldLabel('Phone number'),
          TextField(
            enabled: false,
            controller: _phone,
            decoration: const InputDecoration(helperText: 'Your phone number is how you sign in, so it cannot be changed here.'),
          ),
          const FieldLabel('Address'),
          TextField(
            controller: _address,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Street, area, city'),
          ),
          const FieldLabel('Country'),
          CountryField(value: _country, onChanged: (v) => setState(() => _country = v)),
          const SizedBox(height: 24),
          GwButton('Save changes', onPressed: _valid ? _save : null),
        ],
      ),
    ),
  );
}
