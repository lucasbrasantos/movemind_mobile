import '../../../core/errors/api_exception.dart';
import '../../../core/http/api_response.dart';
import '../models/record_models.dart';

T parseRecordResponse<T>(
  ApiResponse<dynamic> response,
  T Function(Map<String, dynamic>) parse,
) {
  if (!response.isRequestSuccessful) {
    throw ApiException(
      type: ApiErrorType.validation,
      statusCode: response.statusCode,
      headers: response.headers,
      message: response.errorMessage.isEmpty
          ? 'Não foi possível concluir a operação.'
          : response.errorMessage,
    );
  }
  try {
    return parse(recordObject(response.payload));
  } on ApiException {
    rethrow;
  } catch (_) {
    throw invalidRecordData();
  }
}

void checkRecordDeletion(ApiResponse<dynamic> response) {
  if (!response.isRequestSuccessful) {
    throw ApiException(
      type: ApiErrorType.validation,
      statusCode: response.statusCode,
      headers: response.headers,
      message: response.errorMessage.isEmpty
          ? 'Não foi possível excluir o registro.'
          : response.errorMessage,
    );
  }
}
