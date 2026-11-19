import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../errors/api_exception.dart';
import 'api_diagnostics.dart';
import 'api_request_context.dart';
import 'api_response.dart';

typedef TokenProvider = String? Function();
typedef UnauthorizedHandler = Future<void> Function();

class ApiClient {
  ApiClient({
    required String baseUrl,
    required Duration timeout,
    required TokenProvider tokenProvider,
    required UnauthorizedHandler onUnauthorized,
    http.Client? httpClient,
    ApiDiagnosticLogger? diagnosticLogger,
    DateTime Function()? clock,
    String Function()? requestIdFactory,
  }) : _baseUrl = baseUrl,
       _timeout = timeout,
       _tokenProvider = tokenProvider,
       _onUnauthorized = onUnauthorized,
       _httpClient = httpClient ?? http.Client(),
       _logger = diagnosticLogger ?? _debugFailure,
       _clock = clock ?? DateTime.now,
       _requestId = requestIdFactory ?? const Uuid().v4;
  final String _baseUrl;
  final Duration _timeout;
  final TokenProvider _tokenProvider;
  final UnauthorizedHandler _onUnauthorized;
  final http.Client _httpClient;
  final ApiDiagnosticLogger _logger;
  final DateTime Function() _clock;
  final String Function() _requestId;
  final Map<String, DateTime> _cooldowns = {};
  String? _cooldownSession;

  static void _debugFailure(ApiDiagnostic event) {
    if (event.type != null) debugApiDiagnostic(event);
  }

