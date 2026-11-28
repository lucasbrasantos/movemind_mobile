import '../../home/models/home_models.dart';
import '../../records/models/record_models.dart';

typedef InsightsJson = Map<String, dynamic>;

enum InsightsPeriod {
  today('hoje', 'Hoje', 1),
  week('7d', '7 dias', 7),
  month('30d', '30 dias', 30);

  const InsightsPeriod(this.code, this.label, this.days);
  final String code, label;
  final int days;
}

enum InsightsNutrient {
  energy('ENERGIA_KCAL', 'Energia', 'kcal'),
  protein('PROTEINAS_G', 'Proteínas', 'g'),
  carbs('CARBOIDRATO_DISPONIVEL_G', 'Carboidratos', 'g'),
  fat('GORDURAS_G', 'Gorduras', 'g'),
  fiber('FIBRAS_G', 'Fibras', 'g'),
  sodium('SODIO_MG', 'Sódio', 'mg'),
  sugar('ACUCARES_G', 'Açúcares totais', 'g');

  const InsightsNutrient(this.code, this.label, this.unit);
  final String code, label, unit;
}

class InsightsWindow {
  InsightsWindow.fromJson(InsightsJson json, this.period)
    : reference = _date(json, 'dataReferencia'),
      start = _date(json, 'inicio'),
      end = _date(json, 'fim') {
    final expectedEnd = period == InsightsPeriod.today
        ? reference
        : reference.subtract(const Duration(days: 1));
    if (json['periodo'] != period.code ||
        end != expectedEnd ||
        end.difference(start).inDays + 1 != period.days) {
      throw invalidRecordData();
    }
  }

  final InsightsPeriod period;
  final DateTime reference, start, end;

  void validateDays(Iterable<DateTime> dates) {
    final expected = [
      for (var i = 0; i < period.days; i++) start.add(Duration(days: i)),
    ];
    final actual = dates.toList();
    if (actual.length != expected.length) throw invalidRecordData();
    for (var i = 0; i < actual.length; i++) {
      if (actual[i] != expected[i]) throw invalidRecordData();
    }
  }
}

class InsightsMetric {
  InsightsMetric.fromJson(InsightsJson json, this.unit, int days)
    : average = _number(json, 'mediaDiaria'),
      recordedDays = recordInt(json, 'diasComRegistros'),
      knownDays = recordInt(json, 'diasComValor'),
      partial = _flag(json, 'parcial'),
      estimated = _flag(json, 'possuiEstimativas') {
    if (json['unidade'] != unit ||
        recordedDays > days ||
        knownDays > recordedDays ||
        (average == null) != (knownDays == 0)) {
      throw invalidRecordData();
    }
  }

  final String unit;
  final double? average;
  final int recordedDays, knownDays;
  final bool partial, estimated;
}

class InsightsSummary {
  InsightsSummary.fromJson(InsightsJson json, InsightsPeriod period)
    : window = InsightsWindow.fromJson(recordObject(json['periodo']), period),
      water = InsightsMetric.fromJson(
        recordObject(json['agua']),
        'mL',
        period.days,
      ),
      sleep = InsightsMetric.fromJson(
        recordObject(json['sono']),
        'min',
        period.days,
      ),
      food = InsightsMetric.fromJson(
        recordObject(json['alimentacao']),
        'kcal',
        period.days,
      );

  final InsightsWindow window;
  final InsightsMetric water, sleep, food;
}

class InsightsRecommendations {
  InsightsRecommendations.fromJson(InsightsJson json)
    : window = InsightsWindow.fromJson(
        recordObject(json['periodo']),
        InsightsPeriod.week,
      ),
      water = InsightsSuggestion.fromJson(recordObject(json['agua']), 'mL'),
      sleep = InsightsSuggestion.fromJson(recordObject(json['sono']), 'min'),
      food = InsightsSuggestion.fromJson(
        recordObject(json['alimentacao']),
        'kcal',
      );

  final InsightsWindow window;
  final InsightsSuggestion water, sleep, food;
}

