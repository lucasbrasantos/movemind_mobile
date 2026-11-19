import '../../../core/errors/api_exception.dart';

enum RecordHabit { water, sleep, meal }

abstract class HabitRecord {
  int get id;
  int get origin;
  String? get notes;
  DateTime get dateTime;
  RecordHabit get habit;
}

class RecordRange {
  RecordRange(DateTime start, DateTime end)
    : start = recordDay(start),
      end = recordDay(end) {
    if (this.end.isBefore(this.start)) {
      throw ArgumentError('Intervalo invertido');
    }
  }
  final DateTime start, end;
  factory RecordRange.days(DateTime today, int days) => RecordRange(
    DateTime.utc(today.year, today.month, today.day - days + 1),
    today,
  );
  Map<String, String> get query => {
    'inicio': recordDate(start),
    'fim': recordDate(end),
  };
}

class RecordPage<T extends HabitRecord> {
  const RecordPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalItems,
    required this.totalPages,
  });
  final List<T> items;
  final int page, pageSize, totalItems, totalPages;
  factory RecordPage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) parse,
  ) {
    final values = json['itens'];
    if (values is! List) throw invalidRecordData();
    final page = recordInt(json, 'pagina', min: 1);
    final size = recordInt(json, 'tamanhoPagina', min: 1);
    final total = recordInt(json, 'totalItens');
    final pages = recordInt(json, 'totalPaginas');
    final items = values
        .map((item) => parse(recordObject(item)))
        .toList(growable: false);
    if (items.length > size ||
        total < items.length ||
        pages != (total / size).ceil()) {
      throw invalidRecordData();
    }
    return RecordPage(
      items: items,
      page: page,
      pageSize: size,
      totalItems: total,
      totalPages: pages,
    );
  }
}

// HorarioBrasilia serializes civil timestamps without an offset. Keep their
// components intact, independent of the phone's timezone. Current Brasília
// time is UTC-03 (no daylight saving since 2019).
DateTime brasiliaNow() {
  final utc = DateTime.now().toUtc().subtract(const Duration(hours: 3));
  return DateTime.utc(
    utc.year,
    utc.month,
    utc.day,
    utc.hour,
    utc.minute,
    utc.second,
    utc.millisecond,
  );
}

DateTime recordDay(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);
String recordDate(DateTime date) => date.toIso8601String().substring(0, 10);
// UTC objects carry civil components to avoid device-DST arithmetic. They do
// not represent UTC instants: the serializer sends the API's offset-free form.
String recordTimestamp(DateTime date) => DateTime.utc(
  date.year,
  date.month,
  date.day,
  date.hour,
  date.minute,
  date.second,
  date.millisecond,
  date.microsecond,
).toIso8601String().replaceFirst(RegExp(r'Z$'), '');
DateTime recordTime(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String) throw invalidRecordData();
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,7}))?$',
  ).firstMatch(value);
  if (match == null) throw invalidRecordData();
  final values = [for (var i = 1; i <= 6; i++) int.parse(match.group(i)!)];
  final fraction = (match.group(7) ?? '').padRight(6, '0').substring(0, 6);
  final micros = int.parse(fraction);
  final parsed = DateTime.utc(
    values[0],
    values[1],
    values[2],
    values[3],
    values[4],
    values[5],
    micros ~/ 1000,
    micros % 1000,
  );
  if (values[0] < 1 ||
      parsed.year != values[0] ||
      parsed.month != values[1] ||
      parsed.day != values[2] ||
      parsed.hour != values[3] ||
      parsed.minute != values[4] ||
      parsed.second != values[5]) {
    throw invalidRecordData();
  }
  return parsed;
}

Map<String, dynamic> recordObject(Object? value) {
  if (value is! Map<String, dynamic>) throw invalidRecordData();
  return value;
}

int recordInt(Map<String, dynamic> json, String key, {int min = 0}) {
  final value = json[key];
  if (value is! int || value < min) throw invalidRecordData();
  return value;
}

int recordOrigin(Map<String, dynamic> json) {
  final origin = recordInt(json, 'origemRegistro', min: 1);
  if (origin > 4) throw invalidRecordData();
  return origin;
}

String? recordNotes(Map<String, dynamic> json) {
  final value = json['observacoes'];
  if (value != null && value is! String) throw invalidRecordData();
  return value as String?;
}

ApiException invalidRecordData() => const ApiException(
  type: ApiErrorType.invalidResponse,
  message: 'Não foi possível confirmar os dados do registro.',
);
