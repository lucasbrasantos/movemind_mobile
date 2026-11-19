import '../../../core/errors/api_exception.dart';
import '../../auth/models/user_model.dart';
import 'nutrition_goal_models.dart';

/// Snapshot returned by the profile APIs, independent from onboarding drafts.
class ProfileData {
  ProfileData({
    required this.user,
    required this.health,
    required Iterable<String> priorities,
    required this.goals,
  }) : priorities = Set.unmodifiable(priorities);

  final UserModel user;
  final HealthProfile? health;
  final Set<String> priorities;
  final ProfileGoals goals;

  ProfileData withHealth(HealthProfile value) => ProfileData(
    user: user,
    health: value,
    priorities: priorities,
    goals: goals,
  );
  ProfileData withPriorities(Iterable<String> value) =>
      ProfileData(user: user, health: health, priorities: value, goals: goals);
}

class HealthProfile {
  HealthProfile({
    this.id,
    this.weightKg,
    this.heightCm,
    this.objective,
    this.preferencesText,
    Iterable<String> usagePreferences = const [],
    this.notes,
    this.updatedAt,
  }) : usagePreferences = Set.unmodifiable(usagePreferences);

  final int? id;
  final double? weightKg;
  final double? heightCm;
  final String? objective;
  final String? preferencesText;
  final Set<String> usagePreferences;
  final String? notes;
  final DateTime? updatedAt;

  static const _unchanged = Object();

  /// Explicit null clears a field; omitted fields retain their server value.
  HealthProfile copyWith({
    Object? weightKg = _unchanged,
    Object? heightCm = _unchanged,
    Object? objective = _unchanged,
    Object? preferencesText = _unchanged,
    Iterable<String>? usagePreferences,
    Object? notes = _unchanged,
  }) => HealthProfile(
    id: id,
    weightKg: identical(weightKg, _unchanged)
        ? this.weightKg
        : (weightKg as num?)?.toDouble(),
    heightCm: identical(heightCm, _unchanged)
        ? this.heightCm
        : (heightCm as num?)?.toDouble(),
    objective: identical(objective, _unchanged)
        ? this.objective
        : objective as String?,
    preferencesText: identical(preferencesText, _unchanged)
        ? this.preferencesText
        : preferencesText as String?,
    usagePreferences: usagePreferences ?? this.usagePreferences,
    notes: identical(notes, _unchanged) ? this.notes : notes as String?,
    updatedAt: updatedAt,
  );

  factory HealthProfile.fromJson(Map<String, dynamic> json) {
    _requireKeys(json, const [
      'id',
      'pesoKg',
      'alturaCm',
      'objetivoPrincipal',
      'preferencias',
      'preferenciasUso',
      'observacoes',
      'atualizadoEm',
    ]);
    return HealthProfile(
      id: _integer(json['id']),
      weightKg: _optionalNumber(json['pesoKg']),
      heightCm: _optionalNumber(json['alturaCm']),
      objective: _optionalString(json['objetivoPrincipal']),
      preferencesText: _optionalString(json['preferencias']),
      usagePreferences: _strings(json['preferenciasUso']),
      notes: _optionalString(json['observacoes']),
      updatedAt: _timestamp(json['atualizadoEm']),
    );
  }

  // The API replaces these fields: always send the complete draft, including
  // textual preferences and notes that the user did not edit.
  Map<String, dynamic> toJson() => {
    'pesoKg': weightKg,
    'alturaCm': heightCm,
    'objetivoPrincipal': objective,
    'preferencias': preferencesText,
    'preferenciasUso': usagePreferences.toList()..sort(),
    'observacoes': notes,
  };
}

class ProfileGoal {
  const ProfileGoal({
    required this.id,
    required this.habit,
    required this.target,
    required this.unit,
    required this.periodicity,
    required this.active,
    required this.start,
    this.end,
    this.notes,
  });

  final int id;
  final String habit;
  final double target;
  final String unit;

  /// API enum: 1 = daily, 2 = weekly. No target conversion here.
  final int periodicity;
  final bool active;

  /// Civil dates from Inicio/Fim, not converted legacy UTC timestamps.
  final DateTime start;
  final DateTime? end;
  final String? notes;

