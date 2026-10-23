import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/core/errors/failure_messages.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/http/api_diagnostics.dart';
import 'package:movemind/features/auth/data/auth_service.dart';
import '../test_helpers.dart';

const _id = 'd47b3054-6868-4383-82b8-8bc050ff5c56';
const _serverId = '515c2bd6-591c-4309-bb86-5284b85f3050';

ApiClient _client(
  Future<http.Response> Function(http.Request) handler, {
  ApiDiagnosticLogger? logger,
  DateTime Function()? clock,
  String? Function()? token,
  Future<void> Function()? unauthorized,
}) => ApiClient(
  baseUrl: 'https://api.example.test',
  timeout: const Duration(milliseconds: 30),
  tokenProvider: token ?? () => null,
  onUnauthorized: unauthorized ?? () async {},
  httpClient: MockClient(handler),
  diagnosticLogger: logger ?? (_) {},
  clock: clock,
  requestIdFactory: () => _id,
);

Future<ApiException> _failure(Future<Object?> operation) async {
  try {
    await operation;
  } on ApiException catch (error) {
    return error;
  }
  throw StateError('Expected ApiException');
}

void main() {
  test(
    'correlates headers, payload and sanitized diagnostic without secrets',
    () async {
      final events = <ApiDiagnostic>[];
      final payload = {'desafioId': 'challenge-private'};
      final client = _client(
        (request) async {
          expect(request.headers['x-request-id'], _id);
          expect(request.headers['authorization'], 'Bearer bearer-private');
          return http.Response(
            jsonEncode({
              ...envelope(
                payload,
                success: false,
                error: 'Confirme seu e-mail.',
              ),
              'code': 'email_confirmation_required',
            }),
            403,
            headers: {
              'X-Request-ID': _serverId,
              'Retry-After': '60',
              'content-type': 'application/json; charset=utf-8',
            },
          );
        },
        logger: events.add,
        token: () => 'bearer-private',
      );
      final error = await _failure(
        client.post(
          '/api/v1/me/registros/refeicoes/private-id?email=user-secret&token=query-secret',
          body: {
            'senha': 'password-secret',
            'codigo': '123456',
            'foto': 'photo-secret',
          },
        ),
      );
      expect(error.request?.id, _serverId);
      expect(error.code, 'email_confirmation_required');
      expect(error.payload, payload);
      expect(error.headers['retry-after'], '60');
      expect(error.origin, ApiErrorOrigin.api);
      expect(error.request?.route, '/api/v1/me/registros/refeicoes/:value');
      expect(error.request?.elapsedMilliseconds, greaterThanOrEqualTo(0));
      final diagnostic = '${events.single} $error';
      for (final secret in [
        'bearer-private',
        'user-secret',
        'query-secret',
        'password-secret',
        '123456',
        'photo-secret',
        'challenge-private',
        'private-id',
      ]) {
        expect(diagnostic, isNot(contains(secret)));
      }
    },
  );

  test(
    'request IDs are distinct and a malformed response ID is ignored',
    () async {
      final ids = <String>[];
      final client = ApiClient(
        baseUrl: 'http://local.test',
        timeout: const Duration(seconds: 1),
        tokenProvider: () => null,
        onUnauthorized: () async {},
        httpClient: MockClient((request) async {
          ids.add(request.headers['x-request-id']!);
          return http.Response(
            jsonEncode(envelope({})),
            200,
            headers: {'x-request-id': 'secret-invalid-id'},
          );
        }),
      );
      final first = await client.get('/api/v1/me');
      await client.get('/api/v1/me');
      expect(ids.toSet(), hasLength(2));
      expect(ids.first, matches(RegExp(r'^[a-f0-9-]{36}$')));
      expect(first.request?.id, ids.first);
    },
  );

  for (final status in [404, 502]) {
    test(
      'HTML $status never supplies user copy or evidence of absence',
      () async {
        final error = await _failure(
          _client(
            (_) async => http.Response(
              '<html>nginx private-provider-body</html>',
              status,
            ),
          ).post('/api/v1/auth/login'),
        );
        expect(error.statusCode, status);
        expect(error.origin, ApiErrorOrigin.unexpectedResponse);
        expect(error.uncertainWrite, isTrue);
        expect(error.isApiNotFound('meal_request_not_found'), isFalse);
        final message = FailureMessages.message(
          error,
          operation: FailureOperation.signIn,
        );
        expect(message, contains('serviço de acesso'));
        expect(message, isNot(contains('nginx')));
      },
    );
  }

  test(
    'only matching API code proves the requested entity is absent',
    () async {
      for (final (code, expected) in [
        ('endpoint_not_found', false),
        ('resource_not_found', false),
        ('meal_not_found', false),
        ('meal_request_not_found', true),
      ]) {
        final error = await _failure(
          _client(
            (_) async => jsonResponse({
              ...envelope(
                null,
                success: false,
                error: 'Registro não disponível.',
              ),
              'code': code,
            }, status: 404),
          ).get('/api/v1/me/registros/refeicoes/requisicoes/uuid'),
        );
        expect(error.isApiNotFound('meal_request_not_found'), expected);
      }
    },
  );

  test(
    '2xx failed business envelope is rejected before a success DTO is parsed',
    () async {
      final client = _client(
        (_) async => jsonResponse({
          ...envelope(
            {'desafioId': 'preserved'},
            success: false,
            error: 'Confira os dados.',
          ),
          'code': 'validation_failed',
        }),
      );
      final error = await _failure(
        AuthService(client).login(email: 'x@y.test', password: 'private'),
      );
      expect(error.type, ApiErrorType.validation);
      expect(error.origin, ApiErrorOrigin.api);
      expect(error.statusCode, 200);
      expect(error.payload, {'desafioId': 'preserved'});
      expect(error.request?.id, _id);
    },
  );

  test(
    'malformed success payload carries request metadata and safe diagnostics',
    () async {
      final events = <ApiDiagnostic>[];
      final error = await _failure(
        AuthService(
          _client(
            (_) async =>
                jsonResponse(envelope({'unexpected': 'provider-secret'})),
            logger: events.add,
          ),
        ).login(email: 'x@y.test', password: 'private'),
      );
      expect(error.type, ApiErrorType.invalidResponse);
      expect(error.origin, ApiErrorOrigin.unexpectedResponse);
      expect(error.request?.method, 'POST');
      expect(error.statusCode, 200);
      expect(events.last.type, ApiErrorType.invalidResponse);
      expect(events.join(), isNot(contains('provider-secret')));
    },
  );

  test(
    'logger exceptions do not replace success or transport failure',
    () async {
      final success = _client(
        (_) async => jsonResponse(envelope({})),
        logger: (_) => throw StateError('logger'),
      );
      expect((await success.get('/api/v1/me')).isRequestSuccessful, isTrue);
      final failure = await _failure(
        _client(
          (_) async => throw const SocketException('private-host'),
          logger: (_) => throw StateError('logger'),
        ).get('/api/v1/me'),
      );
      expect(failure.type, ApiErrorType.connection);
      expect(failure.origin, ApiErrorOrigin.transport);
      expect(FailureMessages.message(failure), contains('conectar'));
    },
  );

  test(
    '429 honors Retry-After without sending another request and releases after deadline',
    () async {
      var now = DateTime.utc(2026, 10, 22, 10);
      var calls = 0;
      final client = _client((_) async {
        calls++;
        return http.Response(
          jsonEncode({
            ...envelope(null, success: false),
            'code': 'rate_limited',
          }),
          429,
          headers: {'Retry-After': '60'},
        );
      }, clock: () => now);
      final error = await _failure(client.post('/api/v1/auth/email/resend'));
      expect(error.type, ApiErrorType.rateLimited);
      expect(error.retryAt(now), now.add(const Duration(seconds: 60)));
      expect(FailureMessages.message(error, now: now), contains('60 segundos'));
      now = now.add(const Duration(seconds: 15));
      final blocked = await _failure(client.post('/api/v1/auth/email/resend'));
      expect(blocked.origin, ApiErrorOrigin.local);
      expect(blocked.headers['retry-after'], '45');
      expect(calls, 1);
      now = now.add(const Duration(seconds: 46));
      await _failure(client.post('/api/v1/auth/email/resend'));
      expect(calls, 2);
    },
  );

  test('HTTP-date Retry-After is preserved', () async {
    final now = DateTime.utc(2026, 10, 22, 10);
    final deadline = now.add(const Duration(minutes: 2));
    final error = await _failure(
      _client(
        (_) async => http.Response(
          '',
          429,
          headers: {'retry-after': HttpDate.format(deadline)},
        ),
        clock: () => now,
      ).get('/api/v1/me'),
    );
    expect(error.retryAt(now), deadline);
  });

  test('late 401 only invalidates the bearer that originated it', () async {
    var token = 'old-token';
    var invalidations = 0;
    final pending = Completer<http.Response>();
    final started = Completer<void>();
    final client = _client(
      (_) {
        started.complete();
        return pending.future;
      },
      token: () => token,
      unauthorized: () async {
        invalidations++;
      },
    );
    final request = client.get('/api/v1/me');
    await started.future;
    token = 'new-token';
    pending.complete(http.Response('', 401));
    await _failure(request);
    expect(invalidations, 0);
  });

  test(
    'unknown technical messages are replaced and known business copy stays readable',
    () {
      const base = ApiException(
        type: ApiErrorType.conflict,
        origin: ApiErrorOrigin.api,
        message: 'Sua análise expirou. Faça uma nova análise.',
        code: 'conflict',
      );
      expect(FailureMessages.message(base), base.message);
      for (final error in [
        const ApiException(
          type: ApiErrorType.validation,
          origin: ApiErrorOrigin.api,
          code: 'new_unknown_code',
          message: 'private-provider-body',
        ),
        const ApiException(
          type: ApiErrorType.validation,
          origin: ApiErrorOrigin.api,
          message: '<h1>private-provider-body</h1>',
        ),
        const ApiException(
          type: ApiErrorType.validation,
          origin: ApiErrorOrigin.api,
          message: 'System.InvalidOperationException private-provider-body',
        ),
      ]) {
        expect(
          FailureMessages.message(error),
          isNot(contains('private-provider-body')),
        );
      }
      for (final (code, message) in [
        ('email_delivery_failed', 'solicite outro código'),
        ('google_unavailable', 'senha'),
        ('invalid_google_credential', 'Google'),
      ]) {
        expect(
          FailureMessages.message(
            ApiException(
              type: ApiErrorType.server,
              origin: ApiErrorOrigin.api,
              code: code,
              message: 'private-provider-body',
            ),
          ),
          contains(message),
        );
      }
    },
  );
}
