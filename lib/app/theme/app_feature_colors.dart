import 'package:flutter/material.dart';

/// Acentos de domínio. A cor primária continua reservada às ações do app.
class AppFeatureColors extends ThemeExtension<AppFeatureColors> {
  const AppFeatureColors({
    required this.water,
    required this.sleep,
    required this.editorial,
    Color? meal,
    Color? protein,
    Color? carbohydrate,
    Color? fat,
  }) : meal = meal ?? editorial,
       protein = protein ?? water,
       carbohydrate = carbohydrate ?? water,
       fat = fat ?? sleep;

  final Color water;
  final Color sleep;
  final Color editorial;
  final Color meal;
  final Color protein;
  final Color carbohydrate;
  final Color fat;

  Color forType(String type) => switch (type) {
    'agua' => water,
    'sono' => sleep,
    'alimentacao' || 'refeicao' => meal,
    _ => editorial,
  };

  @override
  AppFeatureColors copyWith({
    Color? water,
    Color? sleep,
    Color? editorial,
    Color? meal,
    Color? protein,
    Color? carbohydrate,
    Color? fat,
  }) => AppFeatureColors(
    water: water ?? this.water,
    sleep: sleep ?? this.sleep,
    editorial: editorial ?? this.editorial,
    meal: meal ?? this.meal,
    protein: protein ?? this.protein,
    carbohydrate: carbohydrate ?? this.carbohydrate,
    fat: fat ?? this.fat,
  );

  @override
  AppFeatureColors lerp(ThemeExtension<AppFeatureColors>? other, double t) {
    if (other is! AppFeatureColors) return this;
    return AppFeatureColors(
      water: Color.lerp(water, other.water, t)!,
      sleep: Color.lerp(sleep, other.sleep, t)!,
      editorial: Color.lerp(editorial, other.editorial, t)!,
      meal: Color.lerp(meal, other.meal, t)!,
      protein: Color.lerp(protein, other.protein, t)!,
      carbohydrate: Color.lerp(carbohydrate, other.carbohydrate, t)!,
      fat: Color.lerp(fat, other.fat, t)!,
    );
  }
}