class InsightsSuggestion {
  InsightsSuggestion.fromJson(InsightsJson json, String unit)
    : metric = InsightsMetric.fromJson(
        recordObject(json['metrica']),
        unit,
        InsightsPeriod.week.days,
      ),
      title = _text(json, 'titulo'),
      text = _text(json, 'texto'),
      highlight = json['destaque'] == null ? null : _text(json, 'destaque');

  final InsightsMetric metric;
  final String title, text;
  final String? highlight;
}

class InsightsFoodDay {
  InsightsFoodDay.fromJson(InsightsJson json)
    : date = _date(json, 'data'),
      value = _number(json, 'valor'),
      goal = _number(json, 'metaDiaria'),
      meals = recordInt(json, 'quantidadeRefeicoes'),
      partial = _flag(json, 'parcial'),
      estimated = _flag(json, 'possuiEstimativas') {
    if (meals == 0 && value != null || goal == 0) throw invalidRecordData();
  }

  final DateTime date;
  final double? value, goal;
  final int meals;
  final bool partial, estimated;
}

class InsightsFoodSource {
  InsightsFoodSource.fromJson(InsightsJson json)
    : name = _text(json, 'nome'),
      value = _number(json, 'valor') ?? (throw invalidRecordData());

  final String name;
  final double value;
}

class InsightsFood {
  InsightsFood.fromJson(InsightsJson json, InsightsPeriod period, this.nutrient)
    : window = InsightsWindow.fromJson(recordObject(json['periodo']), period),
      metric = InsightsMetric.fromJson(
        recordObject(json['resumo']),
        nutrient.unit,
        period.days,
      ),
      days = _objects(
        json,
        'dias',
      ).map(InsightsFoodDay.fromJson).toList(growable: false),
      sources = _objects(
        json,
        'principaisFontes',
      ).map(InsightsFoodSource.fromJson).toList(growable: false) {
    if (json['codigoNutriente'] != nutrient.code) throw invalidRecordData();
    window.validateDays(days.map((day) => day.date));
  }

  final InsightsWindow window;
  final InsightsNutrient nutrient;
  final InsightsMetric metric;
  final List<InsightsFoodDay> days;
  final List<InsightsFoodSource> sources;

  double? get constantGoal {
    final goal = days.first.goal;
    return days.every((day) => day.goal == goal) ? goal : null;
  }
}

class InsightsFoodRequest {
  const InsightsFoodRequest(this.period, this.nutrient);

  final InsightsPeriod period;
  final InsightsNutrient nutrient;
}

class InsightsFoodDayRequest {
  const InsightsFoodDayRequest(this.day, this.nutrient);
  final InsightsFoodDay day;
  final InsightsNutrient nutrient;
}

class InsightsDailyGoal {
  InsightsDailyGoal.fromJson(InsightsJson json)
    : target = _number(json, 'alvo') ?? (throw invalidRecordData()),
      isDefault = _flag(json, 'padraoAplicado') {
    if (target == 0) throw invalidRecordData();
  }

  final double target;
  final bool isDefault;

  static InsightsDailyGoal? read(InsightsJson json) {
    final value = json['metaDiaria'];
    return value == null
        ? null
        : InsightsDailyGoal.fromJson(recordObject(value));
  }
}

class InsightsWaterDay {
  InsightsWaterDay.fromJson(InsightsJson json)
    : date = _date(json, 'data'),
      volume = _number(json, 'volumeMl'),
      count = recordInt(json, 'quantidadeRegistros'),
      goal = InsightsDailyGoal.read(json) {
    if ((volume == null) != (count == 0)) throw invalidRecordData();
  }

  final DateTime date;
  final double? volume;
  final int count;
  final InsightsDailyGoal? goal;
}

class InsightsWater {
  InsightsWater.fromJson(InsightsJson json, InsightsPeriod period)
    : window = InsightsWindow.fromJson(recordObject(json['periodo']), period),
      metric = InsightsMetric.fromJson(
        recordObject(json['resumo']),
        'mL',
        period.days,
      ),
      days = _objects(
        json,
        'dias',
      ).map(InsightsWaterDay.fromJson).toList(growable: false),
      daysAtGoal = recordInt(json, 'diasComMetaDiariaAlcancada'),
      weeklyGoals = _objects(
        json,
        'periodosComMetaSemanal',
      ).map(HomeGoalPeriod.fromJson).toList(growable: false) {
    window.validateDays(days.map((day) => day.date));
    if (daysAtGoal > metric.recordedDays) throw invalidRecordData();
  }

