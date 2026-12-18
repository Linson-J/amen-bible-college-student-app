import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class C {
  static const navy = Color(0xFF14224A);
  static const ink = Color(0xFF0F1B3D);
  static const blue = Color(0xFF1F3A93);
  static const gold = Color(0xFFE9C46A);
  static const goldDark = Color(0xFFC9971C);
  static const bg = Color(0xFFF6F7FB);
  static const surface = Colors.white;
  static const line = Color(0xFFE1E5EF);
  static const inputBorder = Color(0xFFC9CFDD);
  static const muted = Color(0xFF5B6478);
  static const placeholder = Color(0xFF7A8296);
  static const segmentTrack = Color(0xFFE8EBF3);
  static const progressTrack = Color(0xFFE3E7F3);
  static const green = Color(0xFF1E7A4C);
  static const greenSoft = Color(0xFFE3F3EA);
  static const red = Color(0xFFB42318);
  static const redSoft = Color(0xFFFBE4E1);
  static const pendingBg = Color(0xFFFDF1D6);
  static const pendingFg = Color(0xFF7A4F00);
  static const dueText = Color(0xFF5C3B00);
  static const uploadFill = Color(0xFFEEF1F8);
  static const uploadBorder = Color(0xFF9AA6C4);
  static const heroSub = Color(0xFFD5DCF2);
}

// Spectral and Figtree are bundled in assets/fonts (no runtime download). Only Tamil still uses google_fonts.
TextStyle spectral(double size, {FontWeight w = FontWeight.w600, Color color = C.ink, FontStyle? style, double? height}) =>
    TextStyle(fontFamily: 'Spectral', fontSize: size, fontWeight: w, color: color, fontStyle: style, height: height);

TextStyle figtree(double size, {FontWeight w = FontWeight.w400, Color color = C.ink, double? height}) => TextStyle(
    fontFamily: 'Figtree',
    fontSize: size,
    fontWeight: w,
    color: color,
    height: height,
    fontVariations: [FontVariation('wght', w.value.toDouble())]);

TextStyle tamil(double size, {FontWeight w = FontWeight.w600, Color color = C.goldDark}) =>
    GoogleFonts.notoSansTamil(fontSize: size, fontWeight: w, color: color);

ThemeData buildTheme() {
  OutlineInputBorder b(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c, width: w));
  final base = ThemeData(useMaterial3: true, colorSchemeSeed: C.blue, scaffoldBackgroundColor: C.bg, fontFamily: 'Figtree');
  return base.copyWith(
    // Same smooth transition on every platform.
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: C.surface,
      hintStyle: figtree(15, color: C.placeholder),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: b(C.inputBorder),
      enabledBorder: b(C.inputBorder),
      focusedBorder: b(C.goldDark, 3),
      errorBorder: b(C.red),
      focusedErrorBorder: b(C.red, 3),
    ),
  );
}
