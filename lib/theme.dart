import 'package:flutter/material.dart';

class ViseTubeTheme {
  static const Color background = Color(0xFF0A1828);
  static const Color backgroundTop = Color(0xFF0D2036);
  static const Color surface = Color(0xFF12233A);
  static const Color surfaceLight = Color(0xFF1B3049);
  static const Color chipBackground = Color(0xFF1C2B3C);
  static const Color badgeRed = Color(0xFFE53935);
  static const Color brandRed = Color(0xFFFF0033);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFB8C4D4);
  static const Color textMuted = Color(0xFF8FA3B8);

  /// Chip pil di baris kategori: tinggi tetap, sudut penuh, teks tebal.
  static const double chipHeight = 34;
  static const double chipRadius = chipHeight / 2;
  static const double cardRadius = 10;

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: Colors.white,
        secondary: Color(0xFF7FB3D5),
        surface: surface,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      cardTheme: const CardThemeData(color: surface, elevation: 0),
      chipTheme: ChipThemeData(
        backgroundColor: chipBackground,
        selectedColor: Colors.white,
        labelStyle: const TextStyle(
          color: textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        secondaryLabelStyle: const TextStyle(
          color: background,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        shape: const StadiumBorder(),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: background,
        selectedItemColor: Colors.white,
        unselectedItemColor: textMuted,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
        selectedLabelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: textMuted),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(color: textPrimary),
        bodySmall: TextStyle(color: textSecondary),
      ),
    );
  }
}
