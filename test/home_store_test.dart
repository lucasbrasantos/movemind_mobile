import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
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

void main() {
  test(
    'water priority loads only its visible summary with authenticated GETs',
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
      expect(store.data!.priorities.visibleHabits, [HomeHabit.water]);
      expect(store.data!.water!.consumedMl, 1690);
      expect(store.data!.sleep, isNull);
      expect(requests, hasLength(3));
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
    'sleep-only priority hides water and uses the date chosen by the API',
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
      expect(store.data!.water, isNull);
      expect(store.data!.sleep!.totalMinutes, 405);
      final query = requests.last.url.queryParameters;
      expect(query, {'inicio': date, 'fim': date});
      expect(store.data!.date, DateTime(2030, 1, 17));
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
    'concurrent refreshes share a request and retry removes old values',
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
      expect(store.data, isNull);
      gate.complete(jsonResponse(envelope(homeWaterPayload())));
      await first;
      expect(waterCalls, 2);
      hold = false;
      fail = true;
      await store.refresh();
      expect(store.status, HomeStatus.error);
      expect(store.data, isNull);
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
    'invalid period',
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
                _payload(
                  request,
                  userId: invalid == 'wrong account' ? 99 : 7,
                  water: invalid == 'invalid period'
                      ? homeWaterPayload(
                          period: homeGoalPayload(
                            start: '2026-10-03',
                            end: '2026-10-04',
                          ),
                        )
                      : null,
                ),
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
