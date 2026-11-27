import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/data/home_service.dart';
import 'package:movemind/features/home/models/home_models.dart';
import 'package:movemind/features/home/providers/home_store.dart';

import 'test_helpers.dart';

Future<AuthStore> _auth({MemorySessionStorage? storage}) async {
  storage ??= MemorySessionStorage();
  storage.value = StoredSession(
    token: 'first-token',
    expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
  );
  final auth = buildAuthStore(
    storage: storage,
    handler: (request) async => jsonResponse(
      envelope(
        request.url.path.endsWith('/login')
            ? {
                ...authPayload(),
                'token': 'second-token',
                'usuario': {
                  ...authPayload()['usuario'] as Map<String, dynamic>,
                  'id': 8,
                },
              }
            : sessionPayload(),
      ),
    ),
  );
  await auth.initialize();
  addTearDown(auth.dispose);
  return auth;
}

Object _payload(
  http.Request request, {
  List<String> priorities = const ['agua', 'sono'],
  Map<String, dynamic>? water,
  Map<String, dynamic>? sleep,
  int userId = 7,
}) => switch (request.url.path) {
  '/api/v1/me' => {
    ...authPayload()['usuario'] as Map<String, dynamic>,
    'id': userId,
  },
  '/api/v1/me/prioridades' => {'tipos': priorities},
  '/api/v1/me/registros/agua/resumo-diario' => water ?? homeWaterPayload(),
  '/api/v1/me/registros/sono/resumo' => sleep ?? homeSleepPayload(),
  _ => throw StateError('Unexpected request: ${request.url}'),
};

HomeStore _withClock(
  AuthStore auth,
  DateTime Function() clock,
  Future<http.Response> Function(http.Request) handler,
) {
  final client = ApiClient(
    baseUrl: 'http://localhost:5013',
    timeout: const Duration(seconds: 2),
    tokenProvider: () => auth.token,
    onUnauthorized: auth.handleUnauthorized,
    httpClient: MockClient(handler),
  );
  final store = HomeStore(
    service: HomeService(client),
    authStore: auth,
    clock: clock,
  );
  addTearDown(store.dispose);
  return store;
}

