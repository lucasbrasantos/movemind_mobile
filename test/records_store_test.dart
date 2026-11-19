import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/features/records/models/record_models.dart';
import 'package:movemind/features/sleep/models/sleep_record.dart';
import 'package:movemind/features/water/models/water_record.dart';

import 'profile_test_helpers.dart';
import 'records_test_helpers.dart';
import 'test_helpers.dart';

void main() {
  test(
    'civil timestamps preserve tick precision and ignore device-DST boundaries',
    () {
      final record = WaterRecord.fromJson(
        waterRecordPayload(date: '2026-10-02T10:30:00.1234567'),
      );
      expect(
        WaterDraft.edit(record).toJson()['dataHoraRegistro'],
        '2026-10-02T10:30:00.1234567',
      );
      final sleep = SleepDraft.edit(
        SleepRecord.fromJson({
          ...sleepRecordPayload(),
          'inicioSono': '2026-03-08T01:30:00',
          'fimSono': '2026-03-08T03:30:00',
        }),
      );
      expect(sleep.start!.isUtc, isTrue);
      expect(sleep.estimate!.inMinutes, 120);
      expect(sleep.toJson()['inicioSono'], '2026-03-08T01:30:00');
    },
  );
  test(
    'drafts preserve civil dates, origin and optional notes, Now omits timestamp',
    () {
      final record = WaterRecord.fromJson(
        waterRecordPayload(origin: 4, notes: 'original'),
      );
      expect(WaterDraft.edit(record).toJson(), {
        'volumeMl': 350,
        'dataHoraRegistro': '2026-10-02T10:30:00',
        'origemRegistro': 4,
        'observacoes': 'original',
      });
      expect(
        WaterDraft(volumeMl: 350).toJson().containsKey('dataHoraRegistro'),
        isFalse,
      );
      expect(WaterDraft(volumeMl: 0).validate(), isNotNull);
      expect(WaterDraft(volumeMl: 2147483648).validate(), isNotNull);
      expect(WaterDraft(volumeMl: 1000000).validate(), isNull);
      final sleep = SleepDraft.edit(SleepRecord.fromJson(sleepRecordPayload()));
      expect(sleep.estimate!.inMinutes, 420);
      expect(sleep.quality, isNull);
      expect(sleep.toJson()['qualidadeSono'], isNull);
      sleep.end = sleep.start;
      expect(sleep.validate(), isNotNull);
      expect(
        () => WaterRecord.fromJson(
          waterRecordPayload(date: '2026-10-02T10:30:00Z'),
        ),
        throwsA(isA<Exception>()),
      );
    },
  );

  test(
    'GET uses inclusive range and pagination, lazy loads are deduplicated',
    () async {
      final auth = await buildProfileAuth();
      final gate = Completer<void>();
      var reads = 0;
      final store = buildRecordsStore(
        auth,
        handler: (request) async {
          reads++;
          expect(
            request.url.queryParameters,
            containsPair('inicio', '2026-10-02'),
          );
          expect(
            request.url.queryParameters,
            containsPair('fim', '2026-10-02'),
          );
          await gate.future;
          return jsonResponse(
            envelope(recordPagePayload([waterRecordPayload()])),
          );
        },
      );
      expect(reads, 0);
      final first = store.ensureLoaded(RecordHabit.water);
      expect(identical(first, store.ensureLoaded(RecordHabit.water)), isTrue);
      gate.complete();
      expect(await first, isTrue);
      expect(store.feed(RecordHabit.water).items.single.id, 1);
      await store.ensureLoaded(RecordHabit.water);
      expect(reads, 1);
    },
  );

  test(
    'page failure retains records, retry requests the same next page',
    () async {
      final auth = await buildProfileAuth();
      var fail = true;
      final store = buildRecordsStore(
        auth,
        handler: (request) async {
          final page = int.parse(request.url.queryParameters['pagina']!);
          if (page == 2 && fail) return jsonResponse({}, status: 503);
          return jsonResponse(
            envelope(
              recordPagePayload(
                [waterRecordPayload(id: page)],
                page: page,
                size: 1,
                total: 2,
              ),
            ),
          );
        },
      );
      await store.ensureLoaded(RecordHabit.water);
      expect(await store.loadMore(RecordHabit.water), isFalse);
      expect(store.feed(RecordHabit.water).items.single.id, 1);
      fail = false;
      expect(await store.loadMore(RecordHabit.water), isTrue);
      expect(store.feed(RecordHabit.water).items.map((item) => item.id), [
        1,
        2,
      ]);
    },
  );

  test('changing filters discards the previous pending response', () async {
    final auth = await buildProfileAuth();
    final gate = Completer<void>();
    final store = buildRecordsStore(
      auth,
      handler: (request) async {
        if (request.url.queryParameters['inicio'] == '2026-10-02') {
          await gate.future;
          return jsonResponse(
            envelope(recordPagePayload([waterRecordPayload()])),
          );
        }
        return jsonResponse(envelope(recordPagePayload([])));
      },
    );
    final old = store.refresh(RecordHabit.water);
    await store.setRange(
      RecordHabit.water,
      RecordRange.days(DateTime(2026, 10, 2), 7),
    );
    gate.complete();
    await old;
    expect(store.feed(RecordHabit.water).items, isEmpty);
    expect(
      store.feed(RecordHabit.water).range.start,
      DateTime.utc(2026, 9, 26),
    );
  });

  test(
    'single POST, confirmed write and failed refresh retry only GET',
    () async {
      final auth = await buildProfileAuth();
      var posts = 0, gets = 0;
      var fail = false;
      final gate = Completer<void>();
      final store = buildRecordsStore(
        auth,
        refreshHome: () async => !fail,
        handler: (request) async {
          if (request.method == 'POST') {
            posts++;
            expect(
              jsonDecode(request.body),
              isNot(contains('dataHoraRegistro')),
            );
            await gate.future;
            fail = true;
            return jsonResponse(
              envelope(waterRecordPayload(id: 9)),
              status: 201,
            );
          }
          gets++;
          return fail
              ? jsonResponse({}, status: 503)
              : jsonResponse(envelope(recordPagePayload([])));
        },
      );
      await store.ensureLoaded(RecordHabit.water);
      final writing = store.saveWater(WaterDraft(volumeMl: 350));
      expect(
        (await store.saveWater(WaterDraft(volumeMl: 350))).confirmed,
        isFalse,
      );
      gate.complete();
      final result = await writing;
      expect(result.confirmed, isTrue);
      expect(result.record!.id, 9);
      expect(result.refreshPending, isTrue);
      expect(store.refreshWarning, isNotNull);
      fail = false;
      expect(await store.retryUpdates(), isTrue);
      expect(store.refreshWarning, isNull);
      expect(posts, 1);
      expect(gets, 3);
    },
  );

  test(
    'timed out POST is unconfirmed and never automatically repeated',
    () async {
      final auth = await buildProfileAuth();
      var posts = 0;
      final gate = Completer<void>();
      final store = buildRecordsStore(
        auth,
        timeout: const Duration(milliseconds: 20),
        handler: (request) async {
          posts++;
          await gate.future;
          return jsonResponse(envelope(waterRecordPayload()), status: 201);
        },
      );
      final result = await store.saveWater(WaterDraft(volumeMl: 350));
      expect(result.confirmed, isFalse);
      expect(result.uncertain, isTrue);
      expect(result.error, contains('histórico'));
      expect(posts, 1);
      gate.complete();
    },
  );

  test(
    '204 delete removes the returned id and keeps write confirmation on Home failure',
    () async {
      final auth = await buildProfileAuth();
      final store = buildRecordsStore(
        auth,
        refreshHome: () async => false,
        handler: (request) async {
          expect(request.method, 'DELETE');
          expect(request.url.path, '/api/v1/me/registros/agua/73');
          return jsonResponse(null, status: 204);
        },
      );
      final result = await store.delete(
        WaterRecord.fromJson(waterRecordPayload(id: 73)),
      );
      expect(result.confirmed, isTrue);
      expect(result.refreshPending, isTrue);
    },
  );

  test(
    'logout during POST discards the late result and does not refresh another session',
    () async {
      final auth = await buildProfileAuth();
      final gate = Completer<void>();
      var refreshes = 0;
      final store = buildRecordsStore(
        auth,
        refreshHome: () async {
          refreshes++;
          return true;
        },
        handler: (request) async {
          await gate.future;
          return jsonResponse(envelope(waterRecordPayload()), status: 201);
        },
      );
      final pending = store.saveWater(WaterDraft(volumeMl: 350));
      await auth.logout();
      gate.complete();
      expect((await pending).confirmed, isFalse);
      expect(refreshes, 0);
      expect(store.feed(RecordHabit.water).items, isEmpty);
    },
  );

  test(
    'PUT preserves notes and origin, server duration is authoritative',
    () async {
      final auth = await buildProfileAuth();
      final store = buildRecordsStore(
        auth,
        handler: (request) async {
          expect(request.method, 'PUT');
          expect(request.url.path, endsWith('/2'));
          final input = jsonDecode(request.body) as Map<String, dynamic>;
          expect(input['origemRegistro'], 4);
          expect(input['observacoes'], 'original');
          return jsonResponse(
            envelope({
              ...sleepRecordPayload(),
              ...input,
              'duracaoMinutos': 421,
            }),
          );
        },
      );
      final draft = SleepDraft.edit(
        SleepRecord.fromJson({
          ...sleepRecordPayload(),
          'origemRegistro': 4,
          'observacoes': 'original',
        }),
      );
      draft.quality = 5;
      final result = await store.saveSleep(draft, id: 2);
      expect(result.confirmed, isTrue);
      expect(result.record!.durationMinutes, 421);
    },
  );
}
