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
  });
  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final Object? technicalError;

  @override
  String toString() => 'ApiException($type, $statusCode): $message';
}
