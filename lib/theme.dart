import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens from the TEMU campus noticeboard design system.
class AppColors {
  // Shared TEMU Profile and Authentication palette.
  static const temuNavy = Color(0xFF0B2545);
  static const temuCyan = Color(0xFF0096FF);
  static const temuGold = Color(0xFFEAB308);
  static const temuBorder = Color(0xFFE2E8F0);
  // Campus navy, amber for attention, and teal for found/success states.
  static const darkNavy = Color(0xFF1E3A8A);
  static const cyan = Color(0xFF2563EB);
  static const gold = Color(0xFFF59E0B);
  static const offWhite = Color(0xFFF8FAFC);
  static const auroraPurple = Color(0xFF0D9488);

  // Tints & containers
  static const auroraPurpleTint = Color(0xFFEADDFF);
  static const cyanTint = Color(0xFFEFF6FF);
  static const goldTint = Color(0xFFFEF3C7);
  static const primaryContainer = Color(0xFFDBEAFE);
  static const onPrimaryContainer = Color(0xFF001C3B);
  static const secondary = Color(0xFF0D9488);
  static const secondaryContainer = Color(0xFFCCFBF1);
  static const surfaceContainerLow = Color(0xFFFFFFFF);
  static const surfaceContainer = Color(0xFFEFF0F9);
  static const surfaceContainerHigh = Color(0xFFE0E2EB);
  static const onSurfaceVariant = Color(0xFF44474E);
  static const outlineVariant = Color(0xFFC4C6CF);

  // Semantic success / error
  static const success = Color(0xFF0E7A4D);
  static const successContainer = Color(0xFFD1FAE5);
  static const onSuccessContainer = Color(0xFF064E3B);
  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);

  // Backwards-compatible aliases used across existing screens/widgets
  static const navy = darkNavy;
  static const amber = gold;
  static const amberDark = darkNavy;
  static const teal = Color(0xFF0D9488);
  static const slate = Color(0xFF64748B);
  static const canvas = offWhite;
  static const border = Color(0xFFE2E8F0);
  static const ink = darkNavy;

  // Lost item status
  static const lostBg = Color(0xFFFFE4E6);
  static const lostFg = Color(0xFFBE123C);
  static const lostBorder = Color(0xFFFDA4AF);

  // Found item status
  static const foundBg = Color(0xFFCCFBF1);
  static const foundFg = Color(0xFF0F766E);
  static const foundBorder = Color(0xFF5EEAD4);

  // Report status
  static const openBg = cyanTint;
  static const openFg = darkNavy;
  static const openBorder = primaryContainer;

  static const matchedBg = goldTint;
  static const matchedFg = Color(0xFF92400E);
  static const matchedBorder = Color(0xFFFDE68A);

  static const resolvedBg = successContainer;
  static const resolvedFg = success;
  static const resolvedBorder = Color(0xFFA7F3D0);

  // Restrained brand tints for the legacy quick-report route.
  static const auroraGradient = LinearGradient(
    colors: [darkNavy, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const auroraAmbientGradient = LinearGradient(
    colors: [Color(0xFFEAF1FF), Color(0xFFF0FDFA), offWhite],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: darkNavy.withValues(alpha: 0.06),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];
}

/// Typography helpers for the TEMU campus UI.
class AppText {
  static TextStyle display({
    double size = 28,
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.darkNavy,
    double? height,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: -0.3,
      );

  static TextStyle mono({
    double size = 14,
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.darkNavy,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: 0.5,
      );
}

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.darkNavy,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    secondary: AppColors.secondary,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.secondaryContainer,
    error: AppColors.error,
    onError: Colors.white,
    surface: AppColors.surfaceContainerLow,
    onSurface: AppColors.darkNavy,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    outline: AppColors.slate,
    outlineVariant: AppColors.outlineVariant,
  );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final bodyTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
      .apply(bodyColor: AppColors.darkNavy, displayColor: AppColors.darkNavy);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.offWhite,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _CampusPageTransitionsBuilder(),
        TargetPlatform.iOS: _CampusPageTransitionsBuilder(),
        TargetPlatform.windows: _CampusPageTransitionsBuilder(),
        TargetPlatform.macOS: _CampusPageTransitionsBuilder(),
        TargetPlatform.linux: _CampusPageTransitionsBuilder(),
      },
    ),
    textTheme: bodyTheme.copyWith(
      displayLarge: AppText.display(size: 32, weight: FontWeight.w700),
      headlineMedium: AppText.display(size: 24, weight: FontWeight.w700),
      headlineSmall: AppText.display(size: 20, weight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.offWhite,
      foregroundColor: AppColors.darkNavy,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: AppText.display(size: 20, weight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side:
            BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.darkNavy,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 50),
        foregroundColor: AppColors.darkNavy,
        side: BorderSide(
            color: AppColors.outlineVariant.withValues(alpha: 0.8), width: 1.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      backgroundColor: AppColors.surfaceContainerLow,
      selectedColor: AppColors.cyanTint,
      side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
      labelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600, fontSize: 13),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surfaceContainerLow.withValues(alpha: 0.92),
      indicatorColor: AppColors.cyanTint,
      labelTextStyle: WidgetStatePropertyAll(
        GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 12),
      ),
    ),
  );
}

class _CampusPageTransitionsBuilder extends PageTransitionsBuilder {
  const _CampusPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.04, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