  final InsightsWindow window;
  final InsightsMetric metric;
  final List<InsightsWaterDay> days;
  final int daysAtGoal;
  final List<HomeGoalPeriod> weeklyGoals;

  InsightsDailyGoal? get constantGoal {
    final goal = days.first.goal;
    if (goal == null) return null;
    return days.every(
          (day) =>
              day.goal?.target == goal.target &&
              day.goal?.isDefault == goal.isDefault,
        )
        ? goal
        : null;
  }

  HomeGoalPeriod? weeklyGoalOn(DateTime date) {
    for (final goal in weeklyGoals) {
      if (!date.isBefore(goal.start) && !date.isAfter(goal.end)) return goal;
    }
    return null;
  }
}

class InsightsWaterDayRequest {
  const InsightsWaterDayRequest(this.day, this.weeklyGoal);
  final InsightsWaterDay day;
  final HomeGoalPeriod? weeklyGoal;
}

class InsightsSleepSession {
  InsightsSleepSession.fromJson(InsightsJson json)
    : id = recordInt(json, 'id', min: 1),
      start = recordTime(json, 'inicioSono'),
      end = recordTime(json, 'fimSono'),
      minutes = recordInt(json, 'duracaoMinutos', min: 1),
      quality = json['qualidadeSono'] == null
          ? null
          : recordInt(json, 'qualidadeSono', min: 1) {
    if (!end.isAfter(start) || (quality ?? 0) > 5) throw invalidRecordData();
  }

  final int id, minutes;
  final int? quality;
  final DateTime start, end;
}

class InsightsSleepDay {
  InsightsSleepDay.fromJson(InsightsJson json)
    : date = _date(json, 'data'),
      minutes = _number(json, 'duracaoMinutos'),
      sessions = _objects(
        json,
        'sessoes',
      ).map(InsightsSleepSession.fromJson).toList(growable: false) {
    if ((minutes == null) != sessions.isEmpty ||
        sessions.any((session) => recordDay(session.start) != date)) {
      throw invalidRecordData();
    }
  }

  final DateTime date;
  final double? minutes;
  final List<InsightsSleepSession> sessions;
}

class InsightsSleep {
  InsightsSleep.fromJson(InsightsJson json, InsightsPeriod period)
    : window = InsightsWindow.fromJson(recordObject(json['periodo']), period),
      metric = InsightsMetric.fromJson(
        recordObject(json['resumo']),
        'min',
        period.days,
      ),
      days = _objects(
        json,
        'dias',
      ).map(InsightsSleepDay.fromJson).toList(growable: false),
      qualityCounts = _qualityCounts(json['contagemPorQualidade']),
      unassessed = recordInt(json, 'sessoesSemAvaliacao') {
    window.validateDays(days.map((day) => day.date));
  }

  final InsightsWindow window;
  final InsightsMetric metric;
  final List<InsightsSleepDay> days;
  final List<int> qualityCounts;
  final int unassessed;

  static List<int> _qualityCounts(Object? value) {
    if (value is! List ||
        value.length != 5 ||
        value.any((n) => n is! int || n < 0)) {
      throw invalidRecordData();
    }
    return List<int>.unmodifiable(value);
  }
}

DateTime _date(InsightsJson json, String key) =>
    recordTime({key: '${_text(json, key)}T00:00:00'}, key);

String _text(InsightsJson json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) throw invalidRecordData();
  return value;
}

double? _number(InsightsJson json, String key) {
  if (!json.containsKey(key)) throw invalidRecordData();
  final value = json[key];
  if (value == null) return null;
  if (value is! num || !value.isFinite || value < 0) throw invalidRecordData();
  return value.toDouble();
}

bool _flag(InsightsJson json, String key) {
  final value = json[key];
  if (value is! bool) throw invalidRecordData();
  return value;
}

Iterable<InsightsJson> _objects(InsightsJson json, String key) {
  final value = json[key];
  if (value is! List) throw invalidRecordData();
  return value.map(recordObject);
}
