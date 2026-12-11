import 'package:flutter/material.dart';

class ClinicalColors {
  // Strict 4-Color Clinical Palette: Black, White, Red (Emergency), Green (Normal)
  static const Color emergencyRed = Color(0xFFDC2626);
  static const Color normalGreen = Color(0xFF16A34A);

  static const Color pureBlack = Color(0xFF0A0A0A);
  static const Color darkSurface = Color(0xFF141414);
  static const Color darkBorder = Color(0xFF262626);

  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF8FAFC);
  static const Color lightBorder = Color(0xFFE2E8F0);
}

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: ClinicalColors.lightSurface,
    colorScheme: const ColorScheme.light(
      primary: ClinicalColors.emergencyRed,
      secondary: ClinicalColors.normalGreen,
      surface: ClinicalColors.pureWhite,
      onSurface: ClinicalColors.pureBlack,
      onPrimary: ClinicalColors.pureWhite,
      onSecondary: ClinicalColors.pureWhite,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ClinicalColors.pureBlack,
      foregroundColor: ClinicalColors.pureWhite,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: ClinicalColors.pureWhite,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: ClinicalColors.lightBorder, width: 1.2),
      ),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: ClinicalColors.pureBlack,
    colorScheme: const ColorScheme.dark(
      primary: ClinicalColors.emergencyRed,
      secondary: ClinicalColors.normalGreen,
      surface: ClinicalColors.darkSurface,
      onSurface: ClinicalColors.pureWhite,
      onPrimary: ClinicalColors.pureWhite,
      onSecondary: ClinicalColors.pureWhite,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ClinicalColors.darkSurface,
      foregroundColor: ClinicalColors.pureWhite,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: ClinicalColors.darkSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: ClinicalColors.darkBorder, width: 1.2),
      ),
    ),
  );
}
