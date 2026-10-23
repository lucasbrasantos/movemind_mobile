import '../../../core/http/api_response.dart';
import '../models/record_models.dart';

T parseRecordResponse<T>(
  ApiResponse<dynamic> response,
  T Function(Map<String, dynamic>) parse,
) => response.decodeObject((value) => parse(recordObject(value)));

void checkRecordDeletion(ApiResponse<dynamic> response) {
  response.decodePayload((_) {});
}
