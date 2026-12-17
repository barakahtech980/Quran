import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const emerald = Color(0xFF0B6B52);
  static const deep = Color(0xFF063B2E);
  static const mint = Color(0xFF1F9275);
  static const gold = Color(0xFFC8A24A);
  static const goldLight = Color(0xFFEAD48F);
  static const ivory = Color(0xFFFAF7F0);

  // Older names used around the app.
  static const deepGreen = deep;
  static const green = emerald;
  static const parchment = ivory;

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: emerald,
      brightness: b,
      surface: dark ? const Color(0xFF12201B) : Colors.white,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: b);
    return base.copyWith(
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme),
      scaffoldBackgroundColor: dark ? const Color(0xFF0A1511) : ivory,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: dark ? const Color(0xFF0A1511) : ivory,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: dark ? Colors.white : deep,
        ),
        iconTheme: IconThemeData(color: dark ? Colors.white : deep),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF12201B) : Colors.white,
      ),
    );
  }

  /// Card decoration with a soft shadow.
  static BoxDecoration card(BuildContext context, {double radius = 20}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(dark ? 0.35 : 0.07),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  static const headerGradient = LinearGradient(
    colors: [deep, emerald],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const goldGradient = LinearGradient(
    colors: [Color(0xFFD9B75C), Color(0xFFB98F32)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Arabic Quran text. [style] 0 = Amiri Quran, 1 = Scheherazade New.
  static TextStyle quran(double size, {Color? color, int style = 0}) {
    return style == 1
        ? GoogleFonts.scheherazadeNew(fontSize: size, height: 2.0, color: color)
        : GoogleFonts.amiriQuran(fontSize: size, height: 2.0, color: color);
  }

  static TextStyle arabic(double size, {Color? color}) =>
      GoogleFonts.amiri(fontSize: size, height: 2.0, color: color);

  static TextStyle urdu(double size, {Color? color}) =>
      GoogleFonts.notoNastaliqUrdu(fontSize: size, height: 2.2, color: color);
}
