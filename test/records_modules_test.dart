import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/features/records/models/record_models.dart';
import 'package:movemind/features/water/models/water_record.dart';
import 'meal_real_test_helpers.dart';
import 'profile_test_helpers.dart';
import 'records_test_helpers.dart';
import 'records_widget_helpers.dart';
import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final today = DateTime.utc(2026, 10, 2);
  final yesterday = DateTime.utc(2026, 10, 1);

  test(
    'Home review and each remembered module own their filters and scroll',
    () async {
      final auth = await buildProfileAuth();
      final api = RecordTestApi();
      final store = buildRecordsStore(auth, handler: api.handle);
      await store.setRange(
        RecordHabit.water,
        RecordRange.days(today, 7),
        rollingDays: 7,
      );
      store.feed(RecordHabit.water).scrollOffset = 327;
      await store.setRange(
        RecordHabit.sleep,
        RecordRange.days(today, 30),
        rollingDays: 30,
      );
      final review = store.openReview(RecordHabit.water, yesterday);
      await store.ensureLoaded(RecordHabit.water, view: review);
      await store.setRange(
        RecordHabit.water,
        RecordRange.days(yesterday, 30),
        view: review,
      );
      expect(
        store.feed(RecordHabit.water).range.start,
        DateTime.utc(2026, 9, 26),
      );
      expect(store.feed(RecordHabit.water).scrollOffset, 327);
      expect(
        store.feed(RecordHabit.sleep).range.start,
        DateTime.utc(2026, 9, 3),
      );
      store.closeReview(RecordHabit.water, review);
      expect(store.feed(RecordHabit.water).rollingDays, 7);
    },
  );

  test(
    'historical daily summaries never replace the global editor summary',
    () async {
      final auth = await buildProfileAuth();
      final api = RecordTestApi();
      final store = buildRecordsStore(auth, handler: api.handle);
      await store.loadWaterSummary();
      final homeSnapshot = store.waterSummary;
      final view = store.openReview(RecordHabit.water, yesterday);
      expect(await store.loadDaySummary(RecordHabit.water, view: view), isTrue);
      expect(view.water?.date, yesterday);
      expect(identical(store.waterSummary, homeSnapshot), isTrue);
      expect(store.waterSummary?.date, today);
      final before = api.reads.length;
      await store.setRange(
        RecordHabit.water,
        RecordRange.days(today, 7),
        view: view,
      );
      await store.loadDaySummary(RecordHabit.water, view: view);
      expect(view.water, isNull);
      expect(view.dayLoading, isFalse);
      expect(api.reads.length, before + 1); // Only the list; no daily GET.
    },
  );

  test('all multi-day modules omit summary reads and use API totals', () async {
    final auth = await buildProfileAuth();
    final api = RecordTestApi();
    final meals = FakeNutritionService();
    final store = buildRecordsStore(auth, handler: api.handle, meals: meals);
    for (final habit in RecordHabit.values) {
      await store.setRange(habit, RecordRange.days(today, 30), rollingDays: 30);
      expect(await store.loadDaySummary(habit), isTrue);
      final view = store.feed(habit);
      expect(view.water, isNull);
      expect(view.sleep, isNull);
      expect(view.nutrition, isNull);
    }
    expect(api.reads.any((r) => r.url.path.contains('resumo')), isFalse);
    expect(meals.summaries, 0);
    expect(store.feed(RecordHabit.sleep).totalItems, 1);
  });

  test(
    'a replaced day and a closed review discard their delayed summaries',
    () async {
      final auth = await buildProfileAuth();
      final gate = Completer<void>();
      final store = buildRecordsStore(
        auth,
        handler: (request) async {
          final day = request.url.queryParameters['data'];
          if (day == '2026-10-01') await gate.future;
          return jsonResponse(
            envelope(homeWaterPayload(date: day ?? '2026-10-02')),
          );
        },
      );
      final view = store.openReview(RecordHabit.water, yesterday);
      final old = store.loadDaySummary(RecordHabit.water, view: view);
      store.closeReview(RecordHabit.water, view);
      final current = store.openReview(RecordHabit.water, today);
      await store.loadDaySummary(RecordHabit.water, view: current);
      gate.complete();
      expect(await old, isFalse);
      expect(view.water, isNull);
      expect(current.water?.date, today);
    },
  );

  test(
    'wrong day summary is rejected without making absence or progress up',
    () async {
      final auth = await buildProfileAuth();
      final store = buildRecordsStore(
        auth,
        handler: (_) async =>
            jsonResponse(envelope(homeWaterPayload(date: '2026-10-02'))),
      );
      final view = store.openReview(RecordHabit.water, yesterday);
      expect(
        await store.loadDaySummary(RecordHabit.water, view: view),
        isFalse,
      );
      expect(view.water, isNull);
      expect(view.dayError, isNotNull);
    },
  );

  test(
    'confirmed writes refresh remembered and nested day scopes once',
    () async {
      final auth = await buildProfileAuth();
      final api = RecordTestApi();
      var homeReads = 0;
      final store = buildRecordsStore(
        auth,
        handler: api.handle,
        refreshHome: () async {
          homeReads++;
          return true;
        },
      );
      final first = store.openReview(RecordHabit.water, today);
      final nested = store.openReview(RecordHabit.water, today);
      await Future.wait([
        store.ensureLoaded(RecordHabit.water),
        store.ensureLoaded(RecordHabit.water, view: first),
        store.ensureLoaded(RecordHabit.water, view: nested),
        store.loadDaySummary(RecordHabit.water, view: first),
      ]);
      final result = await store.saveWater(WaterDraft(volumeMl: 250));
      expect(result.confirmed, isTrue);
      expect(api.writes, hasLength(1));
      for (final view in [store.feed(RecordHabit.water), first, nested]) {
        expect(view.items.map((item) => item.id), contains(result.record!.id));
        expect(view.dirty, isFalse);
      }
      expect(homeReads, 1);
      expect(first.dayError, isNull);
    },
  );

  test('rolling filters follow a new day, fixed Home queries do not', () async {
    final auth = await buildProfileAuth();
    final api = RecordTestApi();
    var now = today;
    final store = buildRecordsStore(
      auth,
      handler: api.handle,
      clock: () => now,
    );
    await store.setRange(
      RecordHabit.water,
      RecordRange.days(today, 7),
      rollingDays: 7,
    );
    final view = store.openReview(RecordHabit.water, today);
    now = today.add(const Duration(days: 1));
    await store.ensureLoaded(RecordHabit.water);
    await store.ensureLoaded(RecordHabit.water, view: view);
    expect(store.feed(RecordHabit.water).range.end, now);
    expect(
      store.feed(RecordHabit.water).range.start,
      DateTime.utc(2026, 9, 27),
    );
    expect(view.range.start, today);
    expect(view.range.end, today);
  });

  test(
    'session change clears module preferences and rejects a late read',
    () async {
      final auth = await buildProfileAuth();
      final gate = Completer<void>();
      final store = buildRecordsStore(
        auth,
        handler: (_) async {
          await gate.future;
          return jsonResponse(
            envelope(recordPagePayload([waterRecordPayload()])),
          );
        },
      );
      final view = store.openReview(RecordHabit.water, today);
      final old = store.ensureLoaded(RecordHabit.water, view: view);
      store.feed(RecordHabit.water).scrollOffset = 400;
      await auth.logout();
      gate.complete();
      expect(await old, isFalse);
      expect(view.items, isEmpty);
      expect(store.feed(RecordHabit.water).scrollOffset, 0);
      expect(store.feed(RecordHabit.water).items, isEmpty);
    },
  );
}
