import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF325666);
  static const Color secondaryColor = Color(0xFFFFFFFF);
  static const Color tertiaryColor = Color(0xFF252525);

  // static const Color primaryColor = Color(0xFF0A0A0A);
  // static const Color secondaryColor = Color(0xFFF18524);
  // static const Color tertiaryColor = Color(0xFF616161);

  // static const Color primaryColor = Color(0xFFEA0B1E);
  // static const Color secondaryColor = Color(0xFFFFFFFF);
  // static const Color tertiaryColor = Color(0xFF000000);

  static ThemeData movemind() {
    return _buildTheme(
      primary: primaryColor,
      secondary: secondaryColor,
      tertiary: tertiaryColor,
    );
  }

  static ThemeData custom({
    required Color primary,
    required Color secondary,
    required Color tertiary,
  }) {
    return _buildTheme(
      primary: primary,
      secondary: secondary,
      tertiary: tertiary,
    );
  }

  static ThemeData _buildTheme({
    required Color primary,
    required Color secondary,
    required Color tertiary,
  }) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: secondary,
      tertiary: tertiary,
    );

    final inputRadius = BorderRadius.circular(24);
    final buttonRadius = BorderRadius.circular(24);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: primary.withValues(alpha: 0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: primary.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: primary.withValues(alpha: 1)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary,
          foregroundColor: tertiary,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: buttonRadius),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: secondary),
          backgroundColor: tertiary,
          foregroundColor: secondary,
          shape: RoundedRectangleBorder(borderRadius: buttonRadius),
        ),
      ),
    );
  }
}
