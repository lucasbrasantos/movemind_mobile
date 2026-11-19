import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/features/sleep/models/sleep_record.dart';
import 'package:movemind/features/sleep/pages/sleep_editor_page.dart';
import 'package:movemind/features/water/models/water_record.dart';
import 'package:movemind/features/water/pages/water_editor_page.dart';
import 'package:movemind/features/records/widgets/record_date_time_field.dart';

import 'records_test_helpers.dart';
import 'records_widget_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRecordFonts);
  testWidgets(
    'water presets only change draft; explicit save sends one POST without date',
    (tester) async {
      final api = RecordTestApi();
      await pumpRecordWidget(tester, const WaterEditorPage(), api: api);
      await tapRecord(tester, find.byKey(const Key('water.preset.350')));
      expect(api.writes, isEmpty);
      expect(find.text('Registrar 350 mL'), findsOneWidget);
      await tapRecord(tester, find.byKey(const Key('water.editor.save')));
      expect(api.writes.single.method, 'POST');
      final body = jsonDecode(api.writes.single.body) as Map<String, dynamic>;
      expect(body['volumeMl'], 350);
      expect(body.containsKey('dataHoraRegistro'), isFalse);
      expect(find.byType(WaterEditorPage), findsNothing);
    },
  );
  testWidgets(
    'custom quantity validates positive values and preserves draft after failure',
    (tester) async {
      final api = RecordTestApi()..failSave = true;
      await pumpRecordWidget(tester, const WaterEditorPage(), api: api);
      await tester.enterText(find.byKey(const Key('water.volume')), '0');
      await tapRecord(tester, find.byKey(const Key('water.editor.save')));
      expect(api.writes, isEmpty);
      expect(find.text('Informe um volume positivo em mL.'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('water.volume')));
      await tester.enterText(find.byKey(const Key('water.volume')), '437');
      await tapRecord(tester, find.byKey(const Key('water.editor.save')));
      expect(api.writes.length, 1);
      expect(find.text('Corrija o registro.'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('water.volume')))
            .controller!
            .text,
        '437',
      );
    },
  );
  testWidgets(
    'water editing preserves date origin and unedited notes; cancel never writes',
    (tester) async {
      final api = RecordTestApi();
      final record = WaterRecord.fromJson(
        waterRecordPayload(origin: 4, notes: 'Preservar'),
      );
      await pumpRecordWidget(tester, WaterEditorPage(record: record), api: api);
      await tester.enterText(find.byKey(const Key('water.volume')), '750');
      await tapRecord(tester, find.byKey(const Key('water.editor.save')));
      expect(api.writes.single.method, 'PUT');
      final body = jsonDecode(api.writes.single.body) as Map<String, dynamic>;
      expect(body['origemRegistro'], 4);
      expect(body['observacoes'], 'Preservar');
      expect(body['dataHoraRegistro'], startsWith('2026-10-02T10:30:00'));
      api.writes.clear();
      await tester.tap(find.byKey(const Key('record.test.open')));
      await tester.pumpAndSettle();
      await tapRecord(tester, find.byKey(const Key('water.preset.500')));
      await tapRecord(tester, find.text('Cancelar'));
      expect(find.text('Descartar alterações?'), findsOneWidget);
      await tapRecord(tester, find.text('Descartar'));
      expect(api.writes, isEmpty);
    },
  );
  testWidgets(
    'sleep starts without a quality; editing supports midnight and preserves fields',
    (tester) async {
      final api = RecordTestApi();
      final record = SleepRecord.fromJson({
        ...sleepRecordPayload(),
        'origemRegistro': 4,
        'observacoes': 'Preservar',
      });
      await pumpRecordWidget(tester, SleepEditorPage(record: record), api: api);
      for (var quality = 1; quality <= 5; quality++) {
        expect(
          tester
              .widget<Semantics>(find.byKey(Key('sleep.quality.$quality')))
              .properties
              .selected,
          isFalse,
        );
      }
      expect(
        find.bySemanticsLabel('Duração estimada: 7 h 0 min'),
        findsOneWidget,
      );
      await tapRecord(tester, find.text('Renovado'));
      await tapRecord(tester, find.byKey(const Key('sleep.editor.save')));
      final body = jsonDecode(api.writes.single.body) as Map<String, dynamic>;
      expect(api.writes.single.method, 'PUT');
      expect(body['qualidadeSono'], 5);
      expect(body['origemRegistro'], 4);
      expect(body['observacoes'], 'Preservar');
    },
  );
  testWidgets('sleep missing times validate inline without POST', (
    tester,
  ) async {
    final api = RecordTestApi();
    await pumpRecordWidget(tester, const SleepEditorPage(), api: api);
    await tapRecord(tester, find.byKey(const Key('sleep.editor.save')));
    expect(api.writes, isEmpty);
    expect(
      find.text('Informe quando dormiu e quando acordou.'),
      findsOneWidget,
    );
  });
  for (final brightness in Brightness.values) {
    for (final width in [320.0, 360.0, 390.0]) {
      for (final scale in [1.0, 1.2, 1.8]) {
        for (final water in [true, false]) {
          testWidgets(
            '${water ? 'water' : 'sleep'} $brightness ${width}dp text $scale supports scrolling and keyboard',
            (tester) async {
              final record = SleepRecord.fromJson(sleepRecordPayload());
              await pumpRecordWidget(
                tester,
                water
                    ? const WaterEditorPage()
                    : SleepEditorPage(record: record),
                width: width,
                scale: scale,
                brightness: brightness,
                keyboard: scale == 1.8,
              );
              expect(tester.takeException(), isNull);
              if (water) {
                await tapRecord(
                  tester,
                  find.byKey(const Key('water.preset.350')),
                );
              }
              await tester.ensureVisible(
                find.byKey(
                  Key(water ? 'water.editor.save' : 'sleep.editor.save'),
                ),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              if (width == 390 && scale == 1) {
                await captureRecordFull(
                  tester,
                  '${water ? 'water' : 'sleep'}-${brightness.name}-full.png',
                );
              }
            },
          );
        }
      }
    }
  }
  for (final brightness in Brightness.values) {
    testWidgets('sleep creation uses explicitly chosen times $brightness', (
      tester,
    ) async {
      final api = RecordTestApi();
      await pumpRecordWidget(
        tester,
        const SleepEditorPage(),
        api: api,
        brightness: brightness,
      );
      expect(find.text('Escolha os horários'), findsOneWidget);
      tester
          .widget<RecordDateTimeField>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is RecordDateTimeField && widget.label == 'Dormiu',
            ),
          )
          .onChanged(DateTime.utc(2026, 10, 1, 23));
      await tester.pump();
      tester
          .widget<RecordDateTimeField>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is RecordDateTimeField && widget.label == 'Acordou',
            ),
          )
          .onChanged(DateTime.utc(2026, 10, 2, 6));
      await tester.pump();
      await tapRecord(tester, find.byKey(const Key('sleep.quality.4')));
      expect(api.writes, isEmpty);
      await captureRecordFull(
        tester,
        'sleep-create-${brightness.name}-full.png',
      );
      await tapRecord(tester, find.byKey(const Key('sleep.editor.save')));
      final body = jsonDecode(api.writes.single.body) as Map<String, dynamic>;
      expect(api.writes.single.method, 'POST');
      expect(body['inicioSono'], '2026-10-01T23:00:00.000');
      expect(body['fimSono'], '2026-10-02T06:00:00.000');
      expect(body['qualidadeSono'], 4);
      expect(body['observacoes'], isNull);
    });
  }
}
