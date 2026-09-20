import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/core/http/api_client.dart';

import '../test_helpers.dart';

void main() {
  ApiClient clientFor(
    Future<http.Response> Function(http.Request) handler, {
    String? token,
    Future<void> Function()? unauthorized,
    Duration timeout = const Duration(seconds: 1),
  }) => ApiClient(
    baseUrl: 'http://localhost:5013',
    timeout: timeout,
    tokenProvider: () => token,
    onUnauthorized: unauthorized ?? () async {},
    httpClient: MockClient(handler),
  );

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

  test('notifies an authenticated 401 even when its body is malformed', () async {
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
          ApiErrorType.invalidResponse,
        ),
      ),
    );
    expect(notifications, 1);
  });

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
          'Email invalido.',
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
