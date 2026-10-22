import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/app_images.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/meals/pages/meal_analysis_page.dart';
import 'package:movemind/features/meals/pages/meal_entry_page.dart';
import 'package:movemind/features/meals/providers/meal_flow_store.dart';
import 'package:provider/provider.dart';

import 'meals_test_helpers.dart';
import 'records_widget_helpers.dart' show loadRecordFonts;

Future<MealTestRig> _pumpMeals(
  WidgetTester tester, {
  MealTestRig? rig,
  Brightness brightness = Brightness.dark,
  Size size = const Size(390, 844),
  double scale = 1,
  bool reducedMotion = true,
  String route = AppRoutes.mealPreviewEntry,
}) async {
  rig ??= await MealTestRig.create();
  final current = rig;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthStore>.value(value: current.auth),
        ChangeNotifierProvider<MealFlowStore>.value(value: current.store),
      ],
      child: RepaintBoundary(
        key: const Key('meal.capture'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(top: 24, bottom: 24),
              textScaler: TextScaler.linear(scale),
              disableAnimations: reducedMotion,
            ),
            child: child!,
          ),
          onGenerateRoute: (settings) => RouteGenerator.generateRoute(
            settings,
            authStatus: current.auth.status,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  key: const Key('meal.test.open'),
                  onPressed: () => Navigator.pushNamed(context, route),
                  child: const Text('Abrir refeição'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await _loadPhoto(tester, current);
  await tester.tap(find.byKey(const Key('meal.test.open')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await _loadPhoto(tester, current);
  if (reducedMotion) await tester.pumpAndSettle();
  return current;
}

Future<void> _loadPhoto(WidgetTester tester, MealTestRig rig) async {
  final context = tester.element(find.byType(Scaffold).last);
  final cacheWidth = tester.view.physicalSize.width.round().clamp(1, 1536);
  final photo = rig.store.photo ?? rig.picker.selected;
  await tester.runAsync(
    () => Future.wait([
      precacheImage(
        ResizeImage(
          AssetImage(AppImages.healthyFoodPrimary),
          width: cacheWidth,
        ),
        context,
      ),
      if (photo != null)
        precacheImage(
          ResizeImage(FileImage(File(photo.path)), width: cacheWidth),
          context,
        ),
    ]),
  );
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await _reveal(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position
        .jumpTo(0);
    await tester.pump();
  }
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      180,
      scrollable: find.byType(Scrollable).last,
      maxScrolls: 25,
    );
  }
  await tester.ensureVisible(target);
  await tester.pump();
}

Future<void> _capture(WidgetTester tester, String name) async {
  final directory = Platform.environment['MEALS_RENDER_DIR'];
  if (directory == null) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('meal.capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final output = File('$directory/$name.png');
      await output.parent.create(recursive: true);
      await output.writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRecordFonts);
  setUp(() => dotenv.loadFromString(envString: 'MEALS_PREVIEW_ENABLED=true'));

  testWidgets(
    'photo selection, analysis and resume keep one run and no extra entry route',
    (tester) async {
      final rig = await _pumpMeals(tester);
      await _tap(tester, 'meal.gallery');
      await _loadPhoto(tester, rig);
      expect(find.byType(MealEntryPage), findsOneWidget);
      expect(find.text('Foto pronta para analisar'), findsOneWidget);
      await _tap(tester, 'meal.analyse');
      expect(find.byType(MealAnalysisPage), findsOneWidget);
      expect(find.byType(MealEntryPage), findsNothing);
      await _tap(tester, 'meal.continueLater');
      expect(find.byKey(const Key('meal.test.open')), findsOneWidget);
      expect(rig.store.hasDraft, isTrue);
      await _tap(tester, 'meal.test.open');
      expect(find.text('Seu rascunho está aqui'), findsOneWidget);
      await _tap(tester, 'meal.draft.continue');
      expect(find.byType(MealAnalysisPage), findsOneWidget);
      expect(rig.service.starts, 1);
      expect(rig.picker.calls, 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('meal.test.open')), findsOneWidget);
      expect(rig.store.analysis!.isProcessing, isTrue);
    },
  );

  testWidgets(
    'cancel requires confirmation, does not act on dismissal, and shows terminal UI',
    (tester) async {
      final rig = await MealTestRig.create();
      await rig.start();
      await _pumpMeals(tester, rig: rig, route: AppRoutes.mealPreviewAnalysis);
      await _tap(tester, 'meal.cancel');
      await tester.tap(find.widgetWithText(TextButton, 'Continuar análise'));
      await tester.pumpAndSettle();
      expect(rig.service.cancellations, 0);
      await _tap(tester, 'meal.cancel');
      await tester.tap(find.widgetWithText(FilledButton, 'Cancelar análise'));
      await tester.pumpAndSettle();
      expect(find.text('Análise cancelada'), findsOneWidget);
      expect(find.byKey(const Key('meal.indicator')), findsNothing);
      await _tap(tester, 'meal.returnEntry');
      expect(find.byType(MealEntryPage), findsOneWidget);
    },
  );

  testWidgets(
    'simulation menu controls new runs and unavailable paths explain next step',
    (tester) async {
      final rig = await _pumpMeals(tester);
      await _tap(tester, 'meal.scenarios');
      await _tap(tester, 'meal.scenario.withEstimation');
      expect(rig.store.scenario, MealSimulationScenario.withEstimation);
      final manual = find.text('Adicionar manualmente');
      await tester.ensureVisible(manual);
      await tester.tap(manual);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Este caminho será implementado'),
        findsOneWidget,
      );
      expect(rig.service.starts, 0);
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'replacing a previous analysis requires confirmation and picker cancellation keeps draft',
    (tester) async {
      final rig = await MealTestRig.create();
      await rig.start();
      final snapshot = rig.store.analysis;
      rig.picker.selected = null;
      await _pumpMeals(tester, rig: rig);
      await _tap(tester, 'meal.gallery');
      await tester.tap(find.widgetWithText(FilledButton, 'Escolher nova foto'));
      await tester.pumpAndSettle();
      expect(rig.store.analysis, same(snapshot));
      expect(rig.store.hasDraft, isTrue);
      await _tap(tester, 'meal.draft.discard');
      await tester.tap(find.widgetWithText(FilledButton, 'Descartar'));
      await tester.pumpAndSettle();
      expect(rig.store.hasDraft, isFalse);
      expect(find.text('Registre do seu jeito'), findsOneWidget);
    },
  );

  for (final (scenario, title) in [
    (MealSimulationScenario.success, 'Análise concluída'),
    (
      MealSimulationScenario.recoverableFailure,
      'A análise não pôde ser concluída',
    ),
    (MealSimulationScenario.expiration, 'Esta análise expirou'),
  ]) {
    testWidgets('$scenario shows terminal state instead of an endless loader', (
      tester,
    ) async {
      final rig = await MealTestRig.create();
      rig.settings.scenario = scenario;
      await rig.start();
      rig.advance(20);
      await _pumpMeals(tester, rig: rig, route: AppRoutes.mealPreviewAnalysis);
      expect(find.text(title), findsOneWidget);
      expect(find.byKey(const Key('meal.indicator')), findsNothing);
      expect(find.byKey(const Key('meal.returnEntry')), findsOneWidget);
      await _capture(tester, 'analysis-${scenario.name}-dark');
      if (scenario == MealSimulationScenario.recoverableFailure) {
        await _tap(tester, 'meal.retry');
        expect(rig.service.retries, 1);
        expect(find.byKey(const Key('meal.indicator')), findsOneWidget);
      }
    });
  }

  for (final brightness in Brightness.values) {
    for (final (size, scale) in [
      (const Size(320, 740), 1.0),
      (const Size(390, 844), 1.0),
      (const Size(430, 932), 1.0),
      (const Size(320, 740), 2.0),
      (const Size(844, 390), 1.0),
    ]) {
      testWidgets(
        '$brightness $size text $scale: entry and analysis remain usable',
        (tester) async {
          final rig = await _pumpMeals(
            tester,
            brightness: brightness,
            size: size,
            scale: scale,
          );
          expect(tester.takeException(), isNull);
          for (final key in ['meal.camera', 'meal.gallery']) {
            final target = find.byKey(Key(key));
            await _reveal(tester, target);
            expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
          }
          final scroll = tester.state<ScrollableState>(
            find.byType(Scrollable).first,
          );
          scroll.position.jumpTo(0);
          await tester.pumpAndSettle();
          if (size.width == 390) {
            await _capture(tester, 'entry-${brightness.name}');
          }
          await _tap(tester, 'meal.gallery');
          await _loadPhoto(tester, rig);
          if (size.width == 390) {
            await _capture(tester, 'selected-${brightness.name}');
          }
          await _tap(tester, 'meal.analyse');
          rig.advance(4);
          await rig.store.refreshAnalysis();
          await tester.pumpAndSettle();
          expect(find.text('Identificando os alimentos'), findsOneWidget);
          expect(tester.takeException(), isNull);
          for (final key in ['meal.continueLater', 'meal.cancel']) {
            final target = find.byKey(Key(key));
            await _reveal(tester, target);
            expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
          }
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .jumpTo(0);
          await tester.pumpAndSettle();
          await _capture(
            tester,
            'analysis-${brightness.name}-${size.width.round()}-${size.height.round()}-$scale',
          );
          expect(
            find.byKey(const Key('meal.indicator.static')),
            findsOneWidget,
          );
          expect(find.byType(CircularProgressIndicator), findsNothing);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }
  }

  testWidgets(
    'normal motion has an indeterminate indicator and app background pauses reads',
    (tester) async {
      final rig = await MealTestRig.create();
      await rig.start();
      await _pumpMeals(
        tester,
        rig: rig,
        reducedMotion: false,
        route: AppRoutes.mealPreviewAnalysis,
      );
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byKey(const Key('meal.indicator.motion')),
            )
            .value,
        isNull,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final reads = rig.service.reads;
      await tester.pump(const Duration(seconds: 10));
      expect(rig.service.reads, reads);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(rig.service.reads, greaterThan(reads));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