  factory ProfileGoal.fromJson(Map<String, dynamic> json) {
    _requireKeys(json, const [
      'id',
      'tipoHabito',
      'valorAlvo',
      'unidade',
      'periodicidade',
      'ativa',
      'inicio',
      'fim',
      'observacoes',
    ]);
    final habit = switch (json['tipoHabito']) {
      1 => 'agua',
      2 => 'sono',
      _ => throw invalidProfileData(),
    };
    final unit = _string(json['unidade']);
    final periodicity = _integer(json['periodicidade']);
    final active = json['ativa'];
    final start = profileDate(json['inicio']);
    final end = json['fim'] == null ? null : profileDate(json['fim']);
    if (active is! bool ||
        !const [1, 2].contains(periodicity) ||
        !(habit == 'agua'
                ? const ['litros', 'mililitros']
                : const ['horas', 'minutos'])
            .contains(unit) ||
        (end != null && end.isBefore(start))) {
      throw invalidProfileData();
    }
    return ProfileGoal(
      id: _integer(json['id']),
      habit: habit,
      target: _number(json['valorAlvo']),
      unit: unit,
      periodicity: periodicity,
      active: active,
      start: start,
      end: end,
      notes: _optionalString(json['observacoes']),
    );
  }

  GoalInput toInput() => GoalInput(
    target: target,
    unit: unit,
    periodicity: periodicity,
    start: start,
    end: end,
    notes: notes,
  );
}

class ProfileGoals {
  ProfileGoals({
    this.water,
    this.sleep,
    this.nutrition,
    Iterable<ProfileGoal> scheduled = const [],
  }) : scheduled = List.unmodifiable(scheduled);

  final ProfileGoal? water;
  final ProfileGoal? sleep;

  /// Absent on an older server; consumption can still be shown without goals.
  final NutritionGoals? nutrition;
  final List<ProfileGoal> scheduled;

  ProfileGoal? activeFor(String habit) => switch (habit) {
    'agua' => water,
    'sono' => sleep,
    _ => throw ArgumentError.value(habit, 'habit'),
  };
  List<ProfileGoal> scheduledFor(String habit) =>
      List.unmodifiable(scheduled.where((goal) => goal.habit == habit));

  factory ProfileGoals.fromJson(Map<String, dynamic> json) {
    final water = json['agua'] == null
        ? null
        : ProfileGoal.fromJson(_object(json['agua']));
    final sleep = json['sono'] == null
        ? null
        : ProfileGoal.fromJson(_object(json['sono']));
    final scheduled = json['agendadas'];
    if (json['existeAgua'] != (water != null) ||
        json['existeSono'] != (sleep != null) ||
        water != null && water.habit != 'agua' ||
        sleep != null && sleep.habit != 'sono' ||
        scheduled is! List) {
      throw invalidProfileData();
    }
    // Which goals are current or scheduled is decided by this API response.
    return ProfileGoals(
      water: water,
      sleep: sleep,
      nutrition: json['alimentacao'] == null
          ? null
          : NutritionGoals.fromJson(_object(json['alimentacao'])),
      scheduled: scheduled.map((value) => ProfileGoal.fromJson(_object(value))),
    );
  }
}

class GoalInput {
  const GoalInput({
    required this.target,
    required this.unit,
    required this.periodicity,
    required this.start,
    this.end,
    this.notes,
  });
  final double target;
  final String unit;
  final int periodicity;
  final DateTime start;
  final DateTime? end;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'valorAlvo': target,
    'unidade': unit,
    'periodicidade': periodicity,
    'dataInicio': profileDateString(start),
    'dataFim': end == null ? null : profileDateString(end!),
    'observacoes': notes,
  };
}

Set<String> profilePriorities(Map<String, dynamic> json) {
  final values = _strings(json['tipos']);
  if (values.any(
    (value) => !const ['agua', 'sono', 'alimentacao'].contains(value),
  )) {
    throw invalidProfileData();
  }
  return Set.unmodifiable(values);
}

DateTime profileDate(Object? value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw invalidProfileData();
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null || profileDateString(parsed) != value) {
    throw invalidProfileData();
  }
  return parsed;
}

String profileDateString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

DateTime profileToday() {
  final now = DateTime.now().toUtc().subtract(const Duration(hours: 3));
  return DateTime(now.year, now.month, now.day);
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw invalidProfileData();
}

void _requireKeys(Map<String, dynamic> json, List<String> keys) {
  if (keys.any((key) => !json.containsKey(key))) throw invalidProfileData();
}

String _string(Object? value) {
  if (value is String) return value;
  throw invalidProfileData();
}

String? _optionalString(Object? value) => value == null ? null : _string(value);
double _number(Object? value) {
  if (value is num && value.isFinite && value > 0) return value.toDouble();
  throw invalidProfileData();
}

double? _optionalNumber(Object? value) => value == null ? null : _number(value);
int _integer(Object? value) {
  if (value is int && value > 0) return value;
  throw invalidProfileData();
}

List<String> _strings(Object? value) {
  if (value is List && value.every((item) => item is String)) {
    return value.cast<String>();
  }
  throw invalidProfileData();
}

DateTime _timestamp(Object? value) {
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) throw invalidProfileData();
  return parsed;
}

ApiException invalidProfileData() => const ApiException(
  type: ApiErrorType.invalidResponse,
  message: 'Não foi possível interpretar os dados do Perfil.',
);
