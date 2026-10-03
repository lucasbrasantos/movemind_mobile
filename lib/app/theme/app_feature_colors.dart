import 'package:flutter/material.dart';

/// Acentos de domínio. A cor primária continua reservada às ações do app.
class AppFeatureColors extends ThemeExtension<AppFeatureColors> {
  const AppFeatureColors({
    required this.water,
    required this.sleep,
    required this.editorial,
  });

  final Color water;
  final Color sleep;
  final Color editorial;

  Color forType(String type) => type == 'agua' ? water : sleep;

  @override
  AppFeatureColors copyWith({Color? water, Color? sleep, Color? editorial}) =>
      AppFeatureColors(
        water: water ?? this.water,
        sleep: sleep ?? this.sleep,
        editorial: editorial ?? this.editorial,
      );

  @override
  AppFeatureColors lerp(ThemeExtension<AppFeatureColors>? other, double t) {
    if (other is! AppFeatureColors) return this;
    return AppFeatureColors(
      water: Color.lerp(water, other.water, t)!,
      sleep: Color.lerp(sleep, other.sleep, t)!,
      editorial: Color.lerp(editorial, other.editorial, t)!,
    );
  }
}
