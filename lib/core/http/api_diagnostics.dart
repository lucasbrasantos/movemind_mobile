import 'package:flutter/foundation.dart';
import '../errors/api_exception.dart';
import 'api_request_context.dart';

typedef ApiDiagnosticLogger = void Function(ApiDiagnostic event);

class ApiDiagnostic {
  const ApiDiagnostic(
    this.request, {
    this.status,
    this.type,
    this.origin,
    this.code,
  });
  final ApiRequestContext request;
  final int? status;
  final ApiErrorType? type;
  final ApiErrorOrigin? origin;
  final String? code;
  @override
  String toString() =>
      'MoveMind HTTP ${request.id} ${request.method} '
      '${request.server ?? ""}${request.route} status=$status type=${type?.name} '
      'origin=${origin?.name} code=$code elapsed=${request.elapsedMilliseconds}ms';
}

void debugApiDiagnostic(ApiDiagnostic event) {
  if (kDebugMode) debugPrint(event.toString());
}
