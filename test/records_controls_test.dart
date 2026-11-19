import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/features/records/models/quick_record_action.dart';
import 'package:movemind/features/records/widgets/quick_record_sheet.dart';
import 'package:movemind/features/records/widgets/record_date_time_field.dart';
import 'package:movemind/features/sleep/models/sleep_record.dart';
import 'package:movemind/features/sleep/pages/sleep_editor_page.dart';

import 'records_test_helpers.dart';
import 'records_widget_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRecordFonts);
  testWidgets('Android keyboard time picker preserves the chosen civil date', (
    tester,
  ) async {
    final api = RecordTestApi();
    await pumpRecordWidget(
      tester,
      SleepEditorPage(record: SleepRecord.fromJson(sleepRecordPayload())),
      api: api,
      platform: TargetPlatform.android,
    );
    await tapRecord(tester, find.byKey(const Key('records.time.Acordou')));
    expect(find.byType(TimePickerDialog), findsOneWidget);
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), '07');
    await tester.enterText(fields.at(1), '10');
    final localization = MaterialLocalizations.of(
      tester.element(find.byType(TimePickerDialog)),
    );
    await tapRecord(tester, find.text(localization.okButtonLabel));
    final field = tester.widget<RecordDateTimeField>(
      find.byWidgetPredicate(
        (widget) => widget is RecordDateTimeField && widget.label == 'Acordou',
      ),
    );
    expect(field.value, DateTime.utc(2026, 10, 2, 7, 10));
    await tapRecord(tester, find.byKey(const Key('sleep.editor.save')));
    expect(
      (jsonDecode(api.writes.single.body) as Map)['fimSono'],
      '2026-10-02T07:10:00.000',
    );
  });
  testWidgets(
    'Cupertino date picker cancellation preserves the draft and confirm preserves hour',
    (tester) async {
      final api = RecordTestApi();
      await pumpRecordWidget(
        tester,
        SleepEditorPage(record: SleepRecord.fromJson(sleepRecordPayload())),
        api: api,
        platform: TargetPlatform.iOS,
      );
      await tapRecord(tester, find.byKey(const Key('records.date.Dormiu')));
      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      final buttons = find.byType(CupertinoButton);
      for (var index = 0; index < buttons.evaluate().length; index++) {
        expect(
          tester.getSize(buttons.at(index)).shortestSide,
          greaterThanOrEqualTo(48),
        );
      }
      tester
          .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
          .onDateTimeChanged(DateTime(2026, 9, 30));
      await tapRecord(tester, find.text('Cancelar').last);
      RecordDateTimeField draft() => tester.widget<RecordDateTimeField>(
        find.byWidgetPredicate(
          (widget) => widget is RecordDateTimeField && widget.label == 'Dormiu',
        ),
      );
      expect(draft().value, DateTime.utc(2026, 10, 1, 23));
      await tapRecord(tester, find.byKey(const Key('records.date.Dormiu')));
      tester
          .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
          .onDateTimeChanged(DateTime(2026, 9, 30));
      await tapRecord(tester, find.text('Confirmar'));
      expect(draft().value, DateTime.utc(2026, 9, 30, 23));
      expect(api.writes, isEmpty);
    },
  );
  testWidgets(
    'confirming unchanged date and hour preserves server tick precision on PUT',
    (tester) async {
      final api = RecordTestApi();
      const raw = '2026-10-01T23:00:07.1234567';
      final record = SleepRecord.fromJson({
        ...sleepRecordPayload(),
        'inicioSono': raw,
      });
      await pumpRecordWidget(
        tester,
        SleepEditorPage(record: record),
        api: api,
        platform: TargetPlatform.iOS,
      );
      await tapRecord(tester, find.byKey(const Key('records.date.Dormiu')));
      await tapRecord(tester, find.text('Confirmar'));
      await tapRecord(tester, find.byKey(const Key('records.time.Dormiu')));
      await tapRecord(tester, find.text('Confirmar'));
      await tapRecord(tester, find.byKey(const Key('sleep.editor.save')));
      expect(api.writes.single.method, 'PUT');
      expect((jsonDecode(api.writes.single.body) as Map)['inicioSono'], raw);
    },
  );
  for (final brightness in Brightness.values) {
    for (final width in [320.0, 360.0, 390.0]) {
      for (final scale in [1.0, 1.2, 1.8]) {
        testWidgets(
          'quick sheet $brightness ${width}dp text $scale remains scrollable and returns the selected habit',
          (tester) async {
            QuickRecordAction? selected;
            await pumpRecordWidget(
              tester,
              Builder(
                builder: (context) => Center(
                  child: FilledButton(
                    onPressed: () async {
                      selected = await showModalBottomSheet<QuickRecordAction>(
                        context: context,
                        isScrollControlled: true,
                        useSafeArea: true,
                        showDragHandle: true,
                        sheetAnimationStyle: AnimationStyle.noAnimation,
                        builder: (_) => const QuickRecordSheet(),
                      );
                    },
                    child: const Text('Registrar'),
                  ),
                ),
              ),
              editor: false,
              width: width,
              scale: scale,
              brightness: brightness,
            );
            await tapRecord(tester, find.text('Registrar'));
            expect(tester.takeException(), isNull);
            expect(
              tester.getSize(find.byTooltip('Fechar')).shortestSide,
              greaterThanOrEqualTo(48),
            );
            final water = find.byKey(const Key('register.quick.water'));
            await tester.ensureVisible(water);
            expect(tester.getSize(water).height, greaterThanOrEqualTo(48));
            await tapRecord(tester, water);
            expect(selected, QuickRecordAction.water);
            expect(find.byType(QuickRecordSheet), findsNothing);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
