import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:movemind/app/app_images.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/shell/app_shell.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';

import '../test/meal_real_test_helpers.dart';
import '../test/test_helpers.dart';

/// Runs with synthetic session/HTTP/nutrition fixtures. No environment file,
/// Firebase initialization, account, SMTP or real API participates in this run.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('Android Home: themes, text scaling and scroll performance', (
    tester,
  ) async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://home.example.test');
    final auth = buildAuthStore(
      storage: MemorySessionStorage()
        ..value = StoredSession(
          token: 'home-synthetic-session',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      handler: (_) async => jsonResponse(envelope(sessionPayload())),
    );
    addTearDown(auth.dispose);
    await auth.initialize();
    final app = buildAppProvider();
    addTearDown(app.dispose);
    await app.initialize();
    final home = buildHomeStore(auth);
    final meals = buildRealMealStore(auth);
    (meals.service as FakeNutritionService).saved = MealNutrition(
      mealTestPayload(),
    );
    final mode = ValueNotifier(ThemeMode.dark);
    final scale = ValueNotifier(1.0);
    final captureKey = GlobalKey();
    addTearDown(mode.dispose);
    addTearDown(scale.dispose);

    await tester.pumpWidget(
      AppProviders(
        appProvider: app,
        authStore: auth,
        homeStore: home,
        realMealStore: meals,
        child: ValueListenableBuilder(
          valueListenable: mode,
          builder: (_, selected, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: selected,
            builder: (_, child) => ValueListenableBuilder(
              valueListenable: scale,
              builder: (context, value, _) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(value)),
                child: RepaintBoundary(key: captureKey, child: child!),
              ),
            ),
            home: const AppShell(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(home.date, DateTime.utc(2026, 10, 2));
    expect(meals.summaryDate, home.date);
    expect(find.byKey(const Key('home.water.card')), findsOneWidget);
    expect(find.byKey(const Key('home.sleep.card')), findsOneWidget);
    expect(find.byKey(const Key('home.meal.card')), findsOneWidget);
    expect(tester.takeException(), isNull);

    final context = tester.element(find.byType(HomePage));
    await precacheImage(
      const AssetImage(AppImages.logoHorizontalLight),
      context,
    );
    await precacheImage(
      const AssetImage(AppImages.logoHorizontalDark),
      context,
    );

    final scrollFinder = find.byKey(const Key('home.scroll'));
    ScrollController controller() =>
        tester.widget<SingleChildScrollView>(scrollFinder).controller!;
    Future<void> top() async {
      controller().jumpTo(0);
      await tester.pumpAndSettle();
    }

    // Measure the native Flutter surface before screenshot captures. A
    // --profile run is required to interpret timings as performance evidence.
    for (final selected in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = selected;
      await tester.pumpAndSettle();
      await top();
      await binding.watchPerformance(() async {
        for (var lap = 0; lap < 3; lap++) {
          await tester.timedDrag(
            scrollFinder,
            const Offset(0, -520),
            const Duration(milliseconds: 450),
          );
          await tester.pumpAndSettle();
          await tester.timedDrag(
            scrollFinder,
            const Offset(0, 520),
            const Duration(milliseconds: 450),
          );
          await tester.pumpAndSettle();
        }
      }, reportKey: 'home_scroll_${selected.name}_100');
      expect(tester.takeException(), isNull);
    }

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Capture the Flutter view rendered on Android. The native integration
      // screenshot channel can stall with this emulator's image surface.
      final boundary =
          captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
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

    final variants = <Map<String, Object>>[];
    for (final selected in [ThemeMode.dark, ThemeMode.light]) {
      for (final textScale in [1.0, 2.0]) {
        mode.value = selected;
        scale.value = textScale;
        await tester.pumpAndSettle();
        await top();
        final label = '${selected.name}-${(textScale * 100).round()}';
        await capture('home-top-$label');

        await tester.tap(find.byTooltip('Notificações'));
        await tester.pumpAndSettle();
        expect(find.text('Ainda não implementado'), findsOneWidget);
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.widgetWithText(TextButton, 'Entendi'));
        await tester.pumpAndSettle();

        for (final domain in ['water', 'sleep', 'meal']) {
          await Scrollable.ensureVisible(
            tester.element(find.byKey(Key('home.$domain.card'))),
            alignment: 0.05,
            duration: const Duration(milliseconds: 300),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        expect(find.textContaining('380'), findsOneWidget);
        expect(find.text('Resumo parcial'), findsOneWidget);
        await capture('home-food-$label');
        variants.add({
          'theme': selected.name,
          'textScale': textScale,
          'notificationDialog': 'passed',
          'allDomainsScrolled': true,
        });
      }
    }

    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['home_run'] = {
      'buildMode': kProfileMode
          ? 'profile'
          : kReleaseMode
          ? 'release'
          : 'debug',
      'performanceRequiresProfile': true,
      'performanceBeforeCaptures': true,
      'screenshotMethod': 'Android Flutter RepaintBoundary, 2x; no system bars',
      'fixturesOnly': true,
      'businessDate': '2026-10-02',
      'realAuthenticationOrApi': false,
      'talkBackManualValidated': false,
      'variants': variants,
    };
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
