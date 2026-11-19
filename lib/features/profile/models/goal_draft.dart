import 'package:flutter/material.dart';
import 'profile_models.dart';

class GoalDraft {
  GoalDraft(this.type, this.title, this.icon, double initial, this.unit)
    : value = TextEditingController(
        text: initial.toStringAsFixed(1).replaceAll('.', ','),
      ),
      start = profileToday();

  final String type;
  final String title;
  final IconData icon;
  final TextEditingController value;
  String unit;
  String? notes;
  bool dirty = false;
  bool existing = false;
  bool advanced = false;
  int periodicity = 1;
  DateTime start;
  DateTime? end;

  void read(Object? data, {bool movePastStartToToday = false}) {
    if (data is! Map<String, dynamic>) return;
    existing = true;
    value.text = '${data['valorAlvo'] ?? value.text}';
    unit = (data['unidade'] as String?) ?? unit;
    periodicity = (data['periodicidade'] as num?)?.toInt() ?? 1;
    start = DateTime.tryParse('${data['inicio'] ?? ''}') ?? start;
    end = DateTime.tryParse('${data['fim'] ?? ''}');
    notes = data['observacoes'] as String?;
    if (movePastStartToToday && start.isBefore(profileToday())) {
      start = profileToday();
    }
  }

  void readGoal(ProfileGoal goal) {
    existing = true;
    value.text = _display(goal.target).replaceAll('.', ',');
    unit = goal.unit;
    periodicity = goal.periodicity;
    start = goal.start;
    end = goal.end;
    notes = goal.notes;
  }

  GoalInput? input() {
    final body = request();
    if (body == null) return null;
    return GoalInput(
      target: body['valorAlvo'] as double,
      unit: unit,
      periodicity: periodicity,
      start: start,
      end: end,
      notes: notes,
    );
  }

  String get shortUnit => switch (unit) {
    'litros' => 'L',
    'mililitros' => 'mL',
    'horas' => 'h',
    _ => 'min',
  };

  double get _unitMultiplier => switch (unit) {
    'mililitros' => 1000,
    'minutos' => 60,
    _ => 1,
  };

  double get _max =>
      (type == 'agua' ? 20.0 : 24.0) *
      (periodicity == 2 ? 7 : 1) *
      _unitMultiplier;

  double get _step =>
      (type == 'agua' ? 0.25 : 0.5) *
      (periodicity == 2 ? 7 : 1) *
      _unitMultiplier;

  double? get _amount =>
      double.tryParse(value.text.trim().replaceAll(',', '.'));

  bool canAdjust(int direction) {
    final amount = _amount;
    if (amount == null || !amount.isFinite) return false;
    final next = amount + direction * _step;
    return next > 0 && next <= _max;
  }

  void adjust(int direction) {
    if (!canAdjust(direction)) return;
    value.text = _display(_amount! + direction * _step).replaceAll('.', ',');
    dirty = true;
  }

  void useDailyPreset(double amount) {
    if (periodicity != 1) return;
    value.text = _display(amount * _unitMultiplier).replaceAll('.', ',');
    dirty = true;
  }

  void changeUnit(String next) {
    final amount = double.tryParse(value.text.replaceAll(',', '.'));
    if (amount != null) {
      if (unit == 'litros' && next == 'mililitros' ||
          unit == 'horas' && next == 'minutos') {
        value.text = (amount * (unit == 'litros' ? 1000 : 60)).toStringAsFixed(
          0,
        );
      } else if (unit == 'mililitros' && next == 'litros' ||
          unit == 'minutos' && next == 'horas') {
        value.text = _display(amount / (unit == 'mililitros' ? 1000 : 60));
      }
    }
    unit = next;
  }

  void changePeriod(int next) {
    final amount = double.tryParse(value.text.replaceAll(',', '.'));
    if (amount != null && next != periodicity) {
      value.text = _display(next == 2 ? amount * 7 : amount / 7);
    }
    periodicity = next;
  }

  static String _display(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  Map<String, dynamic>? request() {
    final amount = _amount;
    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        amount > _max ||
        ((amount * 100) - (amount * 100).round()).abs() > 0.000001 ||
        (end != null && end!.isBefore(start))) {
      return null;
    }
    return {
      'valorAlvo': amount,
      'unidade': unit,
      'periodicidade': periodicity,
      'dataInicio': _iso(start),
      'dataFim': end == null ? null : _iso(end!),
      'observacoes': notes,
    };
  }

  static String _iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void dispose() => value.dispose();
}
