import 'dart:io';
import '../http/api_request_context.dart';

enum ApiErrorOrigin { api, transport, unexpectedResponse, local }

enum ApiErrorType {
  validation,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  rateLimited,
  server,
  timeout,
  connection,
  invalidResponse,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.message,
    this.statusCode,
    this.technicalError,
    this.headers = const {},
    this.code,
    this.payload,
    this.origin = ApiErrorOrigin.local,
    this.request,
  });
  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final Object? technicalError;
  final Map<String, String> headers;
  final String? code;
  final Object? payload;
  final ApiErrorOrigin origin;
  final ApiRequestContext? request;

  bool isApiNotFound(String expectedCode) =>
      origin == ApiErrorOrigin.api && statusCode == 404 && code == expectedCode;

  bool get uncertainWrite =>
      origin == ApiErrorOrigin.unexpectedResponse ||
      code == 'endpoint_not_found' ||
      switch (type) {
        ApiErrorType.timeout ||
        ApiErrorType.connection ||
        ApiErrorType.invalidResponse ||
        ApiErrorType.server ||
        ApiErrorType.unknown => true,
        _ => false,
      };

  ApiException withRequest(ApiRequestContext value) => ApiException(
    type: type,
    message: message,
    statusCode: statusCode,
    technicalError: technicalError,
    headers: headers,
    code: code,
    payload: payload,
    origin: origin,
    request: request ?? value,
  );

  DateTime? retryAt([DateTime? now]) {
    final value = headers['retry-after'];
    if (value == null) return null;
    final seconds = int.tryParse(value);
    if (seconds != null) {
      return (now ?? DateTime.now()).toUtc().add(Duration(seconds: seconds));
    }
    try {
      return HttpDate.parse(value).toUtc();
    } on FormatException {
      return DateTime.tryParse(value)?.toUtc();
    }
  }

  @override
  String toString() =>
      'ApiException($type, $statusCode, $code, ${request?.id})';
}
