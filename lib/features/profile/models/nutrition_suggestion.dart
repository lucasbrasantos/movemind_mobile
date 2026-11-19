import 'profile_models.dart';

class NutritionSuggestionInput {
  const NutritionSuggestionInput({
    required this.age,
    required this.weight,
    required this.height,
    required this.sexParameter,
    required this.activity,
  });
  final int age;
  final double weight, height;
  final String sexParameter, activity;
  Map<String, dynamic> toJson() => {
    'idadeAnos': age,
    'pesoKg': weight,
    'alturaCm': height,
    'parametroSexo': sexParameter,
    'nivelAtividade': activity,
  };
}

class NutritionSuggestion {
  const NutritionSuggestion({
    required this.calories,
    required this.protein,
    required this.carbohydrates,
    required this.fat,
    required this.method,
  });
  final double calories, protein, carbohydrates, fat;
  final String method;
  factory NutritionSuggestion.fromJson(Map<String, dynamic> json) {
    double read(String key) {
      final value = json[key];
      if (value is! num || !value.isFinite || value <= 0) {
        throw invalidProfileData();
      }
      return value.toDouble();
    }

    if (json['finalidade'] != 'manutencao' ||
        json['metodo'] != 'henry_2005_peso_altura_v1') {
      throw invalidProfileData();
    }
    return NutritionSuggestion(
      calories: read('caloriasKcal'),
      protein: read('proteinasG'),
      carbohydrates: read('carboidratosDisponiveisG'),
      fat: read('gordurasG'),
      method: json['metodo'] as String,
    );
  }
}
