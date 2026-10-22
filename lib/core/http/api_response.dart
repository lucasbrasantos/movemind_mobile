import '../errors/api_exception.dart';

class ApiResponse<T> {
  const ApiResponse({
    required this.isRequestSuccessful,
    required this.message,
    required this.errorMessage,
    required this.showSuccessMessage,
    this.payload,
    this.statusCode = 200,
    this.headers = const {},
    this.code,
  });
  final bool isRequestSuccessful;
  final String message;
  final String errorMessage;
  final bool showSuccessMessage;
  final T? payload;
  final int statusCode;
  final Map<String, String> headers;
  final String? code;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, {
    T Function(Object? value)? payloadParser,
    int statusCode = 200,
    Map<String, String> headers = const {},
  }) {
    final successful = json['isRequestSuccessful'];
    if (successful is! bool) {
      throw const ApiException(
        type: ApiErrorType.invalidResponse,
        message: 'A API retornou uma resposta invalida.',
      );
    }
    return ApiResponse<T>(
      isRequestSuccessful: successful,
      statusCode: statusCode,
      headers: Map.unmodifiable(headers),
      code: json['code'] is String ? json['code'] as String : null,
      message: json['message'] is String ? json['message'] as String : '',
      errorMessage: json['errorMessage'] is String
          ? json['errorMessage'] as String
          : '',
      showSuccessMessage: json['showSuccessMessage'] == true,
      payload: payloadParser == null
          ? json['payload'] as T?
          : payloadParser(json['payload']),
    );
  }

  static ApiResponse<void> empty() => const ApiResponse<void>(
    isRequestSuccessful: true,
    message: '',
    errorMessage: '',
    showSuccessMessage: false,
  );
}
