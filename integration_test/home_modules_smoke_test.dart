import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:integration_test/integration_test.dart';
import 'package:movemind/app/app_images.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/shell/app_navigation.dart';
import 'package:movemind/app/shell/app_shell.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/features/home/providers/home_dashboard_store.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/pages/meal_detail_page.dart';
import 'package:movemind/features/meals/providers/meal_store.dart';
import 'package:movemind/features/records/models/record_models.dart';
import 'package:movemind/features/records/pages/records_page.dart';
import 'package:movemind/features/water/pages/water_editor_page.dart';
import '../test/meal_real_test_helpers.dart';
import '../test/meals_test_helpers.dart';
import '../test/records_test_helpers.dart';
import '../test/records_widget_helpers.dart';
import '../test/test_helpers.dart';

/// Android rendering/navigation with synthetic HTTP and session fixtures.
/// Does not use the local .env, Firebase, real user data, API or database.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('Stage 2 Android Home and individual records modules', (
    tester,
  ) async {
    dotenv.loadFromString(
      envString: 'API_BASE_URL=https://fixtures.example.test',
    );
    final auth = buildAuthStore(
      storage: MemorySessionStorage()
        ..value = StoredSession(
          token: 'stage2-synthetic',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      handler: (_) async => jsonResponse(envelope(sessionPayload())),
    );
    await auth.initialize();
    final app = buildAppProvider();
    await app.initialize();
    final home = buildHomeStore(auth);
    final service = FakeNutritionService()
      ..saved = MealNutrition({
        ...mealTestPayload(),
        'dataHoraRegistro': '2026-10-02T12:15:00',
      });
    final api = RecordTestApi()
      ..sleep = [
        {
          ...sleepRecordPayload(),
          'inicioSono': '2026-10-02T23:00:00',
          'fimSono': '2026-10-03T06:00:00',
        },
      ];
    final records = buildRecordsStore(
      auth,
      handler: api.handle,
      meals: service,
      refreshHome: () async {
        await home.refresh(force: true);
        return true;
      },
    );
    final meals = MealStore(
      service: service,
      auth: auth,
      storage: MemoryMealStorage(),
      picker: TestMealPicker(),
      normalizer: TestMealNormalizer(),
      onMutation: records.mealMutationConfirmed,
    );
    final mode = ValueNotifier(ThemeMode.dark),
        scale = ValueNotifier(1.0),
        width = ValueNotifier(390.0);
    final captureKey = GlobalKey();
    addTearDown(auth.dispose);
    addTearDown(app.dispose);
    addTearDown(meals.dispose);
    addTearDown(mode.dispose);
    addTearDown(scale.dispose);
    addTearDown(width.dispose);
    await tester.pumpWidget(
      AppProviders(
        appProvider: app,
        authStore: auth,
        homeStore: home,
        recordsStore: records,
        realMealStore: meals,
        child: ListenableBuilder(
          listenable: Listenable.merge([mode, scale, width]),
          builder: (context, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: mode.value,
            locale: const Locale('pt', 'BR'),
            supportedLocales: const [Locale('pt', 'BR')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            onGenerateRoute: (settings) =>
                RouteGenerator.generateRoute(settings, authStatus: auth.status),
            builder: (context, child) => Center(
              child: SizedBox(
                width: width.value,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: Size(width.value, MediaQuery.sizeOf(context).height),
                    textScaler: TextScaler.linear(scale.value),
                  ),
                  child: RepaintBoundary(key: captureKey, child: child!),
                ),
              ),
            ),
            home: const AppShell(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(HomePage));
    for (final path in [
      AppImages.logoHorizontalLight,
      AppImages.logoHorizontalDark,
    ]) {
      await precacheImage(AssetImage(path), context);
    }
    final dashboard = context.read<HomeDashboardStore>();
    expect(dashboard.latestMeal?.id, 77);
    final scroll = find.byKey(const Key('home.scroll'));
    ScrollController controller() =>
        tester.widget<SingleChildScrollView>(scroll).controller!;
    Future<void> top() async {
      controller().jumpTo(0);
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder finder) async {
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          350,
          scrollable: find.byType(Scrollable).last,
          maxScrolls: 25,
        );
      }
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      final boundary =
          captureKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final picture = await boundary.toImage(pixelRatio: 2);
      try {
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        binding.reportData ??= <String, dynamic>{};
        binding.reportData!['screenshots'] ??= <dynamic>[];
        (binding.reportData!['screenshots'] as List<dynamic>).add({
          'screenshotName': name,
          'bytes': bytes!.buffer.asUint8List().toList(),
        });
      } finally {
        picture.dispose();
      }
    }

    // Profile timings are measured before expensive screenshot captures.
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      await tester.pumpAndSettle();
      await top();
      await binding.watchPerformance(() async {
        for (var i = 0; i < 3; i++) {
          await tester.timedDrag(
            scroll,
            const Offset(0, -650),
            const Duration(milliseconds: 500),
          );
          await tester.pumpAndSettle();
          await tester.timedDrag(
            scroll,
            const Offset(0, 650),
            const Duration(milliseconds: 500),
          );
          await tester.pumpAndSettle();
        }
      }, reportKey: 'stage2_scroll_${theme.name}');
    }
    final variants = <Map<String, Object>>[];
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      for (final dp in [320.0, 360.0, 390.0, 430.0]) {
        for (final factor in [1.0, 2.0]) {
          width.value = dp;
          scale.value = factor;
          await tester.pumpAndSettle();
          await top();
          expect(tester.getSize(find.byType(AppShell)).width, dp);
          expect(
            find.byKey(
              Key(
                dp >= 390 && factor <= 1.25
                    ? 'home.habits.row'
                    : 'home.habits.column',
              ),
            ),
            findsOneWidget,
          );
          for (final domain in ['meal', 'water', 'sleep']) {
            await tester.ensureVisible(
              find.byKey(Key('home.$domain.register')),
            );
            await tester.pumpAndSettle();
            expect(
              tester.getSize(find.byKey(Key('home.$domain.register'))).height,
              greaterThanOrEqualTo(48),
            );
            expect(tester.takeException(), isNull);
          }
          if (dp == 390) {
            await top();
            await capture('home-top-${theme.name}-${(factor * 100).round()}');
            await tester.ensureVisible(
              find.byKey(const Key('home.latestMeal.open')),
            );
            await tester.pumpAndSettle();
            await capture('home-lower-${theme.name}-${(factor * 100).round()}');
          }
          variants.add({
            'theme': theme.name,
            'widthDp': dp,
            'textScale': factor,
          });
        }
      }
      width.value = 390;
      scale.value = 1;
      await tester.pumpAndSettle();
      await tap(find.byKey(const Key('home.nav.Registros')));
      await capture('records-hub-${theme.name}');
      for (final domain in ['water', 'sleep', 'meal']) {
        await tap(find.byKey(Key('records.module.$domain')));
        expect(find.byType(RecordsModulePage), findsOneWidget);
        expect(find.byType(AppNavigation), findsNothing);
        await tap(find.byKey(const Key('records.filter.today')));
        expect(find.byKey(Key('module.$domain.card')), findsOneWidget);
        await capture('module-$domain-${theme.name}');
        await tap(find.byKey(const Key('records.filter.week')));
        expect(find.byKey(Key('module.$domain.card')), findsNothing);
        await tap(find.byKey(const Key('records.filter.today')));
        scale.value = 2;
        await tester.pumpAndSettle();
        await tap(find.byKey(Key('records.filter.week')));
        expect(tester.takeException(), isNull);
        if (theme == ThemeMode.dark) await capture('module-$domain-dark-200');
        scale.value = 1;
        await tester.pumpAndSettle();
        await back();
      }
      await tap(find.byKey(const Key('home.nav.Hoje')));
    }
    await tap(find.byKey(const Key('home.water.review')));
    expect(find.byType(AppNavigation), findsNothing);
    expect(records.feed(RecordHabit.water).rollingDays, 7);
    await tap(find.byKey(const Key('module.register')));
    expect(find.byType(WaterEditorPage), findsOneWidget);
    await back();
    await back();
    expect(find.byType(HomePage), findsOneWidget);
    await tap(find.byKey(const Key('home.latestMeal.open')));
    expect(find.byType(MealDetailPage), findsOneWidget);
    await back();
    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['stage2_run'] = {
      'buildMode': kProfileMode ? 'profile' : 'debug',
      'fixturesOnly': true,
      'realApiOrAuth': false,
      'talkBackManualValidated': false,
      'screenshotMethod':
          'Android Flutter RepaintBoundary 2x; system bars excluded',
      'variants': variants,
      'modules': ['water', 'sleep', 'meal'],
      'originAndRegistrationReturn': 'passed',
      'lastMealDetail': 'passed',
    };
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
