import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens taken from the Google Stitch export (DESIGN.md, "Campus Compass").
class AppColors {
  // Temu brand palette
  static const navy = Color(0xFF0F2C59);
  static const amber = Color(0xFFDACA03);
  static const amberDark = Color(0xFF0F2C59);
  static const teal = Color(0xFF00A9FF);
  static const slate = Color(0xFF64748B);
  static const canvas = Color(0xFFF8F9FA);
  static const border = Color(0xFFE2E8F0);
  static const ink = Color(0xFF0B1C30);

  // Lost item status
  static const lostBg = Color(0xFFFFE4E6);
  static const lostFg = Color(0xFFBE123C);
  static const lostBorder = Color(0xFFFDA4AF);

  // Found item status
  static const foundBg = Color(0xFFCCFBF1);
  static const foundFg = Color(0xFF0F766E);
  static const foundBorder = Color(0xFF5EEAD4);

  // Report status
  static const openBg = Color(0xFFEFF6FF);
  static const openFg = Color(0xFF1D4ED8);
  static const openBorder = Color(0xFFBFDBFE);

  static const matchedBg = Color(0xFFFEF3C7);
  static const matchedFg = Color(0xFFB45309);
  static const matchedBorder = Color(0xFFFDE68A);

  static const resolvedBg = Color(0xFFECFDF5);
  static const resolvedFg = Color(0xFF047857);
  static const resolvedBorder = Color(0xFFA7F3D0);
}

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.navy,
    onPrimary: Colors.white,
    secondary: AppColors.amber,
    onSecondary: AppColors.amberDark,
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    surface: Colors.white,
    onSurface: AppColors.ink,
    outline: Color(0xFFCBD5E1),
    outlineVariant: AppColors.border,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.canvas,
    // Plus Jakarta Sans is downloaded on first use (needs internet once).
    // Offline it falls back to the default font - the app still works.
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.navy,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.navy),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: AppColors.navy,
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    chipTheme: const ChipThemeData(
      shape: StadiumBorder(),
      backgroundColor: Colors.white,
      selectedColor: Color(0xFFE8F7FF),
      side: BorderSide(color: AppColors.border),
      labelStyle: TextStyle(fontWeight: FontWeight.w600),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0xFFE8F7FF),
    ),
  );
}
