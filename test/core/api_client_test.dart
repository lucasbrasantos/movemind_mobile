import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/core/http/api_client.dart';

import '../test_helpers.dart';

void main() {
  test(
    'timeout includes a stalled response body after successful headers',
    () async {
      final body = StreamController<List<int>>();
      final client = ApiClient(
        baseUrl: 'http://localhost:5013',
        timeout: const Duration(milliseconds: 20),
        tokenProvider: () => 'test-token',
        onUnauthorized: () async {},
        httpClient: _StalledBodyClient(body.stream),
      );
      await expectLater(
        client.post('/resource', body: {'volumeMl': 350}),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiErrorType.timeout,
          ),
        ),
      );
      await body.close();
    },
  );
  ApiClient clientFor(
    Future<http.Response> Function(http.Request) handler, {
    String? token,
    Future<void> Function()? unauthorized,
    Duration timeout = const Duration(seconds: 1),
    String baseUrl = 'http://localhost:5013',
  }) => ApiClient(
    baseUrl: baseUrl,
    timeout: timeout,
    tokenProvider: () => token,
    onUnauthorized: unauthorized ?? () async {},
    httpClient: MockClient(handler),
  );

  for (final host in [
    'movemind.ngrok-free.dev',
    'movemind.ngrok-free.app',
    'movemind.ngrok.dev',
    'movemind.ngrok.app',
    'MOVEMIND.NGROK.IO',
  ]) {
    test('sends ngrok bypass for $host', () async {
      final client = clientFor((request) async {
        expect(request.headers['ngrok-skip-browser-warning'], 'true');
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return jsonResponse(envelope(null));
      }, baseUrl: 'https://$host');
      await client.get('/api/v1/auth/session');
    });
  }

  for (final baseUrl in [
    'http://localhost:5013',
    'https://api.example.com',
    'https://ngrok-service.example.com',
    'https://movemind.ngrok-free.dev.example.com',
  ]) {
    test(
      'omits ngrok bypass for $baseUrl, even with ngrok in the path',
      () async {
        final client = clientFor((request) async {
          expect(
            request.headers.containsKey('ngrok-skip-browser-warning'),
            isFalse,
          );
          return jsonResponse(envelope(null));
        }, baseUrl: baseUrl);
        await client.get('/ngrok/resource');
      },
    );
  }

  test('ngrok bypass covers all verbs and preserves JSON and Bearer', () async {
    final methods = <String>[];
    final client = clientFor(
      (request) async {
        methods.add(request.method);
        expect(request.headers['ngrok-skip-browser-warning'], 'true');
        expect(request.headers['Authorization'], 'Bearer test-token');
        expect(request.headers['Accept'], 'application/json');
        if (request.method == 'POST' || request.method == 'PUT') {
          expect(request.headers['Content-Type'], contains('application/json'));
          expect(request.body, '{"id":1}');
        }
        return jsonResponse(envelope(null));
      },
      baseUrl: 'https://movemind.ngrok-free.dev',
      token: 'test-token',
    );
    await client.get('/resource');
    await client.post('/resource', body: {'id': 1});
    await client.put('/resource', body: {'id': 1});
    await client.delete('/resource');
    expect(methods, ['GET', 'POST', 'PUT', 'DELETE']);
  });

  test('parses a successful envelope', () async {
    final client = clientFor((_) async => jsonResponse(envelope({'id': 1})));
    final response = await client.get('/resource');
    expect(response.isRequestSuccessful, isTrue);
    expect((response.payload as Map<String, dynamic>)['id'], 1);
  });

  test('accepts an empty 204 response', () async {
    final client = clientFor((_) async => http.Response('', 204));
    final response = await client.delete('/resource/1');
    expect(response.isRequestSuccessful, isTrue);
    expect(response.payload, isNull);
  });

  test('maps an enveloped validation error', () async {
    final client = clientFor(
      (_) async => jsonResponse(
        envelope(null, success: false, error: 'Dados invalidos.'),
        status: 400,
      ),
    );
    await expectLater(
      client.post('/resource'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.type, 'type', ApiErrorType.validation)
            .having((e) => e.message, 'message', 'Dados invalidos.'),
      ),
    );
  });

  test('handles an empty 401 and only notifies when Bearer was sent', () async {
    var notifications = 0;
    final authenticated = clientFor(
      (_) async => http.Response('', 401),
      token: 'token',
      unauthorized: () async => notifications++,
    );
    await expectLater(
      authenticated.get('/private'),
      throwsA(isA<ApiException>()),
    );
    expect(notifications, 1);

    final public = clientFor((_) async => http.Response('', 401));
    await expectLater(public.post('/login'), throwsA(isA<ApiException>()));
    expect(notifications, 1);
  });

  test(
    'notifies an authenticated 401 even when its body is malformed',
    () async {
      var notifications = 0;
      final client = clientFor(
        (_) async => http.Response('not-json', 401),
        token: 'token',
        unauthorized: () async => notifications++,
      );

      await expectLater(
        client.get('/private'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.unauthorized,
          ),
        ),
      );
      expect(notifications, 1);
    },
  );

  test('maps ProblemDetails and malformed success responses', () async {
    final problem = clientFor(
      (_) async => jsonResponse({
        'title': 'Falha de validacao',
        'detail': 'Email invalido.',
      }, status: 400),
    );
    await expectLater(
      problem.post('/resource'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Confira os dados e tente novamente.',
        ),
      ),
    );

    final malformed = clientFor((_) async => http.Response('not-json', 200));
    await expectLater(
      malformed.get('/resource'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.type,
          'type',
          ApiErrorType.invalidResponse,
        ),
      ),
    );
  });

  test('maps timeout and client connection errors', () async {
    final timeoutClient = clientFor((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return http.Response('', 200);
    }, timeout: const Duration(milliseconds: 5));
    await expectLater(
      timeoutClient.get('/slow'),
      throwsA(
        isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.timeout),
      ),
    );

    final offline = clientFor(
      (_) async => throw http.ClientException('offline'),
    );
    await expectLater(
      offline.get('/resource'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.type,
          'type',
          ApiErrorType.connection,
        ),
      ),
    );
  });
}

class _StalledBodyClient extends http.BaseClient {
  _StalledBodyClient(this.body);
  final Stream<List<int>> body;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(
        body,
        201,
        headers: {'content-type': 'application/json'},
      );
}
