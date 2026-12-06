import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/ui.dart';
import 'auth_screens.dart';

void _push(BuildContext c, Widget w) =>
    Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
        child: Column(
          children: [
            h2(
              'Your estate gate sorted,\nin your pocket',
              size: 27,
              align: TextAlign.center,
            ),
            const SizedBox(height: 12),
            muted(
              'Invite visitors with a code, pay your levy and buy electricity, all from one app.',
              size: 15,
              align: TextAlign.center,
            ),
            const Expanded(child: _PhoneMock()),
            const Dots(0),
            const SizedBox(height: 18),
            GwButton(
              'CONTINUE',
              onPressed: () async =>
                  _push(context, const OnboardScreen(page: 1)),
            ),
            const SizedBox(height: 14),
            _SwitchLink(
              text: 'Already a resident? ',
              link: 'Sign in',
              onTap: () => _push(context, const SignInScreen()),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SwitchLink extends StatelessWidget {
  final String text, link;
  final VoidCallback onTap;
  const _SwitchLink({
    required this.text,
    required this.link,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Text.rich(
      TextSpan(
        text: text,
        style: archivo(size: 15, color: G.mute),
        children: [
          TextSpan(
            text: link,
            style: archivo(size: 15, weight: FontWeight.w700, color: G.em),
          ),
        ],
      ),
    ),
  );
}

Widget switchLink(String text, String link, VoidCallback onTap) =>
    _SwitchLink(text: text, link: link, onTap: onTap);

Widget _chip({
  required Widget icon,
  required String title,
  required String sub,
}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    boxShadow: const [
      BoxShadow(
        color: Color(0x590A3326),
        blurRadius: 24,
        offset: Offset(0, 12),
        spreadRadius: -12,
      ),
    ],
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      icon,
      const SizedBox(width: 8),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: archivo(size: 12, weight: FontWeight.w700)),
          Text(sub, style: archivo(size: 12, color: G.mute)),
        ],
      ),
    ],
  ),
);

Widget _round(Color bg, Color fg, IconData i) => Container(
  width: 26,
  height: 26,
  decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
  child: Icon(i, size: 14, color: fg),
);

