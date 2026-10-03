import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/profile/data/profile_service.dart';
import 'package:movemind/features/profile/models/profile_models.dart';

import 'profile_test_helpers.dart';
import 'test_helpers.dart';

ProfileService _service(Future<http.Response> Function(http.Request) handler) =>
    ProfileService(
      ApiClient(
        baseUrl: 'http://localhost:5013',
        timeout: const Duration(seconds: 2),
        tokenProvider: () => 'test-token',
        onUnauthorized: () async {},
        httpClient: MockClient(handler),
      ),
    );

void main() {
  test(
    'health GET reads existence wrapper while PUT reads direct profile',
    () async {
      final requests = <http.Request>[];
      final service = _service((request) async {
        requests.add(request);
        return jsonResponse(
          envelope(
            request.method == 'GET'
                ? profileHealthStatusPayload()
                : profileHealthPayload(),
          ),
        );
      });
      final health = await service.health();
      final saved = await service.saveHealth(health!.copyWith(weightKg: 74));
      expect(saved.id, 11);
      expect(jsonDecode(requests.last.body), {
        ...health.toJson(),
        'pesoKg': 74,
      });
      expect(
        requests.every(
          (request) => request.headers['Authorization'] == 'Bearer test-token',
        ),
        isTrue,
      );
      expect(requests.map((request) => request.method), ['GET', 'PUT']);
    },
  );

  test(
    'absent health is a successful null, not a fabricated profile',
    () async {
      final service = _service(
        (request) async =>
            jsonResponse(envelope(profileHealthStatusPayload(exists: false))),
      );
      expect(await service.health(), isNull);
    },
  );

  test(
    'individual goal PUT uses explicit period and touches only requested habit',
    () async {
      http.Request? sent;
      final service = _service((request) async {
        sent = request;
        return jsonResponse(
          envelope(
            profileGoalPayload(
              habit: 'sono',
              target: 3360,
              unit: 'minutos',
              periodicity: 2,
            ),
          ),
        );
      });
      final input = GoalInput(
        target: 3360,
        unit: 'minutos',
        periodicity: 2,
        start: DateTime(2026, 10, 9),
        notes: 'Preservar',
      );
      final goal = await service.saveGoal('sono', input);
      expect(goal.habit, 'sono');
      expect(sent!.url.path, '/api/v1/me/metas/sono');
      expect(jsonDecode(sent!.body), input.toJson());
      expect((jsonDecode(sent!.body) as Map).containsKey('agua'), isFalse);
    },
  );

  test(
    'priorities PUT substitutes the complete set without invented habits',
    () async {
      final service = _service((request) async {
        expect(jsonDecode(request.body), {
          'tipos': ['sono'],
        });
        return jsonResponse(
          envelope({
            'tipos': ['sono'],
          }),
        );
      });
      expect(await service.savePriorities({'sono'}), {'sono'});
    },
  );

  test(
    'malformed successful payload and rejected envelope surface actionable errors',
    () async {
      final malformed = _service(
        (request) async =>
            jsonResponse(envelope({'existe': true, 'perfil': null})),
      );
      expect(malformed.health(), throwsA(isA<ApiException>()));
      final rejected = _service(
        (request) async => jsonResponse(
          envelope(null, success: false, error: 'Revise a meta'),
        ),
      );
      expect(
        rejected.goals(),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message,
            'message',
            'Revise a meta',
          ),
        ),
      );
    },
  );
}
