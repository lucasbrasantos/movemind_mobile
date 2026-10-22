import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../errors/api_exception.dart';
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
  }) : _baseUrl = baseUrl,
       _timeout = timeout,
       _tokenProvider = tokenProvider,
       _onUnauthorized = onUnauthorized,
       _httpClient = httpClient ?? http.Client();

  final String _baseUrl;
  final Duration _timeout;
  final TokenProvider _tokenProvider;
  final UnauthorizedHandler _onUnauthorized;
  final http.Client _httpClient;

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
    final token = authenticated ? (bearer ?? _tokenProvider())?.trim() : null;
    final hasToken = token != null && token.isNotEmpty;
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (hasToken) headers['Authorization'] = 'Bearer $token';

    try {
      final uri = _buildUri(path);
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
      // A response can stall after its headers arrive. Bound the full exchange
      // so record forms can report an unconfirmed write instead of hanging.
      final response = await (() async {
        final streamed = await _httpClient.send(request);
        return http.Response.fromStream(streamed);
      })().timeout(timeout ?? _timeout);
      return await _handleResponse(
        response,
        sentToken: hasToken ? token : null,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException catch (error) {
      throw ApiException(
        type: ApiErrorType.timeout,
        message: 'A API demorou para responder. Tente novamente.',
        technicalError: error,
      );
    } on SocketException catch (error) {
      throw ApiException(
        type: ApiErrorType.connection,
        message: 'Nao foi possivel conectar ao servidor.',
        technicalError: error,
      );
    } on http.ClientException catch (error) {
      throw ApiException(
        type: ApiErrorType.connection,
        message: 'Nao foi possivel conectar ao servidor.',
        technicalError: error,
      );
    } on FormatException catch (error) {
      throw ApiException(
        type: ApiErrorType.invalidResponse,
        message: 'A API retornou uma resposta invalida.',
        technicalError: error,
      );
    } catch (error) {
      throw ApiException(
        type: ApiErrorType.unknown,
        message: 'Ocorreu um erro inesperado. Tente novamente.',
        technicalError: error,
      );
    }
  }

  Uri _buildUri(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$_baseUrl$normalizedPath');
  }

  static bool _isNgrokHost(String host) {
    final normalized = host.toLowerCase();
    return const [
      'ngrok-free.dev',
      'ngrok-free.app',
      'ngrok.dev',
      'ngrok.app',
      'ngrok.io',
    ].any((domain) => normalized.endsWith('.$domain'));
  }

  Future<ApiResponse<dynamic>> _handleResponse(
    http.Response response, {
    required String? sentToken,
  }) async {
    if (response.statusCode == 204) {
      return ApiResponse<dynamic>(
        isRequestSuccessful: true,
        message: '',
        errorMessage: '',
        showSuccessMessage: false,
        statusCode: 204,
        headers: Map.unmodifiable(response.headers),
      );
    }

    // Um 401 só invalida a sessão que enviou o pedido. Uma resposta atrasada
    // após troca de conta não pode expirar a sessão nova. O corpo pode até ser
    // vazio ou malformado: a decisão depende do status e do Bearer atual.
    if (response.statusCode == 401 &&
        sentToken != null &&
        _tokenProvider()?.trim() == sentToken) {
      await _onUnauthorized();
    }

    Map<String, dynamic>? json;
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) json = decoded;
      } on FormatException {
        // Gateway/provider errors can return HTML. Preserve their status and
        // Retry-After; only malformed successful JSON is a parsing failure.
        if (response.statusCode >= 200 && response.statusCode < 300) rethrow;
      }
    }

    ApiResponse<dynamic>? envelope;
    if (json != null && json.containsKey('isRequestSuccessful')) {
      envelope = ApiResponse<dynamic>.fromJson(
        json,
        statusCode: response.statusCode,
        headers: response.headers,
      );
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (envelope == null) {
        throw const ApiException(
          type: ApiErrorType.invalidResponse,
          message: 'A API retornou uma resposta invalida.',
        );
      }
      return envelope;
    }
    throw ApiException(
      type: _mapErrorType(response.statusCode),
      message: _extractMessage(json, envelope, response.statusCode),
      statusCode: response.statusCode,
      headers: Map.unmodifiable(response.headers),
      code: envelope?.code,
      payload: envelope?.payload,
    );
  }

  String _extractMessage(
    Map<String, dynamic>? json,
    ApiResponse<dynamic>? envelope,
    int statusCode,
  ) {
    if (envelope != null) {
      final value = envelope.errorMessage.isNotEmpty
          ? envelope.errorMessage
          : envelope.message;
      if (value.isNotEmpty) return value;
    }
    final detail = json?['detail'];
    if (detail is String && detail.isNotEmpty) return detail;
    final title = json?['title'];
    if (title is String && title.isNotEmpty) return title;
    return _defaultMessage(statusCode);
  }

  ApiErrorType _mapErrorType(int statusCode) => switch (statusCode) {
    400 => ApiErrorType.validation,
    401 => ApiErrorType.unauthorized,
    403 => ApiErrorType.forbidden,
    404 => ApiErrorType.notFound,
    409 => ApiErrorType.conflict,
    >= 500 => ApiErrorType.server,
    _ => ApiErrorType.unknown,
  };

  String _defaultMessage(int statusCode) => switch (statusCode) {
    400 => 'Verifique os dados informados.',
    401 => 'Credenciais invalidas ou sessao expirada.',
    403 => 'Voce nao tem permissao para esta operacao.',
    404 => 'Recurso nao encontrado.',
    409 => 'A operacao conflita com o estado atual.',
    429 => 'Muitas solicitações. Aguarde antes de tentar novamente.',
    >= 500 => 'O servidor encontrou um erro. Tente novamente.',
    _ => 'Nao foi possivel concluir a operacao.',
  };
}
