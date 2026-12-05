import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/app_state.dart';
import '../../widgets/ui.dart';
import 'welcome_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController(), _phone = TextEditingController(), _house = TextEditingController(), _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    final d = app.signupDraft;
    if (d != null) {
      _name.text = d.name;
      _house.text = d.house;
      _code.text = d.code;
    }
  }

  Future<void> _submit() async {
    final name = _name.text.trim(), house = _house.text.trim(), code = _code.text.trim().toUpperCase();
    if (name.isEmpty || house.isEmpty || code.isEmpty) throw AppError('Fill in your name, house number and estate code');
    final phone = toE164(_phone.text);
    if (phone == null) throw AppError('Enter a valid Nigerian phone number');
    app.signupDraft = (name: name, house: house, code: code);
    await app.sendOtp(phone);
    if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => OtpScreen(phone: phone)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const BackBtn(),
              Text(
                'Step 1 of 2',
                style: archivo(weight: FontWeight.w600, color: G.mute),
              ),
            ],
          ),
          const SizedBox(height: 20),
          h2('Create your account'),
          const SizedBox(height: 6),
          muted('Use the estate code from your estate office.'),
          const FieldLabel('Full name'),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            decoration: const InputDecoration(hintText: 'e.g. Adaeze Okafor'),
          ),
          const FieldLabel('Phone number'),
          PhoneField(controller: _phone),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('House no.'),
                    TextField(
                      controller: _house,
                      decoration: const InputDecoration(hintText: '12'),
                    ),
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
                    TextField(
                      controller: _code,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(hintText: 'From the office'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          GwButton('Send verification code', onPressed: _submit),
          const SizedBox(height: 14),
          Center(
            child: switchLink(
              'Already have an account? ',
              'Sign in',
              () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SignInScreen())),
            ),
          ),
        ],
      ),
    ),
  );
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _phone = TextEditingController();

  Future<void> _submit() async {
    final phone = toE164(_phone.text);
    if (phone == null) throw AppError('Enter a valid Nigerian phone number');
    app.signupDraft = null;
    await app.sendOtp(phone);
    if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => OtpScreen(phone: phone)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        children: [
          const Align(alignment: Alignment.centerLeft, child: BackBtn()),
          const SizedBox(height: 28),
          const Wordmark(),
          const SizedBox(height: 16),
          h2('Welcome back'),
          const SizedBox(height: 6),
          muted("Sign in with your phone number. We'll text you a 6-digit code."),
          const FieldLabel('Phone number'),
          PhoneField(controller: _phone),
          const SizedBox(height: 26),
          GwButton('Continue', onPressed: _submit),
          const SizedBox(height: 14),
          Center(
            child: switchLink(
              'New to Gatewise? ',
              'Create account',
              () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SignUpScreen())),
            ),
          ),
        ],
      ),
    ),
  );
}

class OtpScreen extends StatefulWidget {
  final String phone;
  const OtpScreen({super.key, required this.phone});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  String _otp = '', _err = '';
  bool _checking = false;
  int _wait = 30;
  Timer? _timer;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _wait = 30;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait = (_wait - 1).clamp(0, 30));
      if (_wait == 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _key(String k) {
    if (_checking) return;
    setState(() {
      _err = '';
      if (k == '⌫') {
        if (_otp.isNotEmpty) _otp = _otp.substring(0, _otp.length - 1);
      } else if (_otp.length < 6) {
        _otp += k;
      }
    });
    if (_otp.length == 6) _verify();
  }

  Future<void> _verify() async {
    if (_checking || _otp.length < 6) return;
    setState(() => _checking = true);
    try {
      await app.verifyOtp(widget.phone, _otp);
      navKey.currentState?.popUntil((r) => r.isFirst);
    } catch (e) {
      if (!mounted) return;
      final msg = friendly(e);
      if (app.session != null) {
        // signed in, but joining the estate failed: Root shows the "Join your estate" screen
        toast(msg);
        navKey.currentState?.popUntil((r) => r.isFirst);
        return;
      }
      setState(() {
        _otp = '';
        _err = RegExp('expired|invalid', caseSensitive: false).hasMatch(msg) ? 'That code is wrong or has expired. Try again or resend.' : msg;
      });
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cells = List.generate(6, (i) {
      final filled = i < _otp.length, cursor = i == _otp.length;
      return Expanded(
        child: Container(
          height: 58,
          margin: EdgeInsets.only(right: i < 5 ? 8 : 0),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? G.mint : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cursor ? G.em : (filled ? const Color(0xFF8CC5AB) : G.line), width: cursor ? 2 : 1.5),
          ),
          child: Text(filled ? _otp[i] : '', style: archivo(size: 26, weight: FontWeight.w700)),
        ),
      );
    });
    return Scaffold(
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: (_, e) {
          // lets you type the code with the computer keyboard on the emulator
          if (e is! KeyDownEvent) return KeyEventResult.ignored;
          final ch = e.character;
          if (ch != null && RegExp(r'^\d$').hasMatch(ch)) {
            _key(ch);
            return KeyEventResult.handled;
          }
          if (e.logicalKey == LogicalKeyboardKey.backspace) {
            _key('⌫');
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
                  children: [
                    const Align(alignment: Alignment.centerLeft, child: BackBtn()),
                    const SizedBox(height: 22),
                    h2('Enter your code'),
                    const SizedBox(height: 8),
                    Text.rich(
                      TextSpan(
                        text: 'We sent a 6-digit code by SMS to ',
                        style: archivo(size: 15, color: G.mute),
                        children: [
                          TextSpan(
                            text: prettyPhone(widget.phone),
                            style: archivo(size: 15, weight: FontWeight.w700, color: G.ink),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(children: cells),
                    if (_err.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(_err, style: archivo(size: 14, color: G.badInk)),
                      ),
                    const SizedBox(height: 18),
                    GwButton(_checking ? 'Checking…' : 'Verify and continue', onPressed: _otp.length < 6 || _checking ? null : _verify),
                    const SizedBox(height: 6),
                    GwButton(
                      _wait > 0 ? 'Resend code in ${_wait}s' : 'Resend code',
                      tone: Tone.ghost,
                      onPressed: _wait > 0
                          ? null
                          : () async {
                              await app.sendOtp(widget.phone);
                              setState(_startTimer);
                              toast('New code sent');
                            },
                    ),
                  ],
                ),
              ),
              Container(
                color: G.soft,
                padding: EdgeInsets.fromLTRB(8, 10, 8, MediaQuery.of(context).padding.bottom + 14),
                child: GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 2.4,
                  children: [
                    for (final k in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'])
                      k.isEmpty
                          ? const SizedBox()
                          : Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _key(k),
                                child: Center(
                                  child: k == '⌫'
                                      ? const Icon(Icons.backspace_outlined, color: G.ink, semanticLabel: 'Delete')
                                      : Text(k, style: archivo(size: 24, weight: FontWeight.w600)),
                                ),
                              ),
                            ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
