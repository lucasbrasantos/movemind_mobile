import 'package:flutter/material.dart';

/// Material exclusivo da barra; não altera a opacidade dos cards da Home.
class AppNavigationTheme extends ThemeExtension<AppNavigationTheme> {
  const AppNavigationTheme({
    required this.panel,
    required this.border,
    required this.reflection,
    required this.registerStart,
    required this.registerEnd,
    this.blur = 10,
  });

  static const light = AppNavigationTheme(
    panel: Color(0xBBF3F7FC),
    border: Color(0x806782A3),
    reflection: Color(0xB3FFFFFF),
    registerStart: Color(0xFF008DB8),
    registerEnd: Color(0xFF7045D9),
  );
  static const dark = AppNavigationTheme(
    panel: Color(0x99071326),
    border: Color(0x66627DA5),
    reflection: Color(0x285D91CA),
    registerStart: Color(0xFF009BCB),
    registerEnd: Color(0xFF8854EE),
  );

  final Color panel, border, reflection, registerStart, registerEnd;
  final double blur;

  @override
  AppNavigationTheme copyWith({
    Color? panel,
    Color? border,
    Color? reflection,
    Color? registerStart,
    Color? registerEnd,
    double? blur,
  }) => AppNavigationTheme(
    panel: panel ?? this.panel,
    border: border ?? this.border,
    reflection: reflection ?? this.reflection,
    registerStart: registerStart ?? this.registerStart,
    registerEnd: registerEnd ?? this.registerEnd,
    blur: blur ?? this.blur,
  );

  @override
  AppNavigationTheme lerp(ThemeExtension<AppNavigationTheme>? other, double t) {
    if (other is! AppNavigationTheme) return this;
    return AppNavigationTheme(
      panel: Color.lerp(panel, other.panel, t)!,
      border: Color.lerp(border, other.border, t)!,
      reflection: Color.lerp(reflection, other.reflection, t)!,
      registerStart: Color.lerp(registerStart, other.registerStart, t)!,
      registerEnd: Color.lerp(registerEnd, other.registerEnd, t)!,
      blur: blur + (other.blur - blur) * t,
    );
  }
}

abstract final class AppNavigationMetrics {
  static const registerDiameter = 64.0;
  // static const registerDiameter = 58.0;
  static const registerProjection = 20.0;
  static const iconDiameter = 48.0;
  static const labelSize = 12.0;
}
