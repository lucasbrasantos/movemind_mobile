import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/data/home_service.dart';
import 'package:movemind/features/home/providers/home_dashboard_store.dart';
import 'package:movemind/features/home/providers/home_store.dart';
import 'package:movemind/features/meals/data/meal_service.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/providers/meal_store.dart';
import 'package:movemind/features/records/models/record_models.dart';

import 'meal_real_test_helpers.dart';
import 'records_test_helpers.dart';
import 'meals_test_helpers.dart';
import 'profile_test_helpers.dart';
import 'test_helpers.dart';

const _waterPath = '/api/v1/me/registros/agua/resumo-diario';
const _sleepPath = '/api/v1/me/registros/sono/resumo';
const _mealPath = '/api/v1/me/registros/refeicoes/resumo-diario';
const _latestPath = '/api/v1/me/registros/refeicoes';

class _DashboardRig {
  _DashboardRig(this.auth) {
    final client = ApiClient(
      baseUrl: 'https://test.local',
      timeout: const Duration(seconds: 5),
      tokenProvider: () => auth.token,
      onUnauthorized: auth.handleUnauthorized,
      httpClient: MockClient((request) async {
        requests.add(request);
        if (request.url.path == _waterPath && waterGate != null) {
          return waterGate!.future;
        }
        if (request.url.path == _mealPath && mealGate != null) {
          return mealGate!.future;
        }
        if (request.url.path == _latestPath && latestGate != null) {
          return latestGate!.future;
        }
        return response(request);
      }),
    );
    home = HomeStore(
      service: HomeService(client),
      authStore: auth,
      clock: () => now,
    );
    meals = MealStore(
      service: MealService(client, uploadTimeout: const Duration(seconds: 90)),
      auth: auth,
      storage: MemoryMealStorage(),
      picker: TestMealPicker(),
      normalizer: TestMealNormalizer(),
      clock: () => now,
    );
    dashboard = HomeDashboardStore(home: home, meals: meals, auth: auth);
  }

  final AuthStore auth;
  final requests = <http.Request>[];
  DateTime now = DateTime.utc(2026, 10, 22, 12);
  String waterDay = '2026-10-22', mealDay = '2026-10-22';
  int waterRecords = 1, sleepRecords = 1, mealRecords = 1;
  bool failWater = false, failSleep = false, failMeals = false;
  bool failExplicitMeals = false, failLatest = false, wrongLatestDay = false;
  int failureStatus = 503;
  Completer<http.Response>? waterGate, mealGate, latestGate;
  late final HomeStore home;
  late final MealStore meals;
  late final HomeDashboardStore dashboard;

  Json nutrition(String day, {int? count}) => {
    'data': day,
    'quantidadeRegistros': count ?? mealRecords,
    'totais': mealTestPayload()['totais'],
    'totaisCompletos': false,
    'possuiEstimativas': false,
  };

  http.Response response(http.Request request) {
    final path = request.url.path;
    if (request.method == 'GET' && path == '$_latestPath/77') {
      return jsonResponse(
        envelope({
          ...mealTestPayload(),
          'dataHoraRegistro': '${waterDay}T12:00:00',
        }),
      );
    }
    if (request.method == 'DELETE') {
      mealRecords = 0;
      return http.Response('', 204);
    }
    if (path == _latestPath && failLatest) {
      return http.Response('unavailable', 503);
    }
    if (path == _waterPath && failWater ||
        path == _sleepPath && failSleep ||
        path == _mealPath &&
            (failMeals ||
                failExplicitMeals &&
                    request.url.queryParameters.containsKey('data'))) {
      return jsonResponse(
        envelope(null, success: false),
        status: failureStatus,
      );
    }
    final Object payload = switch (path) {
      '/api/v1/me' => {
        ...authPayload()['usuario'] as Json,
        'id': auth.sessionInfo?.userId ?? 7,
      },
      '/api/v1/me/prioridades' => {
        'tipos': ['sono'],
      },
      _waterPath => homeWaterPayload(
        date: waterDay,
        consumed: waterRecords == 0 ? 0 : 1690,
        records: waterRecords,
      ),
      _sleepPath => homeSleepPayload(
        date: request.url.queryParameters['inicio']!,
        minutes: sleepRecords == 0 ? 0 : 405,
        records: sleepRecords,
      ),
      _mealPath => nutrition(request.url.queryParameters['data'] ?? mealDay),
      '/api/v1/me/registros/refeicoes' => recordPagePayload(
        mealRecords == 0
            ? []
            : [
                {
                  ...mealTestPayload(),
                  'dataHoraRegistro':
                      '${wrongLatestDay ? '2026-10-21' : request.url.queryParameters['inicio']}T12:00:00',
                },
              ],
        size: int.parse(request.url.queryParameters['tamanhoPagina']!),
        total: mealRecords,
      ),
      _ => throw StateError('Unexpected dashboard request: ${request.url}'),
    };
    return jsonResponse(envelope(payload));
  }

