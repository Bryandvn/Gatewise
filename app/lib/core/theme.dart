import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Gatewise colours, taken from the web app.
class G {
  static const em = Color(0xFF0E5E45); // deep emerald
  static const emLight = Color(0xFF178A64);
  static const ink = Color(0xFF0A3326);
  static const gold = Color(0xFFFFC928);
  static const goldInk = Color(0xFF1D1600);
  static const mint = Color(0xFFE8F3EE);
  static const line = Color(0xFFE1EBE5);
  static const mute = Color(0xFF56685F);
  static const soft = Color(0xFFF1F7F4);
  static const peach = Color(0xFFFFE6D1);
  static const sage = Color(0xFFEEF3E2);
  static const tile = Color(0xFFDCEFE5);
  static const ok = Color(0xFF0E9A4C);
  static const bad = Color(0xFFD42A2F);
  static const coral = Color(0xFFFF5A3C);
  static const wa = Color(0xFF1FA855);
  static const okBg = Color(0xFFDFF5E8);
  static const okInk = Color(0xFF0B6B35);
  static const badBg = Color(0xFFFFE5DF);
  static const badInk = Color(0xFFB42A15);
  static const tokenBg = Color(0xFF16120A);
  static const tokenInk = Color(0xFFCBB98A);

  // guard (dark) screens
  static const gBg = Color(0xFF0B0F0E);
  static const gPanel = Color(0xFF161D1B);
  static const gKey = Color(0xFF1D2624);
  static const gLine = Color(0xFF23302C);
  static const gMute = Color(0xFF86A094);
}

TextStyle archivo({double size = 16, FontWeight weight = FontWeight.w400, Color? color, double? spacing, double? height}) => GoogleFonts.archivo(
  fontSize: size,
  fontWeight: weight,
  color: color,
  letterSpacing: spacing,
  height: height,
  fontFeatures: const [FontFeature.tabularFigures()],
);

ThemeData gatewiseTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: G.em, primary: G.em, secondary: G.gold, surface: Colors.white),
    scaffoldBackgroundColor: Colors.white,
  );
  final text = GoogleFonts.archivoTextTheme(base.textTheme).apply(bodyColor: G.ink, displayColor: G.ink);
  OutlineInputBorder border(Color c, [double w = 1.5]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c, width: w),
  );
  return base.copyWith(
    textTheme: text,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: border(G.line),
      focusedBorder: border(G.em),
      disabledBorder: border(G.line),
      border: border(G.line),
      hintStyle: archivo(color: const Color(0xFF9AA8A1)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: G.ink,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: archivo(size: 14, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? G.coral : const Color(0xFFCADBD2)),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
  );
}
