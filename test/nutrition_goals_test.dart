import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/profile/data/profile_service.dart';
import 'package:movemind/features/profile/models/nutrition_goal_models.dart';
import 'package:movemind/features/profile/models/profile_models.dart';
import 'package:movemind/features/profile/providers/nutrition_goals_store.dart';

import 'profile_test_helpers.dart';
import 'test_helpers.dart';

Map<String, dynamic> nutritionGoalPayload({
  num? calories = 2000,
  num? protein = 120,
}) => {
  'inicio': '2026-10-23',
  'fim': null,
  'caloriasKcal': calories,
  'proteinasG': protein,
  'carboidratosDisponiveisG': null,
  'gordurasG': null,
};
Map<String, dynamic> nutritionGoalsPayload({
  int version = 0,
  Map<String, dynamic>? current,
}) => {
  'dataReferencia': '2026-10-23',
  'versao': version,
  'aplicavel': current,
  'vigente': current,
  'agendada': null,
};

ProfileService _service(
  AuthStore auth,
  Future<http.Response> Function(http.Request) handle,
) => ProfileService(
  ApiClient(
    baseUrl: 'http://localhost:5013',
    timeout: const Duration(seconds: 2),
    tokenProvider: () => auth.token,
    onUnauthorized: auth.handleUnauthorized,
    httpClient: MockClient(handle),
  ),
);

