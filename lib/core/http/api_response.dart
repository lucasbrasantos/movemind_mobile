import '../errors/api_exception.dart';
import 'api_request_context.dart';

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
    this.request,
    this.origin = ApiErrorOrigin.api,
    this.onInvalidPayload,
  });
  final bool isRequestSuccessful;
  final String message;
  final String errorMessage;
  final bool showSuccessMessage;
  final T? payload;
  final int statusCode;
  final Map<String, String> headers;
  final String? code;
  final ApiRequestContext? request;
  final ApiErrorOrigin origin;
  final void Function(ApiException)? onInvalidPayload;

  /// Decode at the service boundary without losing the originating request.
  R decodePayload<R>(R Function(Object? value) parse) {
    if (!isRequestSuccessful) {
      throw ApiException(
        type: ApiErrorType.validation,
        origin: ApiErrorOrigin.api,
        message: errorMessage,
        statusCode: statusCode,
        headers: headers,
        code: code,
        payload: payload,
        request: request,
      );
    }
    try {
      return parse(payload);
    } catch (_) {
      final error = ApiException(
        type: ApiErrorType.invalidResponse,
        origin: ApiErrorOrigin.unexpectedResponse,
        message: 'Não foi possível interpretar a resposta do MoveMind.',
        statusCode: statusCode,
        headers: headers,
        code: code,
        request: request,
      );
      try {
        onInvalidPayload?.call(error);
      } catch (_) {}
      throw error;
    }
  }

  R decodeObject<R>(R Function(Map<String, dynamic>) parse) =>
      decodePayload((value) {
        if (value is! Map<String, dynamic>) throw const FormatException();
        return parse(value);
      });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, {
    T Function(Object? value)? payloadParser,
    int statusCode = 200,
    Map<String, String> headers = const {},
    ApiRequestContext? request,
    void Function(ApiException)? onInvalidPayload,
  }) {
    final successful = json['isRequestSuccessful'];
    if (successful is! bool) {
      throw ApiException(
        type: ApiErrorType.invalidResponse,
        origin: ApiErrorOrigin.unexpectedResponse,
        statusCode: statusCode,
        headers: headers,
        request: request,
        message: 'A API retornou uma resposta invalida.',
      );
    }
    return ApiResponse<T>(
      isRequestSuccessful: successful,
      statusCode: statusCode,
      request: request,
      onInvalidPayload: onInvalidPayload,
      headers: Map.unmodifiable(headers),
      code:
          json['code'] is String &&
              RegExp(r'^[A-Za-z0-9_]{1,64}$').hasMatch(json['code'] as String)
          ? json['code'] as String
          : null,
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