  List<http.Request> reads(String path) =>
      requests.where((request) => request.url.path == path).toList();

  static Future<_DashboardRig> create() async {
    final rig = _DashboardRig(await buildProfileAuth());
    addTearDown(() {
      rig.dashboard.dispose();
      rig.home.dispose();
      rig.meals.dispose();
    });
    return rig;
  }
}

Future<void> _settleReads() async {
  for (var i = 0; i < 4; ++i) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final today = DateTime.utc(2026, 10, 22);
  final tomorrow = DateTime.utc(2026, 10, 23);

  test(
    'latest meal queries one item ordered descending in the coordinated API day',
    () async {
      final rig = await _DashboardRig.create();
      rig.mealRecords = 3;
      await rig.dashboard.refresh();
      expect(rig.dashboard.latestMeal?.id, 77);
      expect(rig.reads(_latestPath).single.url.queryParameters, {
        'inicio': '2026-10-22',
        'fim': '2026-10-22',
        'pagina': '1',
        'tamanhoPagina': '1',
        'ordenarPor': 'dataHoraRegistro',
        'direcao': 'desc',
      });
      rig.failLatest = true;
      await rig.dashboard.loadLatestMeal(force: true);
      expect(rig.dashboard.latestMeal?.id, 77); // Same-day snapshot.
      expect(rig.dashboard.latestMealError, isNotNull);
      expect(rig.dashboard.water, isNotNull);
      expect(rig.dashboard.nutrition, isNotNull);
    },
  );

  test(
    'empty nutrition omits recent query and a delete updates the last meal',
    () async {
      final rig = await _DashboardRig.create();
      await rig.dashboard.refresh();
      final last = rig.dashboard.latestMeal!;
      expect(await rig.meals.deleteMeal(last), isTrue);
      await _settleReads();
      expect(rig.dashboard.latestMeal, isNull);
      expect(rig.dashboard.latestMealEmpty, isTrue);
      expect(rig.meals.mutationRevision, 1);
      final count = rig.reads(_latestPath).length;
      await rig.dashboard.loadLatestMeal(force: true);
      expect(rig.reads(_latestPath).length, count);
    },
  );

  test('a wrong-day recent response cannot enter the Home', () async {
    final rig = await _DashboardRig.create();
    rig.wrongLatestDay = true;
    await rig.dashboard.refresh();
    expect(rig.dashboard.latestMeal, isNull);
    expect(rig.dashboard.latestMealError, isNotNull);
    expect(rig.dashboard.nutrition, isNotNull);
  });

  test('logout and account change reject delayed last-meal response', () async {
    final rig = await _DashboardRig.create();
    await rig.dashboard.refresh();
    final gate = rig.latestGate = Completer<http.Response>();
    final pending = rig.dashboard.loadLatestMeal(force: true);
    await _settleReads();
    await rig.auth.logout();
    await rig.auth.login(email: 'another@example.test', password: 'Test123!');
    rig.latestGate = null;
    rig.waterDay = rig.mealDay = '2026-10-23';
    await rig.dashboard.refresh();
    gate.complete(
      jsonResponse(
        envelope(
          recordPagePayload([
            {
              ...mealTestPayload(id: 99),
              'dataHoraRegistro': '2026-10-22T12:15:00',
            },
          ], size: 1),
        ),
      ),
    );
    await pending;
    expect(rig.dashboard.latestMeal?.id, 77);
    expect(recordDate(rig.dashboard.latestMeal!.dateTime), '2026-10-23');
  });

  test(
    'water anchors all domains and realigns a different default meal day',
    () async {
      final rig = await _DashboardRig.create();
      rig.mealDay = '2026-10-21';
      await rig.dashboard.refresh();

      expect(rig.dashboard.date, today);
      expect(rig.dashboard.water?.date, today);
      expect(rig.dashboard.sleep?.start, today);
      expect(rig.meals.summaryDate, today);
      expect(rig.dashboard.nutrition?['data'], '2026-10-22');
      expect(rig.reads(_mealPath), hasLength(2));
      expect(rig.reads(_mealPath).first.url.queryParameters, isEmpty);
      expect(rig.reads(_mealPath).last.url.queryParameters, {
        'data': '2026-10-22',
      });
      expect(rig.reads(_sleepPath).single.url.queryParameters, {
        'inicio': '2026-10-22',
        'fim': '2026-10-22',
        'porFimSono': 'true',
      });
      expect(rig.requests.every((request) => request.method == 'GET'), isTrue);
    },
  );

  test(
    'a validated meal day anchors explicit sleep dates after water failure',
    () async {
      final rig = await _DashboardRig.create();
      rig.failWater = true;
      rig.mealDay = '2030-01-17';
      await rig.dashboard.refresh();

      expect(rig.dashboard.date, DateTime.utc(2030, 1, 17));
      expect(rig.dashboard.water, isNull);
      expect(rig.home.waterError, isNotNull);
      expect(rig.dashboard.sleep?.start, DateTime.utc(2030, 1, 17));
      expect(rig.reads(_sleepPath).single.url.queryParameters, {
        'inicio': '2030-01-17',
        'fim': '2030-01-17',
        'porFimSono': 'true',
      });
      expect(rig.reads(_mealPath), hasLength(1));
    },
  );

  test(
    'without any valid API day sleep remains unavailable and unqueried',
    () async {
      final rig = await _DashboardRig.create();
      rig.failWater = true;
      rig.mealDay = '2026-02-30';
      await rig.dashboard.refresh();

      expect(rig.dashboard.date, isNull);
      expect(rig.dashboard.sleep, isNull);
      expect(rig.dashboard.nutrition, isNull);
      expect(rig.home.sleepError, isNotNull);
      expect(rig.meals.summaryError, isNotNull);
      expect(rig.reads(_sleepPath), isEmpty);
      expect(rig.dashboard.sleepLoading, isFalse);
      expect(rig.dashboard.updating, isFalse);
    },
  );

  test('meals alone count as records regardless of priorities', () async {
    final rig = await _DashboardRig.create();
    rig.waterRecords = rig.sleepRecords = 0;
    await rig.dashboard.refresh();

    expect(rig.dashboard.water?.recordCount, 0);
    expect(rig.dashboard.sleep?.recordCount, 0);
    expect(rig.dashboard.nutrition?['quantidadeRegistros'], 1);
    expect(rig.dashboard.hasRecords, isTrue);
    expect(rig.dashboard.water, isNotNull);
    expect(rig.dashboard.sleep, isNotNull);
  });

  test('an empty day has no records across the three summaries', () async {
    final rig = await _DashboardRig.create();
    rig.waterRecords = rig.sleepRecords = rig.mealRecords = 0;
    await rig.dashboard.refresh();

    expect(rig.dashboard.hasRecords, isFalse);
    expect(rig.dashboard.date, today);
    expect(rig.dashboard.water, isNotNull);
    expect(rig.dashboard.sleep, isNotNull);
    expect(rig.dashboard.nutrition, isNotNull);
  });

  test(
    'same-session same-day refresh retains snapshots with independent errors',
    () async {
      final rig = await _DashboardRig.create();
      await rig.dashboard.refresh();
      rig.failWater = rig.failSleep = rig.failMeals = true;
      final pending = rig.dashboard.refresh(force: true);
      expect(rig.dashboard.updating, isTrue);
      expect(rig.dashboard.water?.recordCount, 1);
      expect(rig.dashboard.sleep?.recordCount, 1);
      expect(rig.dashboard.nutrition?['quantidadeRegistros'], 1);
      await pending;

      expect(rig.dashboard.updating, isFalse);
      expect(rig.dashboard.date, today);
      expect(rig.dashboard.water?.recordCount, 1);
      expect(rig.dashboard.sleep?.recordCount, 1);
      expect(rig.dashboard.nutrition?['quantidadeRegistros'], 1);
      expect(rig.home.waterError, isNotNull);
      expect(rig.home.sleepError, isNotNull);
      expect(rig.meals.summaryError, isNotNull);
    },
  );

  test(
    'logout prevents delayed domains from restoring dashboard data',
    () async {
      final rig = await _DashboardRig.create();
      final water = rig.waterGate = Completer<http.Response>();
      final meal = rig.mealGate = Completer<http.Response>();
      final pending = rig.dashboard.refresh();
      await _settleReads();
      await rig.auth.logout();
      water.complete(
        jsonResponse(envelope(homeWaterPayload(date: '2026-10-22'))),
      );
      meal.complete(jsonResponse(envelope(rig.nutrition('2026-10-22'))));
      await pending;

      expect(rig.dashboard.date, isNull);
      expect(rig.dashboard.water, isNull);
      expect(rig.dashboard.sleep, isNull);
      expect(rig.dashboard.nutrition, isNull);
      expect(rig.dashboard.hasRecords, isFalse);
      expect(rig.dashboard.updating, isFalse);
    },
  );

  test(
    'account switch rejects old responses and shows only the new account',
    () async {
      final rig = await _DashboardRig.create();
      final water = rig.waterGate = Completer<http.Response>();
      final meal = rig.mealGate = Completer<http.Response>();
      final old = rig.dashboard.refresh();
      await _settleReads();
      await rig.auth.logout();
      await rig.auth.login(email: 'another@example.test', password: 'Test123!');
      rig.waterGate = rig.mealGate = null;
      rig.waterDay = rig.mealDay = '2026-10-23';
      rig.mealRecords = 2;
      await rig.dashboard.refresh();
      water.complete(
        jsonResponse(envelope(homeWaterPayload(date: '2026-10-22'))),
      );
      meal.complete(
        jsonResponse(envelope(rig.nutrition('2026-10-22', count: 1))),
      );
      await old;

      expect(rig.dashboard.date, tomorrow);
      expect(rig.dashboard.water?.date, tomorrow);
      expect(rig.dashboard.sleep?.start, tomorrow);
      expect(rig.dashboard.nutrition?['data'], '2026-10-23');
      expect(rig.dashboard.nutrition?['quantidadeRegistros'], 2);
    },
  );

  test('401 clears a previously populated dashboard', () async {
    final rig = await _DashboardRig.create();
    await rig.dashboard.refresh();
    rig.failWater = rig.failMeals = true;
    rig.failureStatus = 401;
    await rig.dashboard.refresh(force: true);

    expect(rig.auth.isAuthenticated, isFalse);
    expect(rig.dashboard.date, isNull);
    expect(rig.dashboard.water, isNull);
    expect(rig.dashboard.sleep, isNull);
    expect(rig.dashboard.nutrition, isNull);
    expect(rig.dashboard.updating, isFalse);
  });

  test(
    'a new water day hides yesterday meals while their refresh is delayed',
    () async {
      final rig = await _DashboardRig.create();
      await rig.dashboard.refresh();
      rig.now = DateTime.utc(2026, 10, 23, 12);
      rig.waterDay = rig.mealDay = '2026-10-23';
      final meal = rig.mealGate = Completer<http.Response>();
      final pending = rig.dashboard.refresh(force: true);
      await _settleReads();

      expect(rig.home.water?.date, tomorrow);
      expect(rig.dashboard.date, tomorrow);
      expect(rig.dashboard.water?.date, tomorrow);
      expect(rig.dashboard.nutrition, isNull);
      expect(rig.dashboard.mealLoading, isTrue);

      rig.mealGate = null;
      meal.complete(jsonResponse(envelope(rig.nutrition('2026-10-23'))));
      await pending;
      expect(rig.dashboard.nutrition?['data'], '2026-10-23');
      expect(rig.dashboard.sleep?.start, tomorrow);
    },
  );

  test(
    'rollover with failed reads never keeps yesterday as the active day',
    () async {
      final rig = await _DashboardRig.create();
      await rig.dashboard.refresh();
      rig.now = DateTime.utc(2026, 10, 23, 12);
      rig.failWater = rig.failMeals = true;
      await rig.dashboard.refresh(force: true);

      expect(rig.dashboard.date, isNull);
      expect(rig.dashboard.water, isNull);
      expect(rig.dashboard.sleep, isNull);
      expect(rig.dashboard.nutrition, isNull);
      expect(rig.dashboard.updating, isFalse);
      expect(rig.home.waterError, isNotNull);
      expect(rig.meals.summaryError, isNotNull);
    },
  );

  test(
    'an isolated meal update realigns automatically to unchanged water day',
    () async {
      final rig = await _DashboardRig.create();
      await rig.dashboard.refresh();
      rig.mealDay = '2026-10-21';

      // This is the read used after a confirmed meal, outside dashboard.refresh.
      await rig.meals.loadSummary(force: true);
      await _settleReads();

      expect(rig.dashboard.date, today);
      expect(rig.dashboard.water?.date, today);
      expect(rig.meals.summaryDate, today);
      expect(rig.dashboard.nutrition?['data'], '2026-10-22');
      expect(rig.reads(_mealPath).last.url.queryParameters, {
        'data': '2026-10-22',
      });
      expect(rig.dashboard.updating, isFalse);
    },
  );

  test('failed automatic meal alignment stops without a retry loop', () async {
    final rig = await _DashboardRig.create();
    await rig.dashboard.refresh();
    rig.mealDay = '2026-10-21';
    rig.failExplicitMeals = true;

    await rig.meals.loadSummary(force: true);
    await _settleReads();
    final settledReadCount = rig.reads(_mealPath).length;
    await _settleReads();

    expect(rig.dashboard.date, today);
    expect(rig.dashboard.water?.date, today);
    expect(rig.dashboard.nutrition, isNull);
    expect(rig.meals.summaryError, isNotNull);
    expect(rig.dashboard.updating, isFalse);
    expect(
      rig
          .reads(_mealPath)
          .where(
            (request) => request.url.queryParameters['data'] == '2026-10-22',
          ),
      hasLength(1),
    );
    expect(rig.reads(_mealPath).length, settledReadCount);
    expect(settledReadCount, lessThan(6));
  });
}