void main() {
  test(
    'water priority is preserved while both summaries load with authenticated GETs',
    () async {
      final auth = await _auth();
      final requests = <http.Request>[];
      final store = buildHomeStore(
        auth,
        handler: (request) async {
          requests.add(request);
          return jsonResponse(
            envelope(_payload(request, priorities: ['agua'])),
          );
        },
      );
      await store.refresh();
      expect(store.status, HomeStatus.ready);
      expect(store.data!.priorities.habits, [HomeHabit.water]);
      expect(store.data!.priorities.visibleHabits, HomeHabit.values);
      expect(store.data!.water!.consumedMl, 1690);
      expect(store.data!.sleep!.totalMinutes, 405);
      expect(requests, hasLength(4));
      expect(requests.every((r) => r.method == 'GET'), isTrue);
      expect(
        requests.every(
          (r) => r.headers['Authorization'] == 'Bearer first-token',
        ),
        isTrue,
      );
    },
  );

  test(
    'sleep-only priority preserves water and uses the date chosen by the API',
    () async {
      final auth = await _auth();
      final requests = <http.Request>[];
      const date = '2030-01-17';
      final store = buildHomeStore(
        auth,
        handler: (request) async {
          requests.add(request);
          return jsonResponse(
            envelope(
              _payload(
                request,
                priorities: ['sono'],
                water: homeWaterPayload(date: date),
                sleep: homeSleepPayload(date: date),
              ),
            ),
          );
        },
      );
      await store.refresh();
      expect(store.status, HomeStatus.ready);
      expect(store.data!.water!.consumedMl, 1690);
      expect(store.data!.sleep!.totalMinutes, 405);
      final query = requests.last.url.queryParameters;
      expect(query, {'inicio': date, 'fim': date, 'porFimSono': 'true'});
      expect(store.data!.date, DateTime.utc(2030, 1, 17));
    },
  );

  test(
    'empty priorities use suggestions without saving priorities or goals',
    () async {
      final auth = await _auth();
      final methods = <String>[];
      final store = buildHomeStore(
        auth,
        handler: (request) async {
          methods.add(request.method);
          return jsonResponse(envelope(_payload(request, priorities: [])));
        },
      );
      await store.refresh();
      expect(store.data!.priorities.usesSuggestions, isTrue);
      expect(store.data!.priorities.habits, isEmpty);
      expect(store.data!.priorities.visibleHabits, HomeHabit.values);
      expect(methods, everyElement('GET'));
    },
  );

  test(
    'period targets, percentages and nullable sleep goals come from the API',
    () async {
      final auth = await _auth();
      final store = buildHomeStore(
        auth,
        handler: (request) async => jsonResponse(
          envelope(
            _payload(
              request,
              water: homeWaterPayload(
                period: homeGoalPayload(
                  start: '2026-09-27',
                  end: '2026-10-03',
                  periodicity: 'mista',
                  target: 13714.29,
                  achieved: 1690,
                  percentage: 17.23,
                  defaultApplied: true,
                ),
              ),
              sleep: homeSleepPayload(
                dailyGoal: null,
                periods: [
                  homeGoalPayload(
                    start: '2026-09-27',
                    end: '2026-10-03',
                    periodicity: 'semanal',
                    target: 3360,
                    achieved: 1230,
                    percentage: 36.61,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await store.refresh();
      expect(store.data!.water!.goalPeriod.target, 13714.29);
      expect(store.data!.water!.goalPeriod.percentage, 17.23);
      expect(store.data!.water!.goalPeriod.periodicity, GoalPeriodicity.mixed);
      expect(store.data!.sleep!.dailyGoalMinutes, isNull);
      expect(store.data!.sleep!.goalPeriods.single.achieved, 1230);
    },
  );

  test(
    'no records is a ready state based on daily counts, including weekly goals',
    () async {
      final auth = await _auth();
      final store = buildHomeStore(
        auth,
        handler: (request) async => jsonResponse(
          envelope(
            _payload(
              request,
              water: homeWaterPayload(
                consumed: 0,
                records: 0,
                period: homeGoalPayload(
                  start: '2026-09-27',
                  end: '2026-10-03',
                  periodicity: 'semanal',
                  achieved: 900,
                  target: 14000,
                ),
              ),
              sleep: homeSleepPayload(minutes: 0, records: 0),
            ),
          ),
        ),
      );
      await store.refresh();
      expect(store.status, HomeStatus.ready);
      expect(store.data!.hasRecords, isFalse);
      expect(store.errorMessage, isNull);
    },
  );

  test(
    'concurrent refreshes share a request and preserve a same-day snapshot',
    () async {
      final auth = await _auth();
      var fail = false;
      var hold = false;
      final gate = Completer<http.Response>();
      var waterCalls = 0;
      final store = buildHomeStore(
        auth,
        handler: (request) async {
          if (request.url.path.endsWith('resumo-diario')) {
            waterCalls++;
            if (hold) return gate.future;
            if (fail) {
              return jsonResponse(envelope(null, success: false), status: 503);
            }
          }
          return jsonResponse(envelope(_payload(request)));
        },
      );
      await store.refresh();
      expect(store.data, isNotNull);
      hold = true;
      final first = store.refresh();
      final second = store.refresh();
      expect(identical(first, second), isTrue);
      expect(store.status, HomeStatus.loading);
      expect(store.data!.water!.consumedMl, 1690);
      expect(store.waterLoading, isTrue);
      gate.complete(jsonResponse(envelope(homeWaterPayload())));
      await first;
      expect(waterCalls, 2);
      hold = false;
      fail = true;
      await store.refresh();
      expect(store.status, HomeStatus.error);
      expect(store.data!.water!.consumedMl, 1690);
      expect(store.waterError, isNotNull);
      fail = false;
      await store.refresh();
      expect(store.status, HomeStatus.ready);
      expect(store.errorMessage, isNull);
    },
  );

  test('logout discards a late response before requesting sleep', () async {
    final auth = await _auth();
    final gate = Completer<http.Response>();
    var sleepCalls = 0;
    final store = buildHomeStore(
      auth,
      handler: (request) async {
        if (request.url.path.endsWith('resumo-diario')) return gate.future;
        if (request.url.path.endsWith('/sono/resumo')) sleepCalls++;
        return jsonResponse(envelope(_payload(request)));
      },
    );
    final pending = store.refresh();
    await auth.logout();
    gate.complete(jsonResponse(envelope(homeWaterPayload())));
    await pending;
    expect(store.status, HomeStatus.initial);
    expect(store.data, isNull);
    expect(sleepCalls, 0);
  });

  test(
    'a forced refresh discards a late response from its predecessor',
    () async {
      final auth = await _auth();
      final oldWater = Completer<http.Response>();
      var waterCalls = 0;
      final store = buildHomeStore(
        auth,
        handler: (request) async {
          if (request.url.path.endsWith('/agua/resumo-diario')) {
            if (++waterCalls == 1) return oldWater.future;
            return jsonResponse(envelope(homeWaterPayload(consumed: 510)));
          }
          return jsonResponse(envelope(_payload(request)));
        },
      );
      final oldLoad = store.refresh();
      await store.refresh(force: true);
      expect(store.water!.consumedMl, 510);
      oldWater.complete(jsonResponse(envelope(homeWaterPayload())));
      await oldLoad;
      expect(store.water!.consumedMl, 510);
      expect(store.isLoading, isFalse);
    },
  );

  test('identity failure does not suppress water or sleep', () async {
    final auth = await _auth();
    final store = buildHomeStore(
      auth,
      handler: (request) async => request.url.path == '/api/v1/me'
          ? jsonResponse(envelope(null, success: false), status: 503)
          : jsonResponse(envelope(_payload(request))),
    );
    await store.refresh();
    expect(store.userError, isNotNull);
    expect(store.user, isNull);
    expect(store.water!.consumedMl, 1690);
    expect(store.sleep!.totalMinutes, 405);
    expect(store.waterError, isNull);
    expect(store.sleepError, isNull);
    expect(store.isLoading, isFalse);
  });

  test('sleep failure leaves water independently available', () async {
    final auth = await _auth();
    final gate = Completer<http.Response>();
    final store = buildHomeStore(
      auth,
      handler: (request) async => request.url.path.endsWith('/sono/resumo')
          ? gate.future
          : jsonResponse(envelope(_payload(request))),
    );
    final load = store.refresh();
    await Future<void>.delayed(Duration.zero);
    expect(store.water!.consumedMl, 1690);
    expect(store.waterLoading, isFalse);
    expect(store.sleepLoading, isTrue);
    gate.complete(jsonResponse(envelope(null, success: false), status: 503));
    await load;
    expect(store.waterError, isNull);
    expect(store.sleepError, isNotNull);
    expect(store.water!.recordCount, 2);
  });

  test(
    'a new API day removes the old sleep before its replacement arrives',
    () async {
      final auth = await _auth();
      var date = '2026-10-02';
      final nextSleep = Completer<http.Response>();
      final store = buildHomeStore(
        auth,
        handler: (request) async {
          if (date == '2026-10-03' &&
              request.url.path.endsWith('/sono/resumo')) {
            return nextSleep.future;
          }
          return jsonResponse(
            envelope(
              _payload(
                request,
                water: homeWaterPayload(date: date),
                sleep: homeSleepPayload(date: date),
              ),
            ),
          );
        },
      );
      await store.refresh();
      date = '2026-10-03';
      final load = store.refresh();
      await Future<void>.delayed(Duration.zero);
      expect(store.date, DateTime.utc(2026, 10, 3));
      expect(store.water!.date, DateTime.utc(2026, 10, 3));
      expect(store.sleep, isNull);
      nextSleep.complete(jsonResponse(envelope(homeSleepPayload(date: date))));
      await load;
      expect(store.sleep!.start, DateTime.utc(2026, 10, 3));
    },
  );

  test(
    'validated food date recovers sleep when water fails and discards old water',
    () async {
      final auth = await _auth();
      var waterFails = false;
      final sleepQueries = <String>[];
      final store = buildHomeStore(
        auth,
        handler: (request) async {
          if (request.url.path.endsWith('/agua/resumo-diario') && waterFails) {
            return jsonResponse(envelope(null, success: false), status: 503);
          }
          if (request.url.path.endsWith('/sono/resumo')) {
            final date = request.url.queryParameters['inicio']!;
            sleepQueries.add(date);
            return jsonResponse(envelope(homeSleepPayload(date: date)));
          }
          return jsonResponse(envelope(_payload(request)));
        },
      );
      await store.refresh();
      waterFails = true;
      await store.refresh();
      expect(store.water!.date, DateTime.utc(2026, 10, 2));
      await store.loadSleepForDate(DateTime.utc(2026, 10, 3));
      expect(store.date, DateTime.utc(2026, 10, 3));
      expect(store.water, isNull);
      expect(store.waterError, isNotNull);
      expect(store.sleep!.start, DateTime.utc(2026, 10, 3));
      expect(store.sleepError, isNull);
      expect(sleepQueries, ['2026-10-02', '2026-10-03']);
    },
  );

  test(
    'current water day takes precedence over a conflicting fallback',
    () async {
      final auth = await _auth();
      final store = buildHomeStore(auth);
      await store.refresh();
      await store.loadSleepForDate(DateTime.utc(2030, 1, 1));
      expect(store.date, DateTime.utc(2026, 10, 2));
      expect(store.sleep!.start, store.water!.date);
    },
  );

  test('late sleep fallback cannot replace a newer business date', () async {
    final auth = await _auth();
    final oldSleep = Completer<http.Response>();
    final store = buildHomeStore(
      auth,
      handler: (request) async {
        if (request.url.path.endsWith('/agua/resumo-diario')) {
          return jsonResponse(envelope(null, success: false), status: 503);
        }
        if (request.url.path.endsWith('/sono/resumo')) {
          final date = request.url.queryParameters['inicio']!;
          if (date == '2026-10-02') return oldSleep.future;
          return jsonResponse(envelope(homeSleepPayload(date: date)));
        }
        return jsonResponse(envelope(_payload(request)));
      },
    );
    await store.refresh();
    final oldLoad = store.loadSleepForDate(DateTime.utc(2026, 10, 2));
    await store.loadSleepForDate(DateTime.utc(2026, 10, 3));
    oldSleep.complete(jsonResponse(envelope(homeSleepPayload())));
    await oldLoad;
    expect(store.date, DateTime.utc(2026, 10, 3));
    expect(store.sleep!.start, store.date);
    expect(store.sleepLoading, isFalse);
  });

  test(
    'Brasilia day rollover clears metrics even when the new water request fails',
    () async {
      final auth = await _auth();
      var instant = DateTime.utc(2026, 10, 3, 2, 59);
      var fail = false;
      final store = _withClock(auth, () => instant, (request) async {
        if (fail && request.url.path.endsWith('/agua/resumo-diario')) {
          return jsonResponse(envelope(null, success: false), status: 503);
        }
        return jsonResponse(envelope(_payload(request)));
      });
      await store.refresh();
      expect(store.water, isNotNull);
      instant = DateTime.utc(2026, 10, 3, 3, 1);
      fail = true;
      final load = store.refresh();
      expect(store.date, isNull);
      expect(store.water, isNull);
      expect(store.sleep, isNull);
      await load;
      expect(store.water, isNull);
      expect(store.sleep, isNull);
    },
  );

  test(
    'an in-flight response from before Brasilia midnight is discarded',
    () async {
      final auth = await _auth();
      var instant = DateTime.utc(2026, 10, 3, 2, 59);
      final oldWater = Completer<http.Response>();
      final store = _withClock(auth, () => instant, (request) async {
        if (request.url.path.endsWith('/agua/resumo-diario')) {
          return oldWater.future;
        }
        return jsonResponse(envelope(_payload(request)));
      });
      final load = store.refresh();
      await Future<void>.delayed(Duration.zero);
      instant = DateTime.utc(2026, 10, 3, 3, 1);
      oldWater.complete(jsonResponse(envelope(homeWaterPayload())));
      await load;
      expect(store.date, isNull);
      expect(store.water, isNull);
      expect(store.sleep, isNull);
      expect(store.waterError, isNotNull);
      expect(store.isLoading, isFalse);
    },
  );

  test(
    'missing applicable goal periods retain the metric without invented progress',
    () async {
      final auth = await _auth();
      final store = buildHomeStore(
        auth,
        handler: (request) async => jsonResponse(
          envelope(
            _payload(
              request,
              water: homeWaterPayload(
                period: homeGoalPayload(start: '2026-10-03', end: '2026-10-04'),
              ),
              sleep: homeSleepPayload(periods: []),
            ),
          ),
        ),
      );
      await store.refresh();
      expect(store.status, HomeStatus.ready);
      expect(store.water!.consumedMl, 1690);
      expect(store.water!.applicableGoalPeriod, isNull);
      expect(store.sleep!.totalMinutes, 405);
      expect(store.sleep!.applicableGoalPeriod(store.date!), isNull);
      expect(store.sleep!.goalPeriods, isEmpty);
    },
  );

  for (final lateUnauthorized in [false, true]) {
    test(
      'a late ${lateUnauthorized ? '401' : 'response'} from one account cannot affect the next account',
      () async {
        final auth = await _auth();
        final oldWater = Completer<http.Response>();
        final store = buildHomeStore(
          auth,
          handler: (request) async {
            final isSecond =
                request.headers['Authorization'] == 'Bearer second-token';
            if (!isSecond && request.url.path.endsWith('resumo-diario')) {
              return oldWater.future;
            }
            return jsonResponse(
              envelope(
                _payload(
                  request,
                  userId: isSecond ? 8 : 7,
                  water: homeWaterPayload(consumed: isSecond ? 510 : 1690),
                ),
              ),
            );
          },
        );
        final oldLoad = store.refresh();
        await auth.logout();
        await auth.login(email: 'second@test.com', password: 'secret');
        await store.refresh();
        expect(store.data!.user.id, 8);
        expect(store.data!.water!.consumedMl, 510);
        oldWater.complete(
          lateUnauthorized
              ? http.Response('', 401)
              : jsonResponse(envelope(homeWaterPayload())),
        );
        await oldLoad;
        expect(auth.status, AuthStatus.authenticated);
        expect(store.data!.user.id, 8);
        expect(store.data!.water!.consumedMl, 510);
      },
    );
  }

  for (final path in [
    '/api/v1/me',
    '/api/v1/me/prioridades',
    '/api/v1/me/registros/agua/resumo-diario',
    '/api/v1/me/registros/sono/resumo',
  ]) {
    test('401 at $path expires the session and clears Home data', () async {
      final storage = MemorySessionStorage();
      final auth = await _auth(storage: storage);
      var unauthorized = false;
      final store = buildHomeStore(
        auth,
        handler: (request) async {
          if (unauthorized && request.url.path == path) {
            return http.Response('', 401);
          }
          return jsonResponse(envelope(_payload(request)));
        },
      );
      await store.refresh();
      unauthorized = true;
      await store.refresh();
      expect(auth.status, AuthStatus.sessionExpired);
      expect(store.status, HomeStatus.initial);
      expect(store.data, isNull);
      expect(storage.value, isNull);
      expect(storage.clearCount, 1);
    });
  }

  for (final invalid in [
    'missing priorities',
    'failed envelope',
    'wrong account',
  ]) {
    test(
      '$invalid produces an error, not empty suggestions or mock data',
      () async {
        final auth = await _auth();
        final store = buildHomeStore(
          auth,
          handler: (request) async {
            if (request.url.path.endsWith('/prioridades')) {
              if (invalid == 'missing priorities') {
                return jsonResponse(envelope({}));
              }
              if (invalid == 'failed envelope') {
                return jsonResponse(envelope({'tipos': []}, success: false));
              }
            }
            return jsonResponse(
              envelope(
                _payload(request, userId: invalid == 'wrong account' ? 99 : 7),
              ),
            );
          },
        );
        await store.refresh();
        expect(store.status, HomeStatus.error);
        expect(store.data, isNull);
        expect(auth.status, AuthStatus.authenticated);
      },
    );
  }
}
