import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/home/models/home_models.dart';
import 'package:movemind/features/home/widgets/home_habit_cards.dart';
import 'package:movemind/features/meals/widgets/meal_home_summary.dart';
import '../test/test_helpers.dart';
import 'responsive_goals_smoke_test.dart' as flows;

void main() {
  flows.main();
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('empty domain cards remain friendly and accessible on Android', (
    tester,
  ) async {
    final key = GlobalKey();
    final width = ValueNotifier(320.0),
        scale = ValueNotifier(1.0),
        mode = ValueNotifier(ThemeMode.dark);
    final date = DateTime.utc(2026, 10, 28);
    final water = HomeWaterSummary.fromJson(
      homeWaterPayload(date: '2026-10-28', consumed: 0, records: 0),
    );
    final sleep = HomeSleepSummary.fromJson(
      homeSleepPayload(minutes: 0, records: 0),
    );
    var actions = 0;
    void register() {
      actions++;
    }

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: Listenable.merge([width, scale, mode]),
        builder: (context, _) => MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode.value,
          builder: (context, child) => Center(
            child: SizedBox(
              width: width.value,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale.value),
                  disableAnimations: true,
                ),
                child: RepaintBoundary(key: key, child: child!),
              ),
            ),
          ),
          home: Scaffold(
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    MealHomeSummary(
                      data: const {
                        'quantidadeRegistros': 0,
                        'totais': [],
                        'totaisCompletos': true,
                        'possuiEstimativas': false,
                      },
                      loading: false,
                      updating: false,
                      error: null,
                      showRegister: false,
                      onRetry: () {},
                      onRegister: register,
                    ),
                    const SizedBox(height: 24),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final compact = homeHabitsFit(
                          context,
                          constraints.maxWidth,
                          water,
                          sleep,
                        );
                        final a = HomeWaterCard(
                          summary: water,
                          date: date,
                          loading: false,
                          updating: false,
                          error: null,
                          onRetry: () {},
                          onRegister: register,
                          showRegister: false,
                          compact: compact,
                        );
                        final b = HomeSleepCard(
                          summary: sleep,
                          date: date,
                          loading: false,
                          updating: false,
                          error: null,
                          onRetry: () {},
                          onRegister: register,
                          showRegister: false,
                          compact: compact,
                        );
                        return compact
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: a),
                                  const SizedBox(width: 12),
                                  Expanded(child: b),
                                ],
                              )
                            : Column(
                                children: [a, const SizedBox(height: 24), b],
                              );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      for (final factor in [1.0, 2.0]) {
        scale.value = factor;
        await tester.pumpAndSettle();
        expect(find.text('Fazer primeiro registro'), findsNWidgets(3));
        expect(find.byKey(const Key('nutrition.graph.row')), findsNothing);
        expect(tester.takeException(), isNull);
        final picture =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        binding.reportData ??= {};
        binding.reportData!['screenshots'] ??= <dynamic>[];
        (binding.reportData!['screenshots'] as List<dynamic>).add({
          'screenshotName':
              'home-empty-${theme.name}-${(factor * 100).toInt()}',
          'bytes': bytes!.buffer.asUint8List().toList(),
        });
        picture.dispose();
      }
    }
    final action = find.byKey(const Key('home.water.register'));
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(actions, 1);
    binding.reportData!['polish_empty_run'] = {
      'fixturesOnly': true,
      'variants': 4,
      'firstRecordAction': 'passed',
    };
    await tester.pumpWidget(const SizedBox.shrink());
    width.dispose();
    scale.dispose();
    mode.dispose();
  });
}
