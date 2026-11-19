import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_feature_colors.dart';
import 'app_navigation_theme.dart';
import 'app_tokens.dart';

class AppTheme {
  const AppTheme._();

  static const _light = _Palette(
    background: Color(0xFFF3F7FC),
    surface: Color(0xFFFFFFFF),
    input: Color(0xFFEAF1F8),
    text: Color(0xFF10213A),
    muted: Color(0xFF52637A),
    primary: Color(0xFF1769AA),
    vitalAccent: Color(0xFF187A47),
    waterAccent: Color(0xFF006B92),
    sleepAccent: Color(0xFF7543C0),
    mealAccent: Color(0xFF9A5600),
    editorialAccent: Color(0xFF9A009A),
    onPrimary: Color(0xFFFFFFFF),
    outline: Color(0xFF788CA3),
    decorativeOutline: Color(0xFFCBD8E6),
  );
  static const _dark = _Palette(
    background: Color(0xFF050E1E),
    surface: Color(0xFF071326),
    input: Color(0xFF102644),
    text: Color(0xFFDAE6FF),
    muted: Color(0xFF98ACD1),
    primary: Color(0xFF81B6FF),
    vitalAccent: Color(0xFF66E48C),
    waterAccent: Color(0xFF25C9F5),
    sleepAccent: Color(0xFFBB91FF),
    mealAccent: Color(0xFFFFB45B),
    editorialAccent: Color(0xFFFF5BE9),
    onPrimary: Color(0xFF003362),
    outline: Color(0xFF627DA5),
    decorativeOutline: Color(0xFF354868),
  );

  static ThemeData light() => _build(_light, Brightness.light);
  static ThemeData dark() => _build(_dark, Brightness.dark);

  static SystemUiOverlayStyle systemOverlayStyle(Brightness brightness) =>
      (brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
          );

  static ThemeData _build(_Palette palette, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF81B6FF),
          brightness: brightness,
        ).copyWith(
          primary: palette.primary,
          tertiary: palette.vitalAccent,
          onPrimary: palette.onPrimary,
          surface: palette.surface,
          onSurface: palette.text,
          onSurfaceVariant: palette.muted,
          outline: palette.outline,
          outlineVariant: palette.decorativeOutline,
          surfaceContainerLowest: palette.background,
          surfaceContainerLow: palette.surface,
          surfaceContainer: palette.input,
          surfaceContainerHigh: palette.input,
          surfaceContainerHighest: palette.input,
        );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'BeVietnamPro',
    );
    final text = base.textTheme;
    TextStyle heading(TextStyle? style, FontWeight weight) => style!.copyWith(
      fontFamily: 'Montserrat',
      fontWeight: weight,
      color: scheme.onSurface,
    );
    final textTheme = text.copyWith(
      displayLarge: heading(text.displayLarge, FontWeight.w700),
      displayMedium: heading(text.displayMedium, FontWeight.w700),
      displaySmall: heading(text.displaySmall, FontWeight.w700),
      headlineLarge: heading(text.headlineLarge, FontWeight.w700),
      headlineMedium: heading(text.headlineMedium, FontWeight.w700),
      headlineSmall: heading(text.headlineSmall, FontWeight.w700),
      titleLarge: heading(text.titleLarge, FontWeight.w600),
      titleMedium: heading(text.titleMedium, FontWeight.w600),
      titleSmall: heading(text.titleSmall, FontWeight.w600),
      bodyLarge: text.bodyLarge!.copyWith(color: scheme.onSurface),
      bodyMedium: text.bodyMedium!.copyWith(color: scheme.onSurface),
      bodySmall: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant),
      labelLarge: text.labelLarge!.copyWith(fontWeight: FontWeight.w600),
      labelMedium: text.labelMedium!.copyWith(fontWeight: FontWeight.w600),
      labelSmall: text.labelSmall!.copyWith(
        fontWeight: FontWeight.w500,
        color: scheme.onSurfaceVariant,
      ),
    );
    const controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadii.control)),
    );
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    );
    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[
        brightness == Brightness.dark
            ? AppNavigationTheme.dark
            : AppNavigationTheme.light,
        AppFeatureColors(
          water: palette.waterAccent,
          sleep: palette.sleepAccent,
          editorial: palette.editorialAccent,
          meal: palette.mealAccent,
          protein: brightness == Brightness.light
              ? const Color(0xFF14733E)
              : palette.vitalAccent,
          carbohydrate: palette.waterAccent,
          fat: palette.sleepAccent,
        ),
      ],
      scaffoldBackgroundColor: palette.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: systemOverlayStyle(brightness),
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        constraints: const BoxConstraints(minHeight: minimumTouchTarget),
        contentPadding: buttonPadding,
        labelStyle: textTheme.bodyMedium!.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.bodyMedium!.copyWith(
          color: scheme.primary,
        ),
        hintStyle: textTheme.bodyMedium!.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: _inputBorder(scheme.outline),
        enabledBorder: _inputBorder(scheme.outline),
        focusedBorder: _inputBorder(scheme.primary, width: 1.5),
        errorBorder: _inputBorder(scheme.error),
        focusedErrorBorder: _inputBorder(scheme.error, width: 1.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.12),
          disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
          minimumSize: const Size.fromHeight(minimumTouchTarget),
          padding: buttonPadding,
          shape: controlShape,
          elevation: 0,
          textStyle: textTheme.labelLarge,
          animationDuration: AppMotion.fast,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size.fromHeight(minimumTouchTarget),
          padding: buttonPadding,
          shape: controlShape,
          side: BorderSide(color: scheme.outline),
          textStyle: textTheme.labelLarge,
          animationDuration: AppMotion.fast,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(minimumTouchTarget, minimumTouchTarget),
          textStyle: textTheme.labelLarge,
          animationDuration: AppMotion.fast,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: BorderSide(color: color, width: width),
      );
}

class _Palette {
  const _Palette({
    required this.background,
    required this.surface,
    required this.input,
    required this.text,
    required this.muted,
    required this.primary,
    required this.vitalAccent,
    required this.waterAccent,
    required this.sleepAccent,
    required this.mealAccent,
    required this.editorialAccent,
    required this.onPrimary,
    required this.outline,
    required this.decorativeOutline,
  });
  final Color background;
  final Color surface;
  final Color input;
  final Color text;
  final Color muted;
  final Color primary;
  final Color vitalAccent;
  final Color waterAccent;
  final Color sleepAccent;
  final Color mealAccent;
  final Color editorialAccent;
  final Color onPrimary;
  final Color outline;
  final Color decorativeOutline;
}
