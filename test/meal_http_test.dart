import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/meals/data/meal_service.dart';
import 'test_helpers.dart';
import 'meal_real_test_helpers.dart';

void main() {
  test(
    'multipart preserves Bearer/ngrok, field names, JPEG MIME, bytes and 202',
    () async {
      late http.Request sent;
      final client = ApiClient(
        baseUrl: 'https://test.ngrok-free.app',
        timeout: const Duration(seconds: 1),
        tokenProvider: () => 'bearer',
        onUnauthorized: () async {},
        httpClient: MockClient((request) async {
          sent = request;
          return jsonResponse(
            envelope(analysisTestPayload(state: 2)),
            status: 202,
          );
        }),
      );
      final service = MealService(
        client,
        uploadTimeout: const Duration(seconds: 2),
      );
      final result = await service.upload(
        File('assets/images/healthy-food-1.jpg').absolute.path,
        'request-uuid',
      );
      expect(result.id, 44);
      expect(sent.headers['Authorization'], 'Bearer bearer');
      expect(sent.headers['ngrok-skip-browser-warning'], 'true');
      final body = latin1.decode(sent.bodyBytes);
      expect(body, contains('name="IdRequisicao"'));
      expect(body, contains('request-uuid'));
      expect(body, contains('name="Imagem"; filename="refeicao.jpg"'));
      expect(body, contains('content-type: image/jpeg'));
      expect(sent.bodyBytes.length, greaterThan(2000000));
    },
  );
  test(
    'HTTP 429 retains Retry-After and supports HTTP date as well as seconds',
    () async {
      final client = ApiClient(
        baseUrl: 'https://test.local',
        timeout: const Duration(seconds: 1),
        tokenProvider: () => 'a',
        onUnauthorized: () async {},
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode(envelope(null, success: false)),
            429,
            headers: {'retry-after': '42'},
          ),
        ),
      );
      try {
        await client.get('/quota');
        fail('expected 429');
      } on ApiException catch (e) {
        expect(e.statusCode, 429);
        expect(
          e.retryAt(DateTime.utc(2026)),
          DateTime.utc(2026).add(const Duration(seconds: 42)),
        );
      }
      expect(
        const ApiException(
          type: ApiErrorType.unknown,
          message: 'quota',
          headers: {'retry-after': 'Wed, 21 Oct 2026 16:00:00 GMT'},
        ).retryAt(),
        DateTime.utc(2026, 10, 21, 16),
      );
    },
  );
  test(
    'HTTP 200 failure body remains a failed analysis, not successful processing',
    () async {
      final client = ApiClient(
        baseUrl: 'https://test.local',
        timeout: const Duration(seconds: 1),
        tokenProvider: () => null,
        onUnauthorized: () async {},
        httpClient: MockClient(
          (_) async => jsonResponse(
            envelope({
              ...analysisTestPayload(state: 6),
              'falha': {'mensagem': 'Gemini indisponível'},
            }),
          ),
        ),
      );
      final result = await MealService(
        client,
        uploadTimeout: const Duration(seconds: 90),
      ).analysis(44);
      expect(result.processing, isFalse);
      expect(result.failureMessage, 'Gemini indisponível');
    },
  );
  test(
    'edit preview posts version and historical item IDs to the dedicated endpoint',
    () async {
      late http.Request sent;
      final client = ApiClient(
        baseUrl: 'https://test.local',
        timeout: const Duration(seconds: 1),
        tokenProvider: () => 'a',
        onUnauthorized: () async {},
        httpClient: MockClient((r) async {
          sent = r;
          return jsonResponse(envelope(mealTestPayload()));
        }),
      );
      await MealService(
        client,
        uploadTimeout: const Duration(seconds: 90),
      ).preview({
        'versao': 'v1',
        'itens': [
          {'id': 201, 'gramas': 100},
        ],
      }, id: 77);
      expect(sent.url.path, '/api/v1/me/registros/refeicoes/77/previa');
      expect(sent.method, 'POST');
      expect(jsonDecode(sent.body)['versao'], 'v1');
    },
  );
}
