import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:movemind/app/app_images.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/shell/app_navigation.dart';
import 'package:movemind/app/shell/app_shell.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/features/home/providers/home_dashboard_store.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/providers/meal_store.dart';
import 'package:movemind/features/profile/data/profile_service.dart';
import 'package:movemind/features/profile/pages/food_goals_editor_page.dart';
import 'package:movemind/features/profile/providers/nutrition_goals_store.dart';
import 'package:movemind/features/records/models/record_models.dart';
import 'package:movemind/features/records/pages/records_page.dart';
import 'package:movemind/app/shell/register_radial_menu.dart';
import 'package:movemind/features/records/widgets/quick_record_sheet.dart';
import 'package:movemind/features/water/pages/water_editor_page.dart';
import 'package:movemind/shared/widgets/metric_text.dart';

import '../test/meal_real_test_helpers.dart';
import '../test/meals_test_helpers.dart';
import '../test/records_test_helpers.dart';
import '../test/records_widget_helpers.dart';
import '../test/test_helpers.dart';
import '../test/profile_test_helpers.dart' show buildProfileStore;

class _HomeV2Meals extends FakeNutritionService {
  _HomeV2Meals(this.day);
  final DateTime day;
  bool fatGoal = true;
  String get date => recordDate(day);
  Json get targets => {
    'inicio': date,
    'fim': null,
    'caloriasKcal': 2100,
    'proteinasG': 130,
    'carboidratosDisponiveisG': 220,
    'gordurasG': fatGoal ? 65 : null,
  };
  Json get goals => {
    'dataReferencia': date,
    'versao': 1,
    'aplicavel': targets,
    'vigente': targets,
    'agendada': null,
  };
  @override
  Future<Json> summary([DateTime? date]) async {
    summaries++;
    Json progress(num consumed, num? target) => {
      'consumo': consumed,
      'alvo': target,
      'percentual': target == null ? null : consumed / target * 100,
      'parcial': false,
      'possuiEstimativas': false,
    };
    return {
      'data': recordDate(date ?? day),
      'quantidadeRegistros': 3,
      'totaisCompletos': true,
      'possuiEstimativas': false,
      'totais': [
        for (final entry in mealNutrients.entries)
          {
            'codigo': entry.key,
            'nome': entry.value.$1,
            'unidade': entry.value.$2,
            'quantidade': switch (entry.key) {
              'ENERGIA_KCAL' => 1450,
              'PROTEINAS_G' => 95,
              'CARBOIDRATO_DISPONIVEL_G' => 140,
              'GORDURAS_G' => 42,
              _ => 0,
            },
            'completo': true,
            'possuiTrace': false,
          },
      ],
      'metasAlimentares': targets,
      'progressoAlimentar': {
        'calorias': progress(1450, 2100),
        'proteinas': progress(95, 130),
        'carboidratosDisponiveis': progress(140, 220),
        'gorduras': progress(42, fatGoal ? 65 : null),
      },
    };
  }
}

