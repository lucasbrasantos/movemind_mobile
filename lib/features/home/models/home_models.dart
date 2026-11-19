import '../../../core/errors/api_exception.dart';
import '../../auth/models/user_model.dart';

enum HomeHabit {
  water('agua'),
  sleep('sono'),
  meal('alimentacao');

  const HomeHabit(this.apiType);
  final String apiType;
}

class HomePriorities {
  HomePriorities(Iterable<HomeHabit> habits)
    : habits = List.unmodifiable(habits);

  final List<HomeHabit> habits;
  bool get usesSuggestions => habits.isEmpty;
  // Prioridades continuam sendo preferências persistidas. A Home apresenta
  // ambos os domínios, mesmo quando somente um deles foi priorizado.
  List<HomeHabit> get visibleHabits => HomeHabit.values;

  factory HomePriorities.fromJson(Map<String, dynamic> json) {
    final types = json['tipos'];
    if (types is! List) throw _invalidData();
    final habits = <HomeHabit>[];
    for (final type in types) {
      final habit = switch (type) {
        'agua' => HomeHabit.water,
        'sono' => HomeHabit.sleep,
        'alimentacao' => HomeHabit.meal,
        _ => throw _invalidData(),
      };
      if (!habits.contains(habit)) habits.add(habit);
    }
    return HomePriorities(habits);
  }
}

enum GoalPeriodicity { daily, weekly, mixed }

class HomeGoalPeriod {
  const HomeGoalPeriod({
    required this.start,
    required this.end,
    required this.periodicity,
    required this.target,
    required this.achieved,
    required this.percentage,
    required this.configuredGoal,
    required this.defaultGoalApplied,
  });

  final DateTime start;
  final DateTime end;
  final GoalPeriodicity periodicity;
  final double target;
  final double achieved;
  final double percentage;
  final bool configuredGoal;
  final bool defaultGoalApplied;

  factory HomeGoalPeriod.fromJson(Map<String, dynamic> json) {
    final start = _date(json, 'inicio');
    final end = _date(json, 'fim');
    if (end.isBefore(start)) throw _invalidData();
    return HomeGoalPeriod(
      start: start,
      end: end,
      periodicity: switch (json['periodicidade']) {
        'diaria' => GoalPeriodicity.daily,
        'semanal' => GoalPeriodicity.weekly,
        'mista' => GoalPeriodicity.mixed,
        _ => throw _invalidData(),
      },
      target: _number(json, 'alvo'),
      achieved: _number(json, 'realizado'),
      percentage: _number(json, 'percentual'),
      configuredGoal: _boolean(json, 'metaConfigurada'),
      defaultGoalApplied: _boolean(json, 'metaPadraoAplicada'),
    );
  }
}

class HomeWaterSummary {
  const HomeWaterSummary({
    required this.date,
    required this.consumedMl,
    required this.recordCount,
    required this.goalPeriod,
  });

  final DateTime date;
  final int consumedMl;
  final int recordCount;
  final HomeGoalPeriod goalPeriod;

  HomeGoalPeriod? get applicableGoalPeriod =>
      !date.isBefore(goalPeriod.start) && !date.isAfter(goalPeriod.end)
      ? goalPeriod
      : null;

  factory HomeWaterSummary.fromJson(Map<String, dynamic> json) =>
      HomeWaterSummary(
        date: _date(json, 'data'),
        consumedMl: _integer(json, 'totalConsumidoMl'),
        recordCount: _integer(json, 'quantidadeRegistros'),
        goalPeriod: HomeGoalPeriod.fromJson(_object(json['periodoMeta'])),
      );
}

class HomeSleepSummary {
  HomeSleepSummary({
    required this.start,
    required this.end,
    required this.totalMinutes,
    required this.recordCount,
    required this.dailyGoalMinutes,
    required Iterable<HomeGoalPeriod> goalPeriods,
  }) : goalPeriods = List.unmodifiable(goalPeriods);

  final DateTime start;
  final DateTime end;
  final int totalMinutes;
  final int recordCount;
  final double? dailyGoalMinutes;
  final List<HomeGoalPeriod> goalPeriods;

  factory HomeSleepSummary.fromJson(Map<String, dynamic> json) {
    final periods = json['periodosMeta'];
    if (periods is! List) throw _invalidData();
    final dailyGoal = json['metaDiariaMinutos'];
    return HomeSleepSummary(
      start: _date(json, 'inicio'),
      end: _date(json, 'fim'),
      totalMinutes: _integer(json, 'totalMinutos'),
      recordCount: _integer(json, 'quantidadeRegistros'),
      dailyGoalMinutes: dailyGoal == null
          ? null
          : _number(json, 'metaDiariaMinutos'),
      goalPeriods: periods.map(
        (period) => HomeGoalPeriod.fromJson(_object(period)),
      ),
    );
  }

  HomeGoalPeriod? applicableGoalPeriod(DateTime date) {
    for (final period in goalPeriods) {
      if (!date.isBefore(period.start) && !date.isAfter(period.end)) {
        return period;
      }
    }
    return null;
  }
}

class HomeData {
  const HomeData({
    required this.user,
    required this.priorities,
    required this.date,
    required this.water,
    required this.sleep,
  });

  final UserModel user;
  final HomePriorities priorities;
  final DateTime date;
  final HomeWaterSummary? water;
  final HomeSleepSummary? sleep;

  bool get hasRecords =>
      (water?.recordCount ?? 0) > 0 || (sleep?.recordCount ?? 0) > 0;
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw _invalidData();
}

DateTime _date(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw _invalidData();
  }
  final date = DateTime.tryParse(value);
  if (date == null || date.toIso8601String().substring(0, 10) != value) {
    throw _invalidData();
  }
  return DateTime.utc(date.year, date.month, date.day);
}

double _number(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! num || !value.isFinite || value < 0) throw _invalidData();
  return value.toDouble();
}

int _integer(Map<String, dynamic> json, String key) {
  final value = _number(json, key);
  if (value != value.truncateToDouble()) throw _invalidData();
  return value.toInt();
}

bool _boolean(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! bool) throw _invalidData();
  return value;
}

ApiException _invalidData() => const ApiException(
  type: ApiErrorType.invalidResponse,
  message: 'Não foi possível interpretar os resumos da Home.',
);
