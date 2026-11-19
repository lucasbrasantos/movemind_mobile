import 'record_models.dart';

class RecordReviewRequest {
  const RecordReviewRequest(this.habit, this.date);
  final RecordHabit habit;
  final DateTime date;
}
