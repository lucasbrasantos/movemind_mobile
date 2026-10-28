import 'package:flutter/material.dart';
import 'nutrition_goal_models.dart';
import 'nutrition_suggestion.dart';
import 'profile_models.dart';

DateTime goalsToday() => profileToday();

String goalNumber(double value) => value
    .toStringAsFixed(2)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceAll('.', ',');

class FoodGoalDraft {
  final fields = List.generate(4, (_) => TextEditingController());
  final errors = <int, String>{};
  DateTime start = goalsToday();
  int? version;
  String source = 'new';
  bool dirty = false;

  void read(
    NutritionGoals data, {
    NutritionGoalSnapshot? snapshot,
    String? from,
  }) {
    version = data.version;
    final selected =
        snapshot ?? (from == 'new' ? null : data.current ?? data.scheduled);
    source =
        from ??
        (data.current != null
            ? 'current'
            : data.scheduled != null
            ? 'scheduled'
            : 'new');
    start = selected?.start ?? goalsToday();
    final values = [
      selected?.calories,
      selected?.protein,
      selected?.carbohydrates,
      selected?.fat,
    ];
    for (var i = 0; i < fields.length; i++) {
      fields[i].text = values[i] == null ? '' : goalNumber(values[i]!);
    }
    dirty = false;
    errors.clear();
  }

  void apply(NutritionSuggestion suggestion) {
    final values = [
      suggestion.calories,
      suggestion.protein,
      suggestion.carbohydrates,
      suggestion.fat,
    ];
    for (var i = 0; i < fields.length; i++) {
      fields[i].text = goalNumber(values[i]);
    }
    dirty = true;
    errors.clear();
  }

  NutritionGoalInput? input() {
    errors.clear();
    final values = <double?>[];
    for (var i = 0; i < fields.length; i++) {
      final text = fields[i].text.trim();
      final value = double.tryParse(text.replaceAll(',', '.'));
      if (text.isNotEmpty &&
          (value == null ||
              !value.isFinite ||
              value <= 0 ||
              !RegExp(r'^\d{1,16}(?:[.,]\d{1,2})?$').hasMatch(text))) {
        errors[i] = 'Use um valor positivo com até duas casas decimais.';
      }
      values.add(text.isEmpty ? null : value);
    }
    if (errors.isNotEmpty || version == null || start.isBefore(goalsToday())) {
      return null;
    }
    return NutritionGoalInput(
      start: start,
      version: version!,
      calories: values[0],
      protein: values[1],
      carbohydrates: values[2],
      fat: values[3],
    );
  }

  String get summary {
    final count = fields.where((f) => f.text.trim().isNotEmpty).length;
    return count == 0
        ? 'Calorias e nutrientes opcionais'
        : '$count ${count == 1 ? 'alvo diário' : 'alvos diários'}';
  }

  void dispose() {
    for (final field in fields) {
      field.dispose();
    }
  }
}
