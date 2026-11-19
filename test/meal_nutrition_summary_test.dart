import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/widgets/meal_home_summary.dart';
import 'package:movemind/shared/widgets/metric_text.dart';

import 'records_widget_helpers.dart';

Json _progress({
  num? consumed = 150,
  num? target = 200,
  num? percent = 75,
  bool partial = false,
  bool estimated = false,
}) => {
  'consumo': consumed,
  'alvo': target,
  'percentual': percent,
  'parcial': partial,
  'possuiEstimativas': estimated,
};

Json _summary({Json? calories, Json? protein, Json? carbohydrate, Json? fat}) =>
    {
      'data': '2026-10-23',
      'quantidadeRegistros': 2,
      'totais': <Json>[],
      'totaisCompletos': true,
      'possuiEstimativas': false,
      'progressoAlimentar': {
        'calorias': calories ?? _progress(consumed: 1450, target: 2100),
        'proteinas': protein ?? _progress(consumed: 95, target: 130),
        'carboidratosDisponiveis':
            carbohydrate ?? _progress(consumed: 140, target: 220),
        'gorduras': fat ?? _progress(consumed: 42, target: 65),
      },
    };

Future<void> _pump(
  WidgetTester tester,
  Json data, {
  VoidCallback? onGoals,
  double width = 390,
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 844),
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: MealHomeSummary(
                data: data,
                loading: false,
                updating: false,
                error: null,
                onRetry: () {},
                onRegister: () {},
                onDefineGoals: onGoals,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRecordFonts);

  testWidgets('calories preserve whole-number trailing zeroes and units', (
    tester,
  ) async {
    await _pump(tester, _summary());
    expect(find.text('1.450 kcal'), findsOneWidget);
    expect(find.text('/ 2.100 kcal'), findsOneWidget);
    expect(find.text('95 / 130 g'), findsOneWidget);
    expect(find.text('2 refeições registradas no dia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('server percentages above 100 stay textual while drawings cap', (
    tester,
  ) async {
    await _pump(
      tester,
      _summary(
        // Deliberately independent from amount/target: the API owns the result.
        calories: _progress(consumed: 380, target: 500, percent: 137.6),
        protein: _progress(consumed: 24, target: 40, percent: 152.1),
      ),
    );
    expect(find.text('380 kcal'), findsOneWidget);
    expect(find.text('137,6%'), findsOneWidget);
    expect(find.text('152,1%'), findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.byKey(const Key('nutrition.calories.progress')),
          )
          .value,
      1,
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const Key('home.protein.progress')),
          )
          .value,
      1,
    );
  });

  testWidgets('fractional targets retain both configured decimal places', (
    tester,
  ) async {
    await _pump(
      tester,
      _summary(
        calories: _progress(consumed: 1450.25, target: 2100.75),
        protein: _progress(consumed: 95.25, target: 130.75),
      ),
    );
    expect(find.text('1.450,25 kcal'), findsOneWidget);
    expect(find.text('/ 2.100,75 kcal'), findsOneWidget);
    expect(find.text('95,25 / 130,75 g'), findsOneWidget);
  });

  testWidgets(
    'old server shows known available carbs and neutral target tracks',
    (tester) async {
      var goals = 0;
      await _pump(tester, {
        'quantidadeRegistros': 1,
        'totaisCompletos': false,
        'possuiEstimativas': false,
        'totais': [
          {'codigo': 'ENERGIA_KCAL', 'quantidade': 380, 'completo': true},
          {'codigo': 'PROTEINAS_G', 'quantidade': 24, 'completo': true},
          {
            'codigo': 'CARBOIDRATO_DISPONIVEL_G',
            'quantidade': 42,
            'completo': true,
          },
          {
            'codigo': 'CARBOIDRATOS_TOTAIS_G',
            'quantidade': 999,
            'completo': true,
          },
        ],
      }, onGoals: () => goals++);
      expect(find.text('380 kcal'), findsOneWidget);
      expect(find.text('24 g'), findsOneWidget);
      expect(find.text('42 g'), findsOneWidget);
      expect(find.text('999 g'), findsNothing);
      expect(find.text('— g'), findsOneWidget);
      expect(find.text('Sem meta definida'), findsNWidgets(4));
      expect(find.textContaining('%'), findsNothing);
      for (final nutrient in ['protein', 'carbohydrate', 'fat']) {
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byKey(Key('home.$nutrient.progress')),
              )
              .value,
          0,
        );
      }
      final action = find.byKey(const Key('home.meal.goals'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      expect(goals, 1);
    },
  );

  testWidgets('partial and estimated summary preserves unknown consumption', (
    tester,
  ) async {
    final data = _summary(
      protein: _progress(consumed: 8, target: 10, percent: 80, partial: true),
      fat: _progress(consumed: null, target: 65, percent: null, partial: true),
    )..addAll({'totaisCompletos': false, 'possuiEstimativas': true});
    await _pump(tester, data, onGoals: () {});
    expect(find.text('Resumo parcial · Inclui estimativas'), findsOneWidget);
    expect(find.text('80% · parcial'), findsOneWidget);
    expect(find.text('— / 65 g'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const Key('home.fat.progress')),
          )
          .value,
      0,
    );
    expect(find.byKey(const Key('home.meal.goals')), findsNothing);
  });

  testWidgets(
    'extreme metrics remain one line at 200% with complete semantics',
    (tester) async {
      final data = _summary(
        calories: _progress(
          consumed: 999999999999,
          target: 1000000000000,
          percent: 99.9,
        ),
      );
      final semantics = tester.ensureSemantics();
      await _pump(tester, data, width: 320, scale: 2);
      const fullValue = '999.999.999.999 kcal';
      final metric = find.widgetWithText(MetricText, fullValue);
      expect(metric, findsOneWidget);
      final text = tester.widget<Text>(
        find.descendant(of: metric, matching: find.text(fullValue)),
      );
      expect(text.softWrap, isFalse);
      expect(text.maxLines, 1);
      expect(
        find.descendant(
          of: metric,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is SingleChildScrollView &&
                widget.scrollDirection == Axis.horizontal,
          ),
        ),
        findsOneWidget,
      );
      final reading = find.descendant(
        of: metric,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.label == fullValue,
        ),
      );
      expect(tester.getSemantics(reading).label, contains(fullValue));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}
