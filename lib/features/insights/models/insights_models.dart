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
    if (json['codigoNutriente'] != nutrient.code ||
        days.length != period.days) {
      throw invalidRecordData();
    }
    for (var i = 0; i < days.length; i++) {
      if (days[i].date != window.start.add(Duration(days: i))) {
        throw invalidRecordData();
      }
    }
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

class InsightsFoodDayRequest {
  const InsightsFoodDayRequest(this.day, this.nutrient);
  final InsightsFoodDay day;
  final InsightsNutrient nutrient;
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
