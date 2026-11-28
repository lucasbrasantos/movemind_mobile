import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/features/records/models/record_models.dart';
import 'package:movemind/features/records/models/record_review_request.dart';
import 'package:movemind/features/records/pages/records_page.dart';
import 'package:movemind/features/water/pages/water_editor_page.dart';

import 'records_test_helpers.dart';
import 'records_widget_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRecordFonts);
  testWidgets(
    'a custom range equal to Today remains fixed and selected as Custom',
    (tester) async {
      final store = await pumpRecordWidget(
        tester,
        const RecordsPage(),
        editor: false,
      );
      await tapRecord(tester, find.byKey(const Key('records.filter.custom')));
      expect(find.byType(DateRangePickerDialog), findsOneWidget);
      await tapRecord(tester, find.text('Aplicar'));
      expect(store.feed(RecordHabit.water).rollingDays, isNull);
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const Key('records.filter.custom')))
            .selected,
        isTrue,
      );
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const Key('records.filter.today')))
            .selected,
        isFalse,
      );
    },
  );
  testWidgets(
    'filters use both inclusive dates and sleep groups by start date',
    (tester) async {
      final api = RecordTestApi();
      await pumpRecordWidget(
        tester,
        const RecordsPage(),
        editor: false,
        api: api,
      );
      expect(find.text('350 mL'), findsOneWidget);
      await tapRecord(tester, find.byKey(const Key('records.filter.week')));
      expect(api.reads.last.url.queryParameters['inicio'], '2026-09-26');
      expect(api.reads.last.url.queryParameters['fim'], '2026-10-02');
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpRecordWidget(
        tester,
        const RecordsPage(initialHabit: RecordHabit.sleep),
        editor: false,
        api: api,
      );
      await tapRecord(tester, find.byKey(const Key('records.filter.week')));
      expect(api.reads.last.url.queryParameters['porFimSono'], isNull);
      expect(find.text('01/10/2026'), findsOneWidget);
      expect(find.text('Dormiu: 01/10/2026 · 23:00'), findsOneWidget);
      expect(find.text('Acordou: 02/10/2026 · 06:00'), findsOneWidget);
      expect(find.text('7 h 0 min'), findsOneWidget);
    },
  );
  testWidgets(
    'Home sleep review shows and groups overnight sleep on wake date',
    (tester) async {
      final api = RecordTestApi();
      final date = DateTime.utc(2026, 10, 2);
      final store = await pumpRecordWidget(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.sleepRecords,
              arguments: RecordReviewRequest(
                RecordHabit.sleep,
                date,
                byWakeDate: true,
              ),
            ),
            child: const Text('Ver sono da Home'),
          ),
        ),
        api: api,
        editor: false,
      );
      await tapRecord(tester, find.text('Ver sono da Home'));

      expect(api.reads, hasLength(2));
      for (final read in api.reads) {
        expect(read.url.queryParameters, containsPair('porFimSono', 'true'));
      }
      final list = api.reads.singleWhere(
        (read) => read.url.path.endsWith('/sono'),
      );
      expect(list.url.queryParameters['ordenarPor'], 'fimSono');
      expect(find.text('1 registro com despertar no dia'), findsOneWidget);
      expect(find.text('02/10/2026'), findsOneWidget);
      expect(find.text('01/10/2026'), findsNothing);
      expect(find.text('Dormiu: 01/10/2026 · 23:00'), findsOneWidget);
      expect(find.text('Acordou: 02/10/2026 · 06:00'), findsOneWidget);
      expect(store.feed(RecordHabit.sleep).items, isEmpty);
    },
  );
  testWidgets('empty and failed list offer retry without writes', (
    tester,
  ) async {
    final api = RecordTestApi()
      ..water = []
      ..failRead = true;
    await pumpRecordWidget(
      tester,
      const RecordsPage(),
      editor: false,
      api: api,
    );
    expect(find.text('Tentar novamente'), findsNWidgets(2));
    api.failRead = false;
    await tapRecord(
      tester,
      find.widgetWithText(OutlinedButton, 'Tentar novamente'),
    );
    expect(find.text('Nenhum registro neste período.'), findsOneWidget);
    expect(api.writes, isEmpty);
  });
  testWidgets(
    'delete confirmation identifies the item and only deletes after confirmation',
    (tester) async {
      final api = RecordTestApi();
      await pumpRecordWidget(
        tester,
        const RecordsPage(),
        editor: false,
        api: api,
      );
      final menu = find.byKey(const Key('records.menu.water.1'));
      expect(tester.getSize(menu).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(menu).height, greaterThanOrEqualTo(48));
      await tapRecord(tester, menu);
      await tapRecord(tester, find.text('Excluir'));
      expect(
        find.textContaining('350 mL em 02/10/2026 às 10:30'),
        findsOneWidget,
      );
      expect(api.writes, isEmpty);
      await tapRecord(tester, find.text('Cancelar'));
      expect(find.text('350 mL'), findsOneWidget);
      await tapRecord(tester, menu);
      await tapRecord(tester, find.text('Excluir'));
      await tapRecord(tester, find.text('Excluir'));
      expect(api.writes.single.method, 'DELETE');
      expect(api.writes.single.url.path, endsWith('/agua/1'));
      expect(find.text('Nenhum registro neste período.'), findsOneWidget);
    },
  );
  testWidgets(
    'edit opens real record and sends PUT, returning to the same history filter',
    (tester) async {
      final api = RecordTestApi();
      final store = await pumpRecordWidget(
        tester,
        const RecordsPage(),
        editor: false,
        api: api,
      );
      await tapRecord(tester, find.byKey(const Key('records.filter.week')));
      final start = store.feed(RecordHabit.water).range.start;
      await tapRecord(tester, find.byKey(const Key('records.menu.water.1')));
      await tapRecord(tester, find.text('Editar'));
      expect(find.byType(WaterEditorPage), findsOneWidget);
      expect(api.writes, isEmpty);
      await tester.enterText(find.byKey(const Key('water.volume')), '500');
      await tapRecord(tester, find.byKey(const Key('water.editor.save')));
      expect(api.writes.single.method, 'PUT');
      expect(
        (jsonDecode(api.writes.single.body)
            as Map<String, dynamic>)['volumeMl'],
        500,
      );
      expect(store.feed(RecordHabit.water).range.start, start);
      expect(find.text('500 mL'), findsOneWidget);
    },
  );
  testWidgets('loading more retains the chosen filter and appends records', (
    tester,
  ) async {
    final api = RecordTestApi()
      ..water = [for (var i = 1; i <= 25; i++) waterRecordPayload(id: i)];
    final store = await pumpRecordWidget(
      tester,
      const RecordsPage(),
      editor: false,
      api: api,
    );
    expect(store.feed(RecordHabit.water).items.length, 20);
    await tester.scrollUntilVisible(
      find.text('Carregar mais'),
      600,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 30,
    );
    await tapRecord(tester, find.text('Carregar mais'));
    expect(store.feed(RecordHabit.water).items.length, 25);
    expect(api.reads.last.url.queryParameters['pagina'], '2');
    expect(api.reads.last.url.queryParameters['inicio'], '2026-10-02');
  });
  for (final brightness in Brightness.values) {
    for (final width in [320.0, 360.0, 390.0, 430.0]) {
      for (final scale in [1.0, 1.25, 2.0]) {
        testWidgets(
          'history $brightness ${width}dp text $scale, domain history and menu remain usable',
          (tester) async {
            await pumpRecordWidget(
              tester,
              const RecordsPage(),
              editor: false,
              width: width,
              scale: scale,
              brightness: brightness,
            );
            await tapRecord(
              tester,
              find.byKey(const Key('records.filter.week')),
            );
            await tester.ensureVisible(
              find.byKey(const Key('records.menu.water.1')),
            );
            expect(tester.takeException(), isNull);
            if (width == 390 && scale == 1) {
              await captureRecordFull(
                tester,
                'records-water-${brightness.name}-full.png',
              );
            }
            await tester.pumpWidget(const SizedBox.shrink());
            await pumpRecordWidget(
              tester,
              const RecordsPage(initialHabit: RecordHabit.sleep),
              editor: false,
              width: width,
              scale: scale,
              brightness: brightness,
            );
            await tapRecord(
              tester,
              find.byKey(const Key('records.filter.week')),
            );
            await tester.ensureVisible(
              find.byKey(const Key('records.menu.sleep.2')),
            );
            expect(tester.takeException(), isNull);
            if (width == 390 && scale == 1) {
              await captureRecordFull(
                tester,
                'records-sleep-${brightness.name}-full.png',
              );
            }
          },
        );
      }
    }
  }
}