class _PhoneMock extends StatelessWidget {
  const _PhoneMock();
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 260,
          height: 260,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0xFFEEF6F2), Color(0xFFE2EFE8)],
            ),
          ),
        ),
        Positioned(
          bottom: 22,
          child: Container(
            width: 150,
            height: (c.maxHeight - 40).clamp(200, 290),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: G.ink,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x8C0A3326),
                  blurRadius: 40,
                  offset: Offset(0, 24),
                  spreadRadius: -22,
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 46,
                      height: 6,
                      decoration: BoxDecoration(
                        color: G.ink,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Wordmark(size: 10),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: G.em,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Gate pass · Tunde',
                          style: archivo(
                            size: 8,
                            color: const Color(0xFFBCDCCD),
                          ),
                        ),
                        Text(
                          '482 913',
                          style: archivo(
                            size: 19,
                            weight: FontWeight.w800,
                            color: Colors.white,
                            spacing: 1,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: G.gold,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            'VALID TODAY',
                            style: archivo(
                              size: 7.5,
                              weight: FontWeight.w700,
                              color: G.goldInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 7,
                    decoration: BoxDecoration(
                      color: G.mint,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FractionallySizedBox(
                    widthFactor: .7,
                    child: Container(
                      height: 7,
                      decoration: BoxDecoration(
                        color: G.mint,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: G.wa,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'Share on WhatsApp',
                      textAlign: TextAlign.center,
                      style: archivo(
                        size: 8.5,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: 30,
          child: _chip(
            icon: _round(
              const Color(0xFF12A150),
              Colors.white,
              Icons.check_rounded,
            ),
            title: 'Access granted',
            sub: 'Main gate · 2:58 pm',
          ),
        ),
        Positioned(
          right: 0,
          top: 120,
          child: _chip(
            icon: _round(
              const Color(0xFFFFF3C4),
              const Color(0xFFC08F00),
              Icons.bolt_rounded,
            ),
            title: '44.0 kWh token',
            sub: 'Paid ₦10,000',
          ),
        ),
        Positioned(
          left: 16,
          bottom: 56,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: G.em,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Levy paid',
                  style: archivo(
                    size: 12,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.check_rounded, size: 14, color: Colors.white),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// The two intro pages after Welcome.
class OnboardScreen extends StatelessWidget {
  final int page;
  const OnboardScreen({super.key, required this.page});

  @override
  Widget build(BuildContext context) {
    final one = page == 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _push(context, const SignUpScreen()),
                  child: Text(
                    'Skip',
                    style: archivo(weight: FontWeight.w600, color: G.em),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: one ? G.mint : const Color(0xFFFFF3C4),
                    borderRadius: BorderRadius.circular(32),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: one ? const _PassArt() : const _TokenArt(),
                ),
              ),
              const SizedBox(height: 24),
              Dots(page, align: MainAxisAlignment.start),
              const SizedBox(height: 12),
              h2(
                one
                    ? 'Invite guests in seconds'
                    : 'Buy power, get your token instantly',
              ),
              const SizedBox(height: 10),
              muted(
                one
                    ? 'Make a one-time or timed code, share it on WhatsApp, and the guard checks it at the gate, even with no network.'
                    : 'Top up any prepaid meter in your home. The 20-digit token lands in the app, ready to share.',
                size: 16,
              ),
              const SizedBox(height: 20),
              GwButton(
                one ? 'Next' : 'Get started',
                onPressed: () async => _push(
                  context,
                  one ? const OnboardScreen(page: 2) : const SignUpScreen(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PassArt extends StatelessWidget {
  const _PassArt();
  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Transform.rotate(
        angle: -.07,
        child: Container(
          width: 210,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          decoration: BoxDecoration(
            color: G.em,
            borderRadius: BorderRadius.circular(26),
            boxShadow: const [
              BoxShadow(
                color: Color(0xB30E5E45),
                blurRadius: 30,
                offset: Offset(0, 18),
                spreadRadius: -18,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Gate pass for',
                style: archivo(size: 12, color: const Color(0xFFBCDCCD)),
              ),
              Text(
                'Tunde Adebayo',
                style: archivo(weight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                '482 913',
                style: archivo(
                  size: 34,
                  weight: FontWeight.w800,
                  spacing: 2.7,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'One-time · until 11:59 pm',
                style: archivo(size: 12, color: const Color(0xFFBCDCCD)),
              ),
            ],
          ),
        ),
      ),
      Positioned(
        right: 20,
        bottom: 40,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sent to Tunde',
                style: archivo(size: 13, weight: FontWeight.w700),
              ),
              Text('via WhatsApp', style: archivo(size: 12, color: G.mute)),
            ],
          ),
        ),
      ),
      Positioned(
        left: 20,
        top: 30,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: G.gold,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            'No more gate calls',
            style: archivo(size: 13, weight: FontWeight.w700, color: G.goldInk),
          ),
        ),
      ),
    ],
  );
}

class _TokenArt extends StatelessWidget {
  const _TokenArt();
  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Transform.rotate(
        angle: .05,
        child: Container(
          width: 230,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          decoration: BoxDecoration(
            color: G.tokenBg,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Token ready · Main house',
                style: archivo(size: 12, color: G.tokenInk),
              ),
              const SizedBox(height: 10),
              Text(
                '3816 0472 9951\n2208 6634',
                style: archivo(
                  size: 21,
                  weight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '44.0 kWh',
                    style: archivo(
                      size: 13,
                      weight: FontWeight.w700,
                      color: G.gold,
                    ),
                  ),
                  Text('₦10,000', style: archivo(size: 13, color: G.tokenInk)),
                ],
              ),
            ],
          ),
        ),
      ),
      Positioned(
        left: 20,
        bottom: 36,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Paid from wallet',
                style: archivo(size: 13, weight: FontWeight.w700),
              ),
              Text('In seconds', style: archivo(size: 12, color: G.mute)),
            ],
          ),
        ),
      ),
    ],
  );
}
