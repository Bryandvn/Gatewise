import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/ui.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  Widget _haze(double w, double h, double left, double topFrac, double angle, List<Color> colors, Size size) => Positioned(
    left: left,
    top: size.height * topFrac,
    child: Transform.rotate(
      angle: angle,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(h),
            gradient: LinearGradient(colors: colors),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Color(0xFFF6F9F7)]),
        ),
        child: Stack(
          children: [
            _haze(620, 190, -60, .16, -.28, const [Colors.transparent, Color(0xE6D6E8DE), Color(0x99ECF4EF), Colors.transparent], size),
            _haze(540, 150, -190, .58, .21, const [Colors.transparent, Color(0xF2ECF2E0), Colors.transparent], size),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Wordmark(size: 48),
                  const SizedBox(height: 10),
                  Text('SMART ESTATE LIVING', style: archivo(size: 12, spacing: 3.8, color: const Color(0xFF62756C))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
