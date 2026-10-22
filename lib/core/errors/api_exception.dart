import 'dart:io';

enum ApiErrorType {
  validation,
  unauthorized,
  forbidden,
  notFound,
  conflict,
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
  });
  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final Object? technicalError;
  final Map<String, String> headers;
  final String? code;
  final Object? payload;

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
  String toString() => 'ApiException($type, $statusCode): $message';
}
