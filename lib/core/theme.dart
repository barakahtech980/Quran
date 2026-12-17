import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const deepGreen = Color(0xFF0B3D2E);
  static const green = Color(0xFF0B6E4F);
  static const gold = Color(0xFFC9A227);
  static const parchment = Color(0xFFF6F1E3);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: green, brightness: b);
    final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: b);
    return base.copyWith(
      textTheme: GoogleFonts.nunitoTextTheme(base.textTheme),
      scaffoldBackgroundColor: b == Brightness.light ? parchment : null,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        scrolledUnderElevation: 1,
        backgroundColor: b == Brightness.light ? parchment : null,
      ),
    );
  }

  /// Arabic Quran text.
  static TextStyle arabic(double size, {Color? color}) =>
      GoogleFonts.amiri(fontSize: size, height: 2.0, color: color);

  /// Urdu translation text.
  static TextStyle urdu(double size, {Color? color}) =>
      GoogleFonts.notoNastaliqUrdu(fontSize: size, height: 2.2, color: color);
}
