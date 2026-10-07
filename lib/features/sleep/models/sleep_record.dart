import '../../records/models/record_models.dart';

const sleepQualityLabels = [
  'Muito cansado',
  'Cansado',
  'Regular',
  'Bem',
  'Renovado',
];

class SleepRecord implements HabitRecord {
  const SleepRecord({
    required this.id,
    required this.start,
    required this.end,
    required this.durationMinutes,
    required this.origin,
    this.quality,
    this.notes,
    this.rawStart,
    this.rawEnd,
  });
  @override
  final int id;
  final DateTime start, end;
  final String? rawStart, rawEnd;
  final int durationMinutes;
  @override
  final int origin;
  final int? quality;
  @override
  final String? notes;
  @override
  DateTime get dateTime => start;
  @override
  RecordHabit get habit => RecordHabit.sleep;
  factory SleepRecord.fromJson(Map<String, dynamic> json) {
    final start = recordTime(json, 'inicioSono'),
        end = recordTime(json, 'fimSono');
    final quality = json['qualidadeSono'];
    if (!end.isAfter(start) ||
        quality != null && (quality is! int || quality < 1 || quality > 5)) {
      throw invalidRecordData();
    }
    return SleepRecord(
      id: recordInt(json, 'id', min: 1),
      start: start,
      end: end,
      durationMinutes: recordInt(json, 'duracaoMinutos', min: 1),
      origin: recordOrigin(json),
      quality: quality as int?,
      notes: recordNotes(json),
      rawStart: json['inicioSono'] as String,
      rawEnd: json['fimSono'] as String,
    );
  }
}

class SleepDraft {
  SleepDraft({this.start, this.end, this.origin = 1, this.quality, this.notes});
  factory SleepDraft.edit(SleepRecord record) => SleepDraft(
    start: record.start,
    end: record.end,
    origin: record.origin,
    quality: record.quality,
    notes: record.notes,
  ).._original = record;
  SleepRecord? _original;
  DateTime? start, end;
  int origin;
  int? quality;
  String? notes;
  Duration? get estimate =>
      start != null && end != null ? end!.difference(start!) : null;
  String? validate() {
    if (start == null || end == null) {
      return 'Informe quando dormiu e quando acordou.';
    }
    if (!end!.isAfter(start!)) {
      return 'A hora de acordar deve ser posterior à hora de dormir.';
    }
    if (start!.isAfter(brasiliaNow().add(const Duration(minutes: 5))) ||
        end!.isAfter(brasiliaNow().add(const Duration(minutes: 5)))) {
      return 'Os horários não podem estar no futuro.';
    }
    if (quality != null && (quality! < 1 || quality! > 5)) {
      return 'Escolha uma qualidade entre 1 e 5.';
    }
    if (notes != null && notes!.length > 512) {
      return 'Use até 512 caracteres nas observações.';
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'inicioSono': start == _original?.start
        ? _original?.rawStart ?? recordTimestamp(start!)
        : recordTimestamp(start!),
    'fimSono': end == _original?.end
        ? _original?.rawEnd ?? recordTimestamp(end!)
        : recordTimestamp(end!),
    'origemRegistro': origin,
    'qualidadeSono': quality,
    'observacoes': notes,
  };
}
