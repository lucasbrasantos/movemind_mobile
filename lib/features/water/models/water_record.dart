import '../../records/models/record_models.dart';

class WaterRecord implements HabitRecord {
  const WaterRecord({
    required this.id,
    required this.dateTime,
    required this.volumeMl,
    required this.origin,
    this.notes,
    this.rawTimestamp,
  });
  @override
  final int id;
  @override
  final DateTime dateTime;
  final int volumeMl;
  final String? rawTimestamp;
  @override
  final int origin;
  @override
  final String? notes;
  @override
  RecordHabit get habit => RecordHabit.water;
  factory WaterRecord.fromJson(Map<String, dynamic> json) => WaterRecord(
    id: recordInt(json, 'id', min: 1),
    dateTime: recordTime(json, 'dataHoraRegistro'),
    volumeMl: recordInt(json, 'volumeMl', min: 1),
    origin: recordOrigin(json),
    notes: recordNotes(json),
    rawTimestamp: json['dataHoraRegistro'] as String,
  );
}

class WaterDraft {
  WaterDraft({this.volumeMl, this.dateTime, this.origin = 1, this.notes});
  factory WaterDraft.edit(WaterRecord record) => WaterDraft(
    volumeMl: record.volumeMl,
    dateTime: record.dateTime,
    origin: record.origin,
    notes: record.notes,
  ).._original = record;
  WaterRecord? _original;
  int? volumeMl;
  DateTime? dateTime;
  int origin;
  String? notes;
  String? validate() {
    // int32 is the actual DTO representation, not a daily/business cap.
    if (volumeMl == null || volumeMl! <= 0 || volumeMl! > 2147483647) {
      return 'Informe um volume positivo em mL.';
    }
    if (notes != null && notes!.length > 512) {
      return 'Use até 512 caracteres nas observações.';
    }
    if (dateTime != null &&
        dateTime!.isAfter(brasiliaNow().add(const Duration(minutes: 5)))) {
      return 'Escolha uma data e hora que não estejam no futuro.';
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'volumeMl': volumeMl,
    'origemRegistro': origin,
    'observacoes': notes,
    if (dateTime != null)
      'dataHoraRegistro': dateTime == _original?.dateTime
          ? _original?.rawTimestamp ?? recordTimestamp(dateTime!)
          : recordTimestamp(dateTime!),
  };
}
