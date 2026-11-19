import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/data/meal_service.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/providers/meal_store.dart';

import 'meal_real_test_helpers.dart';
import 'meals_test_helpers.dart';
import 'profile_test_helpers.dart';
import 'test_helpers.dart';

Json _summary({String day = '2026-10-22', int count = 1}) => {
  'data': day,
  'quantidadeRegistros': count,
  'totais': [
    {
      'codigo': 'ENERGIA_KCAL',
      'nome': 'Energia',
      'unidade': 'kcal',
      'quantidade': count == 0 ? null : 380,
      'completo': count > 0,
      'possuiTrace': false,
    },
    {
      'codigo': 'PROTEINAS_G',
      'nome': 'Proteínas',
      'unidade': 'g',
      'quantidade': null,
      'completo': false,
      'possuiTrace': true,
    },
  ],
  'totaisCompletos': false,
  'possuiEstimativas': true,
};

class _SummaryRig {
  _SummaryRig(this.auth) {
    service = MealService(
      ApiClient(
        baseUrl: 'https://test.local',
        timeout: const Duration(seconds: 5),
        tokenProvider: () => auth.token,
        onUnauthorized: auth.handleUnauthorized,
        httpClient: MockClient((request) async {
          requests.add(request);
          return handler(request);
        }),
      ),
      uploadTimeout: const Duration(seconds: 90),
    );
    store = MealStore(
      service: service,
      auth: auth,
      storage: MemoryMealStorage(),
      picker: TestMealPicker(),
      normalizer: TestMealNormalizer(),
      clock: () => now,
    );
  }

  final AuthStore auth;
  final requests = <http.Request>[];
  DateTime now = DateTime.utc(2026, 10, 22, 12);
  Future<http.Response> Function(http.Request) handler = (_) async =>
      jsonResponse(envelope(_summary()));
  late final MealService service;
  late final MealStore store;