void main() {
  test(
    'observing pending feedback does not construct the HTTP service',
    () async {
      final auth = await buildProfileAuth();
      var factories = 0;
      var reads = 0;
      final store = NutritionGoalsStore(
        auth: auth,
        serviceFactory: () {
          factories++;
          return _service(auth, (request) async {
            reads++;
            return jsonResponse(envelope(nutritionGoalsPayload()));
          });
        },
        onSaved: () async {},
      );
      addTearDown(store.dispose);
      void listener() {}
      store.addListener(listener);
      expect(store.refreshWarning, isNull);
      expect(factories, 0);
      expect(reads, 0);
      await store.load();
      await store.load(force: true);
      expect(factories, 1);
      expect(reads, 2);
      store.removeListener(listener);
    },
  );

  test(
    'nullable targets are independent; snapshot always sends all fields',
    () {
      final parsed = NutritionGoals.fromJson(
        nutritionGoalsPayload(current: nutritionGoalPayload(calories: null)),
      );
      expect(parsed.version, 0);
      expect(parsed.current!.calories, isNull);
      expect(parsed.current!.protein, 120);
      expect(parsed.current!.targetCount, 1);
      final input = NutritionGoalInput(
        start: DateTime(2026, 10, 23),
        version: 0,
        protein: 120,
      );
      expect(input.toJson(), {
        'dataInicio': '2026-10-23',
        'versao': 0,
        'caloriasKcal': null,
        'proteinasG': 120.0,
        'carboidratosDisponiveisG': null,
        'gordurasG': null,
      });
      expect(
        NutritionGoalInput(start: input.start, version: 1).toJson().keys,
        hasLength(6),
      );
      expect(
        NutritionGoalSnapshot.fromJson(
          nutritionGoalPayload(calories: null, protein: null),
        ).hasTargets,
        isFalse,
      );
    },
  );

  test('invalid or omitted target data and invalid versions are rejected', () {
    for (final invalid in [0, -1, double.infinity, '120']) {
      expect(
        () => NutritionGoalSnapshot.fromJson({
          ...nutritionGoalPayload(),
          'proteinasG': invalid,
        }),
        throwsA(isA<ApiException>()),
      );
    }
    final omitted = nutritionGoalPayload()..remove('gordurasG');
    expect(
      () => NutritionGoalSnapshot.fromJson(omitted),
      throwsA(isA<ApiException>()),
    );
    expect(
      () => NutritionGoals.fromJson({...nutritionGoalsPayload(), 'versao': -1}),
      throwsA(isA<ApiException>()),
    );
  });

  test(
    'legacy profile goals stay compatible; food is outside habit schedules',
    () {
      expect(ProfileGoals.fromJson(profileGoalsPayload()).nutrition, isNull);
      final value = ProfileGoals.fromJson({
        ...profileGoalsPayload(),
        'alimentacao': nutritionGoalsPayload(current: nutritionGoalPayload()),
      });
      expect(value.water!.habit, 'agua');
      expect(value.sleep!.habit, 'sono');
      expect(value.scheduled, isEmpty);
      expect(value.nutrition!.current!.calories, 2000);
    },
  );

  test(
    'daily summary keeps server percentages and old-server unknown targets',
    () {
      final old = MealNutritionProgress.fromSummary({
        'totais': [
          {'codigo': 'ENERGIA_KCAL', 'quantidade': 2300, 'completo': true},
          {'codigo': 'PROTEINAS_G', 'quantidade': null, 'completo': false},
        ],
        'possuiEstimativas': true,
      });
      expect(old.calories.consumed, 2300);
      expect(old.calories.target, isNull);
      expect(old.calories.percent, isNull);
      expect(old.protein.consumed, isNull);
      expect(old.protein.partial, isTrue);
      final progress = {
        'consumo': 2300,
        'alvo': 2000,
        'percentual': 115,
        'parcial': true,
        'possuiEstimativas': true,
      };
      final result = MealNutritionProgress.fromSummary({
        'progressoAlimentar': {
          'calorias': progress,
          'proteinas': progress,
          'carboidratosDisponiveis': progress,
          'gorduras': progress,
        },
      });
      expect(result.calories.percent, 115);
      expect(result.calories.partial, isTrue);
      expect(result.hasMissingTargets, isFalse);
    },
  );

  test(
    'service includes explicit civil query, bearer, and full PUT snapshot',
    () async {
      final auth = await buildProfileAuth();
      final calls = <http.Request>[];
      final service = _service(auth, (request) async {
        calls.add(request);
        return jsonResponse(envelope(nutritionGoalsPayload()));
      });
      await service.nutritionGoals(date: DateTime(2026, 10, 23));
      await service.saveNutritionGoals(
        NutritionGoalInput(start: DateTime(2026, 10, 23), version: 0),
      );
      expect(calls.first.url.queryParameters, {'data': '2026-10-23'});
      expect(calls.last.url.path, '/api/v1/me/metas/alimentacao');
      expect(calls.last.headers['Authorization'], 'Bearer first-token');
      expect(jsonDecode(calls.last.body)['gordurasG'], isNull);
      expect(
        (jsonDecode(calls.last.body) as Map).containsKey('gordurasG'),
        isTrue,
      );
    },
  );

  test('confirmed save and failed refresh only retries reads', () async {
    final auth = await buildProfileAuth();
    final calls = <String>[];
    var failRefresh = true;
    var version = 0;
    final store = NutritionGoalsStore(
      auth: auth,
      service: _service(auth, (request) async {
        calls.add(request.method);
        if (request.method == 'PUT') version++;
        return jsonResponse(envelope(nutritionGoalsPayload(version: version)));
      }),
      onSaved: () async {
        if (failRefresh) throw StateError('read failed');
      },
    );
    addTearDown(store.dispose);
    await store.load();
    final saved = await store.save(
      NutritionGoalInput(
        start: DateTime(2026, 10, 23),
        version: 0,
        calories: 2000,
      ),
    );
    expect(saved, isTrue);
    expect(store.data!.version, 1);
    expect(store.refreshWarning, isNotNull);
    failRefresh = false;
    await store.retryUpdates();
    expect(calls, ['GET', 'PUT', 'GET']);
    expect(store.refreshWarning, isNull);
  });

  test(
    'retry coalesces through dependent reads and blocks another save',
    () async {
      final auth = await buildProfileAuth();
      final callbackStarted = Completer<void>();
      final callbackGate = Completer<void>();
      var writes = 0;
      var reads = 0;
      var callbacks = 0;
      final store = NutritionGoalsStore(
        auth: auth,
        service: _service(auth, (request) async {
          if (request.method == 'PUT') {
            writes++;
          } else {
            reads++;
          }
          return jsonResponse(envelope(nutritionGoalsPayload(version: writes)));
        }),
        onSaved: () async {
          if (++callbacks == 1) throw StateError('Pending read');
          callbackStarted.complete();
          await callbackGate.future;
        },
      );
      addTearDown(store.dispose);
      await store.load();
      expect(
        await store.save(
          NutritionGoalInput(start: DateTime(2026, 10, 23), version: 0),
        ),
        isTrue,
      );
      final first = store.retryUpdates();
      await callbackStarted.future;
      expect(store.loading, isFalse);
      expect(store.updating, isTrue);
      expect(identical(store.retryUpdates(), first), isTrue);
      expect(identical(store.load(force: true), first), isTrue);
      expect(
        await store.save(
          NutritionGoalInput(start: DateTime(2026, 10, 23), version: 1),
        ),
        isFalse,
      );
      expect(writes, 1);
      expect(reads, 2);
      expect(callbacks, 2);
      callbackGate.complete();
      await first;
      expect(store.updating, isFalse);
      expect(store.refreshWarning, isNull);
    },
  );

  test(
    'late retry callback cannot restore warnings in a replacement session',
    () async {
      final auth = await buildProfileAuth();
      final callbackStarted = Completer<void>();
      final callbackGate = Completer<void>();
      var reads = 0;
      final store = NutritionGoalsStore(
        auth: auth,
        service: _service(
          auth,
          (request) async =>
              jsonResponse(envelope(nutritionGoalsPayload(version: ++reads))),
        ),
        onSaved: () async {
          callbackStarted.complete();
          await callbackGate.future;
          throw StateError('Old summaries failed');
        },
      );
      addTearDown(store.dispose);
      await store.load();
      final oldRetry = store.retryUpdates();
      await callbackStarted.future;
      await auth.logout();
      expect(store.updating, isFalse);
      expect(store.data, isNull);
      expect(
        await auth.login(email: 'other@movemind.local', password: 'test-only'),
        isTrue,
      );
      await store.load();
      expect(store.data!.version, 3);
      callbackGate.complete();
      await oldRetry;
      expect(store.data!.version, 3);
      expect(store.refreshWarning, isNull);
      expect(store.updating, isFalse);
      expect(store.loading, isFalse);
    },
  );

  test('uncertain write blocks resubmission until explicit read', () async {
    final auth = await buildProfileAuth();
    var writes = 0;
    final store = NutritionGoalsStore(
      auth: auth,
      onSaved: () async {},
      service: _service(auth, (request) async {
        if (request.method == 'PUT') {
          writes++;
          throw http.ClientException('connection closed');
        }
        return jsonResponse(envelope(nutritionGoalsPayload()));
      }),
    );
    addTearDown(store.dispose);
    await store.load();
    final input = NutritionGoalInput(start: DateTime(2026, 10, 23), version: 0);
    expect(await store.save(input), isFalse);
    expect(store.uncertain, isTrue);
    expect(await store.save(input), isFalse);
    expect(writes, 1);
    await store.load(force: true);
    expect(store.uncertain, isFalse);
    expect(writes, 1);
  });

  test(
    'conflict blocks writes until explicit consultation, retaining data',
    () async {
      final auth = await buildProfileAuth();
      var writes = 0;
      var version = 0;
      final store = NutritionGoalsStore(
        auth: auth,
        onSaved: () async {},
        service: _service(auth, (request) async {
          if (request.method == 'PUT') {
            writes++;
            return jsonResponse(
              envelope(null, success: false, error: 'Conflito.'),
              status: 409,
            );
          }
          return jsonResponse(
            envelope(nutritionGoalsPayload(version: version)),
          );
        }),
      );
      addTearDown(store.dispose);
      await store.load();
      final input = NutritionGoalInput(
        start: DateTime(2026, 10, 23),
        version: 0,
      );
      expect(await store.save(input), isFalse);
      expect(store.conflict, isTrue);
      expect(store.data!.version, 0);
      expect(await store.save(input), isFalse);
      expect(writes, 1);
      version = 1;
      await store.load(force: true);
      expect(store.conflict, isFalse);
      expect(store.data!.version, 1);
    },
  );

  test(
    'late save after logout cannot republish goals or call refresh',
    () async {
      final auth = await buildProfileAuth();
      final gate = Completer<http.Response>();
      var refreshes = 0;
      final store = NutritionGoalsStore(
        auth: auth,
        onSaved: () async {
          refreshes++;
        },
        service: _service(
          auth,
          (request) async => request.method == 'PUT'
              ? gate.future
              : jsonResponse(envelope(nutritionGoalsPayload())),
        ),
      );
      addTearDown(store.dispose);
      await store.load();
      final pending = store.save(
        NutritionGoalInput(start: DateTime(2026, 10, 23), version: 0),
      );
      await auth.logout();
      gate.complete(jsonResponse(envelope(nutritionGoalsPayload(version: 1))));
      expect(await pending, isFalse);
      expect(store.data, isNull);
      expect(store.saving, isFalse);
      expect(refreshes, 0);
    },
  );
}
