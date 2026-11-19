import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/models/home_models.dart';
import 'package:movemind/features/onboarding/data/onboarding_service.dart';
import 'package:movemind/features/onboarding/providers/onboarding_store.dart';
import 'package:movemind/features/profile/data/profile_service.dart';
import 'package:movemind/features/profile/models/food_goal_draft.dart';
import 'package:movemind/features/profile/models/goal_draft.dart';
import 'package:movemind/features/profile/models/nutrition_suggestion.dart';
import 'package:movemind/features/profile/models/profile_models.dart';
import 'package:movemind/features/profile/providers/nutrition_suggestion_store.dart';
import 'test_helpers.dart';

const suggestion = NutritionSuggestion(
  calories: 2350,
  protein: 118,
  carbohydrates: 294,
  fat: 78,
  method: 'henry_2005_peso_altura_v1',
);
const input = NutritionSuggestionInput(
  age: 25,
  weight: 70,
  height: 175,
  sexParameter: 'masculino',
  activity: 'pouco_ativa',
);

Future<AuthStore> authFixture() async {
  final auth = buildAuthStore(
    storage: MemorySessionStorage(),
    handler: (_) async => jsonResponse(envelope(authPayload())),
  );
  await auth.initialize();
  await auth.login(email: 'fixture@example.test', password: 'fixture');
  return auth;
}

