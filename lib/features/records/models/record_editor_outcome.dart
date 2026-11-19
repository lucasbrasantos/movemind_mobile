import 'record_models.dart';

class RecordEditorOutcome {
  const RecordEditorOutcome({
    this.record,
    this.created = false,
    this.refreshPending = false,
  });
  final HabitRecord? record;
  final bool created, refreshPending;
}