  Future<ApiResponse<dynamic>> get(String path) => _send('GET', path);
  Future<ApiResponse<dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
    String? bearer,
  }) => _send(
    'POST',
    path,
    body: body,
    authenticated: authenticated,
    bearer: bearer,
  );
  Future<ApiResponse<dynamic>> put(String path, {Map<String, dynamic>? body}) =>
      _send('PUT', path, body: body);
  Future<ApiResponse<dynamic>> delete(String path) => _send('DELETE', path);
  Future<ApiResponse<dynamic>> multipart(
    String path, {
    required Map<String, String> fields,
    required List<http.MultipartFile> files,
    Duration? timeout,
  }) => _send('POST', path, fields: fields, files: files, timeout: timeout);

  Future<ApiResponse<dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? fields,
    List<http.MultipartFile>? files,
    Duration? timeout,
    bool authenticated = true,
    String? bearer,
  }) async {
    final identity = _tokenProvider()?.trim();
    if (_cooldownSession != identity) {
      _cooldowns.clear();
      _cooldownSession = identity;
    }
    final token = authenticated ? (bearer ?? identity)?.trim() : null;
    final hasToken = token != null && token.isNotEmpty;
    final id = _requestId();
    final elapsed = Stopwatch()..start();
    Uri? uri;
    int? status;
    Map<String, String> responseHeaders = const {};
    ApiRequestContext context() => ApiRequestContext(
      id: _validId(responseHeaders['x-request-id']) ?? id,
      method: method,
      route: _safeRoute(uri?.path ?? path.split('?').first),
      server: uri == null ? null : '${uri.scheme}://${uri.host}:${uri.port}',
      elapsedMilliseconds: elapsed.elapsedMilliseconds,
    );
    String? key;
    void diagnose({ApiException? error}) {
      try {
        _logger(
          ApiDiagnostic(
            context(),
            status: status ?? error?.statusCode,
            type: error?.type,
            origin: error?.origin,
            code: error?.code,
          ),
        );
      } catch (_) {}
    }

    try {
      uri = _buildUri(path);
      key = '$method ${uri.path}';
      final now = _clock().toUtc();
      _cooldowns.removeWhere((_, until) => !until.isAfter(now));
      final until = _cooldowns[key];
      if (until != null) {
        throw ApiException(
          type: ApiErrorType.rateLimited,
          message: 'Aguarde antes de tentar novamente.',
          statusCode: 429,
          code: 'retry_wait',
          headers: {
            'retry-after':
                '${(until.difference(now).inMilliseconds / 1000).ceil()}',
          },
        );
      }
      final headers = <String, String>{
        'Accept': 'application/json',
        'X-Request-ID': id,
      };
      if (body != null) headers['Content-Type'] = 'application/json';
      if (hasToken) headers['Authorization'] = 'Bearer $token';
      if (_isNgrokHost(uri.host)) {
        headers['ngrok-skip-browser-warning'] = 'true';
      }
      final http.BaseRequest request;
      if (fields != null) {
        request = http.MultipartRequest(method, uri)
          ..fields.addAll(fields)
          ..files.addAll(files ?? []);
      } else {
        final jsonRequest = http.Request(method, uri);
        if (body != null) jsonRequest.body = jsonEncode(body);
        request = jsonRequest;
      }
      request.headers.addAll(headers);
      final response = await (() async {
        final streamed = await _httpClient.send(request);
        return http.Response.fromStream(streamed);
      })().timeout(timeout ?? _timeout);
      status = response.statusCode;
      responseHeaders = Map.unmodifiable(
        response.headers.map(
          (key, value) => MapEntry(key.toLowerCase(), value),
        ),
      );
      final value = await _handleResponse(
        response,
        headers: responseHeaders,
        sentToken: hasToken ? token : null,
        request: context(),
      );
      diagnose();
      return value;
    } catch (cause) {
      final ApiException error;
      if (cause is ApiException) {
        error = cause.withRequest(context());
      } else {
        final type = switch (cause) {
          TimeoutException() => ApiErrorType.timeout,
          SocketException() ||
          http.ClientException() ||
          HandshakeException() => ApiErrorType.connection,
          FormatException() => ApiErrorType.invalidResponse,
          _ => ApiErrorType.unknown,
        };
        error = ApiException(
          type: type,
          origin:
              type == ApiErrorType.connection || type == ApiErrorType.timeout
              ? ApiErrorOrigin.transport
              : ApiErrorOrigin.unexpectedResponse,
          message: _defaultMessage(status),
          statusCode: status,
          headers: responseHeaders,
          technicalError: cause,
          request: context(),
        );
      }
      if (error.type == ApiErrorType.rateLimited &&
          key != null &&
          error.origin != ApiErrorOrigin.local) {
        final until = error.retryAt(_clock());
        if (until != null && until.isAfter(_clock().toUtc())) {
          if (_cooldowns.length >= 128) _cooldowns.clear();
          _cooldowns[key] = until;
        }
      }
      diagnose(error: error);
      throw error;
    }
  }

  Uri _buildUri(String path) =>
      Uri.parse('$_baseUrl${path.startsWith('/') ? path : '/$path'}');
  static bool _isNgrokHost(String host) => const [
    'ngrok-free.dev',
    'ngrok-free.app',
    'ngrok.dev',
    'ngrok.app',
    'ngrok.io',
  ].any((domain) => host.toLowerCase().endsWith('.$domain'));
  static String? _validId(String? value) =>
      value != null &&
          RegExp(
            r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
          ).hasMatch(value)
      ? value
      : null;

  Future<ApiResponse<dynamic>> _handleResponse(
    http.Response response, {
    required String? sentToken,
    required Map<String, String> headers,
    required ApiRequestContext request,
  }) async {
    if (response.statusCode == 204) {
      return ApiResponse<dynamic>(
        isRequestSuccessful: true,
        message: '',
        errorMessage: '',
        showSuccessMessage: false,
        statusCode: 204,
        headers: headers,
        request: request,
      );
    }
    // Invalidate only the session that actually sent this Bearer, even with a malformed body.
    if (response.statusCode == 401 &&
        sentToken != null &&
        _tokenProvider()?.trim() == sentToken) {
      await _onUnauthorized();
    }
    Map<String, dynamic>? json;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) json = decoded;
    } on FormatException {
      /* Non-JSON failures keep their HTTP status. */
    }
    final recognized =
        json?['isRequestSuccessful'] is bool &&
        json?['message'] is String &&
        json?['errorMessage'] is String &&
        json?['showSuccessMessage'] is bool &&
        (json?['code'] == null ||
            json?['code'] is String &&
                RegExp(
                  r'^[A-Za-z0-9_]{1,64}$',
                ).hasMatch(json!['code'] as String));
    final envelope = recognized
        ? ApiResponse<dynamic>.fromJson(
            json!,
            statusCode: response.statusCode,
            headers: headers,
            request: request,
            onInvalidPayload: (error) {
              try {
                _logger(
                  ApiDiagnostic(
                    request,
                    status: response.statusCode,
                    type: error.type,
                    origin: error.origin,
                    code: error.code,
                  ),
                );
              } catch (_) {}
            },
          )
        : null;
    final httpSuccess = response.statusCode >= 200 && response.statusCode < 300;
    if (httpSuccess && envelope?.isRequestSuccessful == true) return envelope!;
    final origin = recognized
        ? ApiErrorOrigin.api
        : ApiErrorOrigin.unexpectedResponse;
    final type = httpSuccess
        ? (envelope == null
              ? ApiErrorType.invalidResponse
              : ApiErrorType.validation)
        : _mapErrorType(response.statusCode);
    final businessMessage = envelope?.errorMessage.trim();
    throw ApiException(
      type: type,
      origin: origin,
      message:
          recognized &&
              response.statusCode < 500 &&
              businessMessage?.isNotEmpty == true
          ? businessMessage!
          : _defaultMessage(response.statusCode),
      statusCode: response.statusCode,
      headers: headers,
      code: envelope?.code,
      payload: envelope?.payload,
      request: request,
    );
  }

  static ApiErrorType _mapErrorType(int status) => switch (status) {
    400 || 422 => ApiErrorType.validation,
    401 => ApiErrorType.unauthorized,
    403 => ApiErrorType.forbidden,
    404 => ApiErrorType.notFound,
    409 => ApiErrorType.conflict,
    429 => ApiErrorType.rateLimited,
    >= 500 => ApiErrorType.server,
    _ => ApiErrorType.unknown,
  };
  static String _defaultMessage(int? status) => switch (status) {
    400 || 422 => 'Confira os dados e tente novamente.',
    401 => 'Sua sessão não está disponível. Entre novamente.',
    403 => 'Esta ação não está permitida para sua conta.',
    409 => 'As informações mudaram. Atualize os dados antes de continuar.',
    429 => 'Muitas solicitações. Aguarde antes de tentar novamente.',
    _ => 'Não foi possível concluir agora. Tente novamente em instantes.',
  };
  static String _safeRoute(String path) {
    const known = {
      'api',
      'v1',
      'auth',
      'login',
      'register',
      'session',
      'email',
      'confirm',
      'resend',
      'password',
      'forgot',
      'reset',
      'google',
      'link',
      'me',
      'metodos-acesso',
      'perfil-saude',
      'prioridades',
      'metas',
      'agua',
      'sono',
      'registros',
      'refeicoes',
      'resumo-diario',
      'resumo',
      'requisicoes',
      'analises',
      'reprocessar',
      'alimentos',
      'alternativas',
      'foto',
      'previa',
      'usuarios',
      'server',
      'ping',
    };
    return '/${path.split('/').where((part) => part.isNotEmpty).map((part) => known.contains(part) ? part : ':value').join('/')}';
  }
}
