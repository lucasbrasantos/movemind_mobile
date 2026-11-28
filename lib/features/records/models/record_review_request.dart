import 'record_models.dart';

class RecordReviewRequest {
  const RecordReviewRequest(this.habit, this.date, {this.byWakeDate = false});
  final RecordHabit habit;
  final DateTime date;
  final bool byWakeDate;
}