  static Future<_SummaryRig> create() async {
    final rig = _SummaryRig(await buildProfileAuth());
    addTearDown(rig.store.dispose);
    return rig;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final today = DateTime.utc(2026, 10, 22);
  final tomorrow = DateTime.utc(2026, 10, 23);

  test(
    'default summary uses the server civil day without a date query',
    () async {
      final rig = await _SummaryRig.create();
      await rig.store.loadSummary();
      expect(rig.requests.single.url.queryParameters, isEmpty);
      expect(rig.store.summaryDate, today);
      expect(rig.store.dailySummary?['quantidadeRegistros'], 1);
      expect(rig.store.summaryError, isNull);
    },
  );

  test(
    'explicit summary sends civil components without timezone conversion',
    () async {
      final rig = await _SummaryRig.create();
      await rig.store.loadSummary(date: DateTime(2026, 10, 22, 23, 59));
      expect(rig.requests.single.url.queryParameters, {'data': '2026-10-22'});
      expect(rig.store.summaryDate, today);
    },
  );

  test(
    'same-day refresh retains its snapshot and identifies read failure',
    () async {
      final rig = await _SummaryRig.create();
      await rig.store.loadSummary(date: today);
      final gate = Completer<http.Response>();
      rig.handler = (_) => gate.future;
      final pending = rig.store.loadSummary(force: true, date: today);
      expect(rig.store.summaryUpdating, isTrue);
      expect(rig.store.dailySummary?['quantidadeRegistros'], 1);
      gate.complete(jsonResponse(envelope(null, success: false), status: 503));
      await pending;
      expect(rig.store.summaryLoading, isFalse);
      expect(rig.store.summaryUpdating, isFalse);
      expect(rig.store.summaryDate, today);
      expect(rig.store.dailySummary?['quantidadeRegistros'], 1);
      expect(rig.store.summaryError, isNotNull);
    },
  );

  test(
    'switching day clears the snapshot before the response arrives',
    () async {
      final rig = await _SummaryRig.create();
      await rig.store.loadSummary(date: today);
      final gate = Completer<http.Response>();
      rig.handler = (_) => gate.future;
      final pending = rig.store.loadSummary(date: tomorrow);
      expect(rig.store.summaryDate, isNull);
      expect(rig.store.dailySummary, isNull);
      expect(rig.store.summaryUpdating, isFalse);
      gate.complete(
        jsonResponse(envelope(_summary(day: '2026-10-23', count: 0))),
      );
      await pending;
      expect(rig.store.summaryDate, tomorrow);
      expect(rig.store.dailySummary?['quantidadeRegistros'], 0);
    },
  );

  test(
    'server-default refresh keeps its validated date until the server changes it',
    () async {
      final rig = await _SummaryRig.create();
      await rig.store.loadSummary(date: today);
      final gate = Completer<http.Response>();
      rig.handler = (_) => gate.future;
      final pending = rig.store.loadSummary(force: true);
      expect(rig.store.summaryDate, today);
      expect(rig.store.dailySummary?['quantidadeRegistros'], 1);
      expect(rig.store.summaryUpdating, isTrue);
      gate.complete(jsonResponse(envelope(_summary(day: '2026-10-23'))));
      await pending;
      expect(rig.store.summaryDate, tomorrow);
    },
  );

  test('response for a different requested day is rejected', () async {
    final rig = await _SummaryRig.create();
    await rig.store.loadSummary(date: tomorrow);
    expect(rig.store.dailySummary, isNull);
    expect(rig.store.summaryDate, isNull);
    expect(rig.store.summaryError, isNotNull);
  });

  test(
    'forced refresh rejects the older response even for the same day',
    () async {
      final rig = await _SummaryRig.create();
      final old = Completer<http.Response>();
      rig.handler = (_) => old.future;
      final first = rig.store.loadSummary(date: today);
      await Future<void>.delayed(Duration.zero);
      rig.handler = (_) async => jsonResponse(envelope(_summary(count: 2)));
      await rig.store.loadSummary(force: true, date: today);
      old.complete(jsonResponse(envelope(_summary(count: 1))));
      await first;
      expect(rig.store.dailySummary?['quantidadeRegistros'], 2);
    },
  );

  test('in-flight requests coalesce only for the same requested day', () async {
    final rig = await _SummaryRig.create();
    final old = Completer<http.Response>();
    rig.handler = (_) => old.future;
    final first = rig.store.loadSummary(date: today);
    final duplicate = rig.store.loadSummary(date: today);
    await Future<void>.delayed(Duration.zero);
    expect(rig.requests, hasLength(1));
    rig.handler = (_) async =>
        jsonResponse(envelope(_summary(day: '2026-10-23')));
    await rig.store.loadSummary(date: tomorrow);
    old.complete(jsonResponse(envelope(_summary())));
    await Future.wait([first, duplicate]);
    expect(rig.requests, hasLength(2));
    expect(rig.store.summaryDate, tomorrow);
  });

  test('logout and another account reject an old summary response', () async {
    final rig = await _SummaryRig.create();
    final old = Completer<http.Response>();
    rig.handler = (_) => old.future;
    final first = rig.store.loadSummary(date: today);
    await Future<void>.delayed(Duration.zero);
    await rig.auth.logout();
    await rig.auth.login(email: 'another@example.test', password: 'Test123!');
    rig.handler = (_) async => jsonResponse(envelope(_summary(count: 2)));
    await rig.store.loadSummary(date: today);
    old.complete(jsonResponse(envelope(_summary(count: 1))));
    await first;
    expect(rig.store.dailySummary?['quantidadeRegistros'], 2);
    expect(rig.store.summaryDate, today);
  });

  test(
    '401 removes summary and does not publish after session expiration',
    () async {
      final rig = await _SummaryRig.create();
      await rig.store.loadSummary(date: today);
      rig.handler = (_) async =>
          jsonResponse(envelope(null, success: false), status: 401);
      await rig.store.loadSummary(force: true, date: today);
      expect(rig.auth.isAuthenticated, isFalse);
      expect(rig.store.dailySummary, isNull);
      expect(rig.store.summaryDate, isNull);
      expect(rig.store.summaryLoading, isFalse);
    },
  );

  test('draft discard does not strand an independent summary read', () async {
    final rig = await _SummaryRig.create();
    await rig.store.beginManual();
    final gate = Completer<http.Response>();
    rig.handler = (_) => gate.future;
    final pending = rig.store.loadSummary(date: today);
    await rig.store.discard();
    gate.complete(jsonResponse(envelope(_summary())));
    await pending;
    expect(rig.store.summaryLoading, isFalse);
    expect(rig.store.summaryDate, today);
  });

  test('partial, estimated, zero and absent values are preserved', () async {
    final rig = await _SummaryRig.create();
    final payload = _summary();
    mealObjects(payload['totais']).first['quantidade'] = 0;
    rig.handler = (_) async => jsonResponse(envelope(payload));
    await rig.store.loadSummary(date: today);
    expect(rig.store.summaryError, isNull);
    expect(rig.store.dailySummary?['totaisCompletos'], isFalse);
    expect(rig.store.dailySummary?['possuiEstimativas'], isTrue);
    final totals = mealObjects(rig.store.dailySummary?['totais']);
    expect(totals.first['quantidade'], 0);
    expect(totals.last['quantidade'], isNull);
    expect(totals.last['possuiTrace'], isTrue);
  });

  test('midnight clears yesterday before a default refresh starts', () async {
    final rig = await _SummaryRig.create();
    rig.now = DateTime.utc(2026, 10, 23, 2, 59, 59);
    await rig.store.loadSummary(date: today);
    final gate = Completer<http.Response>();
    rig.handler = (_) => gate.future;
    rig.now = DateTime.utc(2026, 10, 23, 3);
    final pending = rig.store.loadSummary(force: true);
    expect(rig.store.dailySummary, isNull);
    expect(rig.store.summaryDate, isNull);
    expect(rig.store.summaryLoading, isTrue);
    gate.complete(jsonResponse(envelope(_summary(day: '2026-10-23'))));
    await pending;
    expect(rig.store.summaryDate, tomorrow);
  });

  test('a response crossing midnight cannot restore yesterday', () async {
    final rig = await _SummaryRig.create();
    rig.now = DateTime.utc(2026, 10, 23, 2, 59, 59);
    final gate = Completer<http.Response>();
    rig.handler = (_) => gate.future;
    final pending = rig.store.loadSummary(date: today);
    rig.now = DateTime.utc(2026, 10, 23, 3);
    gate.complete(jsonResponse(envelope(_summary())));
    await pending;
    expect(rig.store.dailySummary, isNull);
    expect(rig.store.summaryDate, isNull);
    expect(rig.store.summaryLoading, isFalse);
    expect(rig.store.summaryError, contains('O dia mudou'));
  });

  test(
    'a failed refresh after midnight never exposes the previous snapshot',
    () async {
      final rig = await _SummaryRig.create();
      rig.now = DateTime.utc(2026, 10, 23, 2, 59, 59);
      await rig.store.loadSummary(date: today);
      rig.now = DateTime.utc(2026, 10, 23, 3);
      rig.handler = (_) async =>
          jsonResponse(envelope(null, success: false), status: 503);
      await rig.store.loadSummary(force: true);
      expect(rig.store.dailySummary, isNull);
      expect(rig.store.summaryDate, isNull);
      expect(rig.store.summaryLoading, isFalse);
      expect(rig.store.summaryError, isNotNull);
    },
  );

  test(
    'a pre-midnight response does not clear an accepted new-day response',
    () async {
      final rig = await _SummaryRig.create();
      rig.now = DateTime.utc(2026, 10, 23, 2, 59, 59);
      final gate = Completer<http.Response>();
      rig.handler = (_) => gate.future;
      final old = rig.store.loadSummary(date: today);
      await Future<void>.delayed(Duration.zero);
      rig.now = DateTime.utc(2026, 10, 23, 3);
      rig.handler = (_) async =>
          jsonResponse(envelope(_summary(day: '2026-10-23')));
      await rig.store.loadSummary(force: true, date: tomorrow);
      gate.complete(jsonResponse(envelope(_summary())));
      await old;
      expect(rig.store.summaryDate, tomorrow);
      expect(rig.store.dailySummary?['data'], '2026-10-23');
      expect(rig.store.summaryError, isNull);
    },
  );

  final malformed = <String, void Function(Json)>{
    'overflow civil day': (v) => v['data'] = '2026-02-30',
    'timestamp instead of civil day': (v) => v['data'] = '2026-10-22T00:00:00Z',
    'year zero': (v) => v['data'] = '0000-10-22',
    'negative count': (v) => v['quantidadeRegistros'] = -1,
    'fractional count': (v) => v['quantidadeRegistros'] = 1.5,
    'missing total list': (v) => v.remove('totais'),
    'invalid partial flag': (v) => v['totaisCompletos'] = 'true',
    'invalid estimate flag': (v) => v['possuiEstimativas'] = null,
    'invalid unit': (v) => mealObjects(v['totais']).first['unidade'] = 'g',
    'negative total': (v) => mealObjects(v['totais']).first['quantidade'] = -1,
    'string total': (v) => mealObjects(v['totais']).first['quantidade'] = '380',
    'duplicate code': (v) =>
        (v['totais'] as List).add(mealObjects(v['totais']).first),
  };
  for (final entry in malformed.entries) {
    test('malformed summary rejects ${entry.key}', () async {
      final rig = await _SummaryRig.create();
      final payload = _summary();
      entry.value(payload);
      rig.handler = (_) async => jsonResponse(envelope(payload));
      await rig.store.loadSummary(date: today);
      expect(rig.store.dailySummary, isNull);
      expect(rig.store.summaryDate, isNull);
      expect(rig.store.summaryError, isNotNull);
      expect(rig.store.summaryLoading, isFalse);
    });
  }
}