ApiClient apiFixture(
  AuthStore auth,
  Future<http.Response> Function(http.Request) handler,
) => ApiClient(
  baseUrl: 'https://fixtures.example.test',
  timeout: const Duration(seconds: 1),
  tokenProvider: () => auth.token,
  onUnauthorized: auth.handleUnauthorized,
  httpClient: MockClient(handler),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'presets preserve units, dates and notes and never replace a weekly goal',
    () {
      final goal = GoalDraft(
        'agua',
        'Água',
        Icons.water_drop_outlined,
        2,
        'litros',
      );
      addTearDown(goal.dispose);
      goal.read({
        'valorAlvo': 14000,
        'unidade': 'mililitros',
        'periodicidade': 2,
        'inicio': '2025-01-02',
        'fim': '2035-04-05',
        'observacoes': 'Manter',
      });
      goal.useDailyPreset(2.5);
      expect(goal.request()!['valorAlvo'], 14000);
      expect(goal.dirty, isFalse);
      expect(goal.request()!['dataInicio'], '2025-01-02');
      goal.changePeriod(1);
      goal.useDailyPreset(2.5);
      expect(goal.request()!['valorAlvo'], 2500);
      expect(goal.request()!['observacoes'], 'Manter');
      expect(goal.request()!['dataFim'], '2035-04-05');
    },
  );

  test(
    'food remains empty until suggestion is explicitly accepted and fields stay optional',
    () {
      final draft = FoodGoalDraft()..version = 0;
      addTearDown(draft.dispose);
      expect(draft.input()!.calories, isNull);
      draft.apply(suggestion);
      expect(draft.input()!.protein, 118);
      draft.fields[2].clear();
      expect(draft.input()!.carbohydrates, isNull);
      expect(
        draft.input()!.toJson().keys,
        containsAll([
          'caloriasKcal',
          'proteinasG',
          'carboidratosDisponiveisG',
          'gordurasG',
        ]),
      );
    },
  );

  test('food priority is understood by all mobile readers', () {
    final data = {
      'tipos': ['agua', 'sono', 'alimentacao'],
    };
    expect(profilePriorities(data), contains('alimentacao'));
    expect(HomePriorities.fromJson(data).habits, contains(HomeHabit.meal));
  });

  test(
    'preview serializes requests and cancellation discards a late response',
    () async {
      final auth = await authFixture();
      addTearDown(auth.dispose);
      final result = Completer<NutritionSuggestion>();
      var calls = 0;
      final store = NutritionSuggestionStore(
        auth: auth,
        request: (_) {
          calls++;
          return result.future;
        },
      );
      addTearDown(store.dispose);
      final first = store.estimate(input);
      expect(await store.estimate(input), isFalse);
      expect(calls, 1);
      store.clear();
      result.complete(suggestion);
      expect(await first, isFalse);
      expect(store.data, isNull);
      expect(store.loading, isFalse);
    },
  );

  test('logout and a new session cannot receive an old preview', () async {
    final auth = await authFixture();
    addTearDown(auth.dispose);
    final result = Completer<NutritionSuggestion>();
    final store = NutritionSuggestionStore(
      auth: auth,
      request: (_) => result.future,
    );
    addTearDown(store.dispose);
    final request = store.estimate(input);
    await auth.logout();
    await auth.login(email: 'other@example.test', password: 'fixture');
    result.complete(suggestion);
    expect(await request, isFalse);
    expect(store.data, isNull);
  });

  test(
    'old server HTML never becomes a preview or technical user message',
    () async {
      final auth = await authFixture();
      addTearDown(auth.dispose);
      final service = ProfileService(
        apiFixture(
          auth,
          (_) async => http.Response('<html>upstream traceback</html>', 404),
        ),
      );
      final store = NutritionSuggestionStore(
        auth: auth,
        request: service.suggestNutritionGoals,
      );
      addTearDown(store.dispose);
      expect(await store.estimate(input), isFalse);
      expect(store.error, isNotNull);
      expect(store.error, isNot(contains('html')));
      expect(store.error, isNot(contains('traceback')));
      expect(store.data, isNull);
    },
  );

  test(
    'partial onboarding save retries only unconfirmed domains after explicit consultation',
    () async {
      final auth = await authFixture();
      addTearDown(auth.dispose);
      final writes = <String>[];
      var sleepAttempts = 0;
      final service = OnboardingService(
        apiFixture(auth, (request) async {
          if (request.method == 'PUT') {
            final body = jsonDecode(request.body) as Map;
            final type = body.keys.single as String;
            writes.add(type);
            if (type == 'sono' && ++sleepAttempts == 1) {
              return http.Response('<html>502</html>', 502);
            }
            return jsonResponse(
              envelope({'agua': null, 'sono': null, 'agendadas': []}),
            );
          }
          if (request.url.path.endsWith('prioridades')) {
            return jsonResponse(
              envelope({
                'tipos': ['agua'],
              }),
            );
          }
          if (request.url.path.endsWith('perfil-saude')) {
            return jsonResponse(envelope({'existe': false, 'perfil': null}));
          }
          return jsonResponse(
            envelope({'agua': null, 'sono': null, 'agendadas': []}),
          );
        }),
      );
      final store = OnboardingStore(service, auth: auth);
      addTearDown(store.dispose);
      final water = {
        'agua': {
          'valorAlvo': 2,
          'unidade': 'litros',
          'periodicidade': 1,
          'dataInicio': '2030-01-02',
          'dataFim': null,
        },
      };
      final sleep = {
        'sono': {
          'valorAlvo': 8,
          'unidade': 'horas',
          'periodicidade': 1,
          'dataInicio': '2030-01-02',
          'dataFim': null,
        },
      };
      expect(await store.saveGoals(water), isTrue);
      expect(await store.saveGoals(sleep), isFalse);
      expect(store.uncertain, isTrue);
      expect(await store.saveGoals(sleep), isFalse);
      expect(writes, ['agua', 'sono']);
      expect(await store.load(), isTrue);
      expect(await store.saveGoals(water), isTrue);
      expect(await store.saveGoals(sleep), isTrue);
      expect(writes, ['agua', 'sono', 'sono']);
    },
  );

  test(
    'confirmed save followed by read callback failure never repeats the PUT',
    () async {
      final auth = await authFixture();
      addTearDown(auth.dispose);
      var writes = 0;
      final store = OnboardingStore(
        OnboardingService(
          apiFixture(auth, (_) async {
            writes++;
            return jsonResponse(envelope({}));
          }),
        ),
        auth: auth,
        onSaved: () async => throw StateError('read failed'),
      );
      addTearDown(store.dispose);
      final body = {
        'agua': {'valorAlvo': 2},
      };
      expect(await store.saveGoals(body), isTrue);
      expect(store.refreshWarning, isNotNull);
      expect(await store.saveGoals(body), isTrue);
      expect(writes, 1);
    },
  );

  test('onboarding ignores reads arriving after logout', () async {
    final auth = await authFixture();
    addTearDown(auth.dispose);
    final pending = Completer<http.Response>();
    final store = OnboardingStore(
      OnboardingService(
        apiFixture(auth, (request) async {
          if (request.url.path.endsWith('prioridades')) return pending.future;
          return jsonResponse(envelope({}));
        }),
      ),
      auth: auth,
    );
    addTearDown(store.dispose);
    final load = store.load();
    await auth.logout();
    pending.complete(
      jsonResponse(
        envelope({
          'tipos': ['alimentacao'],
        }),
      ),
    );
    expect(await load, isFalse);
    expect(store.priorities, isEmpty);
    expect(store.goals, isNull);
  });
  test(
    'malformed food configuration stays recoverable in onboarding',
    () async {
      final auth = await authFixture();
      addTearDown(auth.dispose);
      final store = OnboardingStore(
        OnboardingService(
          apiFixture(auth, (request) async {
            if (request.url.path.endsWith('prioridades')) {
              return jsonResponse(
                envelope({
                  'tipos': ['agua'],
                }),
              );
            }
            if (request.url.path.endsWith('perfil-saude')) {
              return jsonResponse(envelope({'existe': false, 'perfil': null}));
            }
            return jsonResponse(
              envelope({
                'agua': null,
                'sono': null,
                'agendadas': [],
                'alimentacao': {'versao': 'invalid'},
              }),
            );
          }),
        ),
        auth: auth,
      );
      addTearDown(store.dispose);
      expect(await store.load(), isFalse);
      expect(store.error, isNotNull);
      expect(store.loading, isFalse);
      expect(store.goals, isNull);
      expect(auth.isAuthenticated, isTrue);
    },
  );

  test(
    'malformed food PUT is uncertain instead of a false confirmed save',
    () async {
      final auth = await authFixture();
      addTearDown(auth.dispose);
      var writes = 0;
      final store = OnboardingStore(
        OnboardingService(
          apiFixture(auth, (_) async {
            writes++;
            return jsonResponse(envelope({}));
          }),
        ),
        auth: auth,
      );
      addTearDown(store.dispose);
      final body = {
        'dataInicio': '2030-01-02',
        'versao': 0,
        'caloriasKcal': 2000,
        'proteinasG': null,
        'carboidratosDisponiveisG': null,
        'gordurasG': null,
      };
      expect(await store.saveFoodGoals(body), isFalse);
      expect(store.uncertain, isTrue);
      expect(store.confirmed('food', body), isFalse);
      expect(await store.saveFoodGoals(body), isFalse);
      expect(writes, 1);
    },
  );
}