/// Android fixture validation: no real credentials, Firebase, API, SQL or photos.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('Home V2 responsive Android and raised glass navigation', (
    tester,
  ) async {
    dotenv.loadFromString(
      envString: 'API_BASE_URL=https://fixtures.example.test',
    );
    final day = recordDay(brasiliaNow());
    final date = recordDate(day);
    final auth = buildAuthStore(
      storage: MemorySessionStorage()
        ..value = StoredSession(
          token: 'home-v2-synthetic',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      handler: (_) async => jsonResponse(envelope(sessionPayload())),
    );
    await auth.initialize();
    final app = buildAppProvider();
    await app.initialize();
    final home = buildHomeStore(
      auth,
      handler: (request) async => jsonResponse(
        envelope(switch (request.url.path) {
          '/api/v1/me' => {
            ...authPayload()['usuario'] as Map<String, dynamic>,
            'nomeSocial': 'Lucas',
          },
          '/api/v1/me/prioridades' => {
            'tipos': ['agua', 'sono'],
          },
          '/api/v1/me/registros/agua/resumo-diario' => homeWaterPayload(
            date: date,
            consumed: 1850,
            records: 7,
            period: homeGoalPayload(
              start: date,
              end: date,
              target: 2500,
              achieved: 1850,
              percentage: 74,
            ),
          ),
          '/api/v1/me/registros/sono/resumo' => homeSleepPayload(
            date: date,
            minutes: 460,
            periods: [
              homeGoalPayload(
                start: date,
                end: date,
                target: 480,
                achieved: 460,
                percentage: 95.83,
              ),
            ],
          ),
          _ => throw StateError('Unexpected Home fixture route'),
        }),
      ),
    );
    final service = _HomeV2Meals(day)
      ..saved = MealNutrition({
        ...mealTestPayload(),
        'descricao': 'Almoço',
        'dataHoraRegistro': '${date}T12:15:00',
      });
    final api = RecordTestApi();
    final records = buildRecordsStore(
      auth,
      handler: api.handle,
      meals: service,
      clock: () => day,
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
    final goals = NutritionGoalsStore(
      auth: auth,
      onSaved: () async {},
      service: ProfileService(
        ApiClient(
          baseUrl: 'https://fixtures.example.test',
          timeout: const Duration(seconds: 2),
          tokenProvider: () => auth.token,
          onUnauthorized: auth.handleUnauthorized,
          httpClient: MockClient(
            (_) async => jsonResponse(envelope(service.goals)),
          ),
        ),
      ),
    );
    final mode = ValueNotifier(ThemeMode.dark),
        scale = ValueNotifier(1.0),
        width = ValueNotifier(390.0);
    final bold = ValueNotifier(false);
    final captureKey = GlobalKey();
    addTearDown(auth.dispose);
    addTearDown(app.dispose);
    addTearDown(meals.dispose);
    addTearDown(goals.dispose);
    addTearDown(mode.dispose);
    addTearDown(scale.dispose);
    addTearDown(width.dispose);
    addTearDown(bold.dispose);
    await tester.pumpWidget(
      AppProviders(
        appProvider: app,
        authStore: auth,
        homeStore: home,
        recordsStore: records,
        realMealStore: meals,
        nutritionGoalsStore: goals,
        profileStore: buildProfileStore(auth),
        child: ListenableBuilder(
          listenable: Listenable.merge([mode, scale, width, bold]),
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
                    boldText: bold.value,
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
    expect(
      MealNutritionProgress.fromSummary(dashboard.nutrition!).calories.target,
      2100,
    );
    final scroll = find.byKey(const Key('home.scroll'));
    ScrollController controller() =>
        tester.widget<SingleChildScrollView>(scroll).controller!;
    Future<void> top() async {
      controller().jumpTo(0);
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder finder) async {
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
      await tester.pump(const Duration(milliseconds: 150));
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

    // Same gesture and duration as Stage 2, before screenshot readbacks.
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
      }, reportKey: 'homev2_scroll_${theme.name}');
    }
    final variants = <Map<String, Object>>[];
    final keyboardObservations = <Map<String, Object>>[];
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      for (final dp in [320.0, 360.0, 390.0, 430.0]) {
        for (final factor in [1.0, 1.25, 2.0]) {
          width.value = dp;
          scale.value = factor;
          bold.value = false;
          await tester.pumpAndSettle();
          await top();
          expect(tester.getSize(find.byType(AppShell)).width, dp);
          // Record the measured composition; do not impose the former breakpoint.
          final row = find
              .byKey(const Key('home.habits.row'))
              .evaluate()
              .isNotEmpty;
          if (factor == 1) {
            expect(row, isTrue, reason: 'Água/Sono devem caber lado a lado');
          }
          expect(
            find.byKey(Key(row ? 'home.habits.row' : 'home.habits.column')),
            findsOneWidget,
          );
          for (final metric in tester.widgetList<MetricText>(
            find.byType(MetricText),
          )) {
            expect(metric.text.contains('\n'), isFalse);
          }
          for (final domain in ['meal', 'water', 'sleep']) {
            await tester.ensureVisible(find.byKey(Key('home.quick.$domain')));
            await tester.pumpAndSettle();
            expect(
              tester.getSize(find.byKey(Key('home.quick.$domain'))).height,
              greaterThanOrEqualTo(48),
            );
            expect(tester.takeException(), isNull);
          }
          if (dp == 320 && factor == 2) {
            for (final domain in ['water', 'sleep']) {
              final metrics = find.descendant(
                of: find.byKey(Key('home.$domain.card')),
                matching: find.byType(MetricText),
              );
              expect(metrics, findsWidgets);
              final horizontalScrolls = find.descendant(
                of: metrics,
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is SingleChildScrollView &&
                      widget.scrollDirection == Axis.horizontal,
                ),
              );
              expect(
                horizontalScrolls,
                findsNothing,
                reason:
                    'As medidas usuais de $domain devem caber inteiras em 320dp/200%.',
              );
            }
          }
          await top();
          final suffix =
              '${theme.name}-${dp.round()}-${(factor * 100).round()}';
          await capture('home-top-$suffix');
          await tester.ensureVisible(
            find.byKey(const Key('home.latestMeal.open')),
          );
          await tester.pumpAndSettle();
          await capture('home-lower-$suffix');
          variants.add({
            'theme': theme.name,
            'widthDp': dp,
            'textScale': factor,
            'bold': false,
            'habitsRow': row,
          });
        }
      }
      width.value = 390;
      scale.value = 2;
      bold.value = true;
      await tester.pumpAndSettle();
      await top();
      await capture('home-top-${theme.name}-390-200-bold');
      await tester.ensureVisible(find.byKey(const Key('home.latestMeal.open')));
      await tester.pumpAndSettle();
      await capture('home-lower-${theme.name}-390-200-bold');
      variants.add({
        'theme': theme.name,
        'widthDp': 390,
        'textScale': 2,
        'bold': true,
      });
      scale.value = 1;
      bold.value = false;
      await tester.pumpAndSettle();
      await top();

      await tester.ensureVisible(find.byKey(const Key('home.quick-register')));
      await tester.pumpAndSettle();
      await capture('home-quick-${theme.name}');
      await tester.ensureVisible(find.byKey(const Key('home.inspiration')));
      await tester.pumpAndSettle();
      await capture('home-inspiration-${theme.name}');
      await top();
      // The protruding circular top must remain inside the actual hit region.
      final registrar = tester.getRect(
        find.byKey(const Key('home.nav.Registrar')),
      );
      final glass = tester.getRect(
        find.byKey(const Key('app.navigation.glass')),
      );
      final raisedTap = Offset(registrar.center.dx, registrar.top + 8);
      expect(registrar.width, 64);
      expect(raisedTap.dy, lessThan(glass.top));
      await tester.tapAt(raisedTap);
      await tester.pumpAndSettle();
      expect(find.byType(RegisterRadialMenu), findsOneWidget);
      await capture('register-radial-${theme.name}');
      await tap(find.byKey(const Key('register.radial.more')));
      expect(find.byType(QuickRecordSheet), findsOneWidget);
      await capture('register-others-${theme.name}');
      await tap(find.byTooltip('Fechar'));
      await tap(find.byKey(const Key('home.nav.Registrar')));
      await tap(find.byKey(const Key('register.radial.water')));
      expect(find.byType(WaterEditorPage), findsOneWidget);
      await back();
      expect(find.byType(HomePage), findsOneWidget);

      await tap(find.byKey(const Key('home.water.review')));
      expect(find.byType(RecordsModulePage), findsOneWidget);
      expect(find.byType(AppNavigation), findsNothing);
      await capture('module-water-${theme.name}');
      await back();

      // A missing optional target exposes the real protected goals route.
      service.fatGoal = false;
      await meals.loadSummary(force: true, date: day);
      await tester.pumpAndSettle();
      await tap(find.byKey(const Key('home.meal.goals')));
      expect(find.byType(FoodGoalsEditorPage), findsOneWidget);
      await capture('food-goals-${theme.name}-100');
      width.value = 320;
      scale.value = 2;
      await tester.pumpAndSettle();
      await capture('food-goals-${theme.name}-320-200');
      await tester.ensureVisible(
        find.byKey(const ValueKey('profile.editor.save')),
      );
      await tester.pumpAndSettle();
      await capture('food-goals-lower-${theme.name}-320-200');
      expect(tester.takeException(), isNull);
      width.value = 390;
      scale.value = 1;
      await tester.pumpAndSettle();
      final firstField = find.byKey(
        const ValueKey('profile.food-goals.field.0'),
      );
      await tester.ensureVisible(firstField);
      await tester.pumpAndSettle();
      // A real tap uses Android's text-input connection. Never inject a keyboard
      // inset or test text here; focusing alone must not make the draft dirty.
      await tester.tap(firstField);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 600));
      final fieldContext = tester.element(firstField);
      final keyboardInset = MediaQuery.viewInsetsOf(fieldContext).bottom;
      keyboardObservations.add({
        'theme': theme.name,
        'widthDp': 390,
        'textScale': 1,
        'insetDp': keyboardInset,
        'observed': keyboardInset > 0,
      });
      await capture('food-goals-keyboard-${theme.name}');
      FocusScope.of(fieldContext).unfocus();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 600));
      await back();
      width.value = 390;
      scale.value = 1;
      service.fatGoal = true;
      await meals.loadSummary(force: true, date: day);
      await tester.pumpAndSettle();
    }
    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['homev2_run'] = {
      'buildMode': kProfileMode ? 'profile' : 'debug',
      'fixturesOnly': true,
      'realApiOrAuth': false,
      'talkBackManualValidated': false,
      'nativeKeyboardObserved': keyboardObservations.every(
        (item) => item['observed'] == true,
      ),
      'nativeKeyboardObservations': keyboardObservations,
      'nativeKeyboardTextEntryValidated': false,
      'physicalDeviceValidated': false,
      'screenshotMethod':
          'Android Flutter RepaintBoundary 2x; system bars excluded',
      'variants': variants,
      'raisedRegistrarAndReturn': 'passed',
      'protectedModuleAndFoodGoals': 'passed',
      'fixtureDay': date,
    };
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
