import '../errors/api_exception.dart';

class ApiResponse<T> {
  const ApiResponse({
    required this.isRequestSuccessful,
    required this.message,
    required this.errorMessage,
    required this.showSuccessMessage,
    this.payload,
  });
  final bool isRequestSuccessful;
  final String message;
  final String errorMessage;
  final bool showSuccessMessage;
  final T? payload;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, {
    T Function(Object? value)? payloadParser,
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
