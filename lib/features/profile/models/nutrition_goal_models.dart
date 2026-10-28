import 'profile_models.dart';

/// Four independent, daily targets. Null is an explicit absence of a target.
class NutritionGoalSnapshot {
  const NutritionGoalSnapshot({
    required this.start,
    this.end,
    this.calories,
    this.protein,
    this.carbohydrates,
    this.fat,
  });
  final DateTime start;
  final DateTime? end;
  final double? calories, protein, carbohydrates, fat;
  bool get hasTargets =>
      calories != null ||
      protein != null ||
      carbohydrates != null ||
      fat != null;
  int get targetCount => [
    calories,
    protein,
    carbohydrates,
    fat,
  ].where((value) => value != null).length;

  factory NutritionGoalSnapshot.fromJson(Map<String, dynamic> json) {
    final start = profileDate(json['inicio']);
    final end = json['fim'] == null ? null : profileDate(json['fim']);
    if (end != null && end.isBefore(start)) throw invalidProfileData();
    return NutritionGoalSnapshot(
      start: start,
      end: end,
      calories: _target(json, 'caloriasKcal'),
      protein: _target(json, 'proteinasG'),
      carbohydrates: _target(json, 'carboidratosDisponiveisG'),
      fat: _target(json, 'gordurasG'),
    );
  }
}

class NutritionGoals {
  const NutritionGoals({
    required this.date,
    required this.version,
    this.applicable,
    this.current,
    this.scheduled,
  });
  final DateTime date;
  final int version;
  final NutritionGoalSnapshot? applicable, current, scheduled;
  factory NutritionGoals.fromJson(Map<String, dynamic> json) {
    final version = json['versao'];
    if (version is! int || version < 0) throw invalidProfileData();
    NutritionGoalSnapshot? read(String key) {
      final value = json[key];
      if (!json.containsKey(key)) throw invalidProfileData();
      if (value == null) return null;
      if (value is! Map<String, dynamic>) throw invalidProfileData();
      return NutritionGoalSnapshot.fromJson(value);
    }

    return NutritionGoals(
      date: profileDate(json['dataReferencia']),
      version: version,
      applicable: read('aplicavel'),
      current: read('vigente'),
      scheduled: read('agendada'),
    );
  }
}

class NutritionGoalInput {
  const NutritionGoalInput({
    required this.start,
    required this.version,
    this.calories,
    this.protein,
    this.carbohydrates,
    this.fat,
  });
  final DateTime start;
  final int version;
  final double? calories, protein, carbohydrates, fat;
  // A complete snapshot is intentional. Omitted properties are not removals.
  Map<String, dynamic> toJson() => {
    'dataInicio': profileDateString(start),
    'versao': version,
    'caloriasKcal': calories,
    'proteinasG': protein,
    'carboidratosDisponiveisG': carbohydrates,
    'gordurasG': fat,
  };
}

double? _target(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) throw invalidProfileData();
  final value = json[key];
  if (value == null) return null;
  if (value is! num || !value.isFinite || value <= 0) {
    throw invalidProfileData();
  }
  return value.toDouble();
}
