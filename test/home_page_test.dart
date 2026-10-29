import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/shell/app_shell.dart';
import 'package:movemind/features/profile/pages/profile_page.dart';
import 'package:movemind/features/profile/pages/settings_page.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/pages/login_page.dart';
import 'package:movemind/features/auth/pages/session_expired_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/features/home/providers/home_store.dart';
import 'package:movemind/features/home/models/home_greeting.dart';
import 'package:movemind/features/home/widgets/home_habit_cards.dart';
import 'package:movemind/features/meals/providers/meal_store.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/widgets/meal_home_summary.dart';
import 'package:movemind/features/records/models/record_editor_outcome.dart';
import 'package:movemind/features/records/models/record_models.dart';
import 'package:movemind/features/records/models/record_review_request.dart';

import 'meal_real_test_helpers.dart';
import 'meals_test_helpers.dart';
import 'test_helpers.dart';
import 'profile_test_helpers.dart';
import 'records_test_helpers.dart';

Object _payload(
  http.Request request, {
  List<String> priorities = const ['agua', 'sono'],
  Map<String, dynamic>? water,
  Map<String, dynamic>? sleep,
}) => switch (request.url.path) {
  '/api/v1/me' => {
    ...authPayload()['usuario'] as Map<String, dynamic>,
    'nomeSocial': 'Cris',
  },
  '/api/v1/me/prioridades' => {'tipos': priorities},
  '/api/v1/me/registros/agua/resumo-diario' => water ?? homeWaterPayload(),
  '/api/v1/me/registros/sono/resumo' => sleep ?? homeSleepPayload(),
  _ => throw StateError('Unexpected Home request: ${request.url}'),
};

Future<({AuthStore auth, HomeStore home})> _pump(
  WidgetTester tester, {
  double width = 390,
  double scale = 1,
  bool boldText = false,
  Brightness brightness = Brightness.dark,
  bool protectedApp = false,
  bool settle = true,
  DateTime Function()? clock,
  _HomeNutritionService? nutrition,
  ValueChanged<RouteSettings>? onRoute,
  RecordEditorOutcome? routeResult,
  Future<http.Response> Function(http.Request)? handler,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final auth = buildAuthStore(
    storage: MemorySessionStorage()
      ..value = StoredSession(
        token: 'saved-token',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    handler: (_) async => jsonResponse(envelope(sessionPayload())),
  );
  await auth.initialize();
  addTearDown(auth.dispose);
  final app = buildAppProvider(
    storage: MemoryThemeStorage(value: brightness.name),
  );
  await app.initialize();
  addTearDown(app.dispose);
  final home = buildHomeStore(
    auth,
    handler:
        handler ?? (request) async => jsonResponse(envelope(_payload(request))),
  );
  final meals = MealStore(
    service: nutrition ?? _HomeNutritionService(),
    auth: auth,
    storage: MemoryMealStorage(),
    picker: TestMealPicker(),
    normalizer: TestMealNormalizer(),
    onMutation: () async {},
  );
  addTearDown(meals.dispose);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('home.capture'),
      child: AppProviders(
        appProvider: app,
        authStore: auth,
        realMealStore: meals,
        homeStore: home,
        recordsStore: buildRecordsStore(
          auth,
          handler: (_) async => jsonResponse(envelope(recordPagePayload([]))),
        ),
        profileStore: buildProfileStore(auth),
        child: protectedApp
            ? const MyApp()
            : MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: brightness == Brightness.dark
                    ? ThemeMode.dark
                    : ThemeMode.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    boldText: boldText,
                    disableAnimations: true,
                    padding: const EdgeInsets.only(top: 24, bottom: 24),
                  ),
                  child: child!,
                ),
                onGenerateRoute: (settings) {
                  onRoute?.call(settings);
                  return MaterialPageRoute<Object?>(
                    settings: settings,
                    builder: (context) => Scaffold(
                      appBar: AppBar(title: const Text('Destino de teste')),
                      body: Center(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context, routeResult),
                          child: const Text('Concluir'),
                        ),
                      ),
                    ),
                  );
                },
                home: clock == null ? const AppShell() : HomePage(clock: clock),
              ),
      ),
    ),
  );
  if (protectedApp) await tester.pump(const Duration(milliseconds: 400));
  if (settle) await tester.pumpAndSettle();
  return (auth: auth, home: home);
}

Future<void> _render(WidgetTester tester, String filename) async {
  final directory = Platform.environment['HOME_RENDER_DIR'];
  if (directory == null) return;
  // Aguarda o decode dos assets antes da captura opcional do widget de teste.
  final context = tester.element(find.byType(HomePage));
  final providers = tester.allWidgets
      .whereType<Image>()
      .map((image) => image.image)
      .toSet();
  await tester.runAsync(
    () => Future.wait(
      providers.map((provider) => precacheImage(provider, context)),
    ),
  );
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('home.capture')),
    );
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory(directory).create(recursive: true);
    await File(
      '$directory/$filename',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _renderFullPage(WidgetTester tester, String filename) async {
  if (Platform.environment['HOME_RENDER_DIR'] == null) return;
  final originalSize = tester.view.physicalSize;
  final scroll = tester.widget<SingleChildScrollView>(
    find.byKey(const Key('home.scroll')),
  );
  final controller = scroll.controller!;
  final extraHeight = controller.position.maxScrollExtent;
  try {
    // Expande só o viewport da captura; a composição usa a mesma largura.
    tester.view.physicalSize = Size(
      originalSize.width,
      originalSize.height + extraHeight.ceil() + 1,
    );
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    await _render(tester, filename);
  } finally {
    tester.view.physicalSize = originalSize;
    await tester.pumpAndSettle();
  }
}

Future<void> _pullToRefresh(WidgetTester tester) async {
  await tester.drag(find.byKey(const Key('home.scroll')), const Offset(0, 350));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _expectCompleteTapTargets(WidgetTester tester) async {
  final originalSize = tester.view.physicalSize;
  final controller = tester
      .widget<SingleChildScrollView>(find.byKey(const Key('home.scroll')))
      .controller!;
  try {
    // O guideline mede os nós semânticos já recortados pelo viewport. Mantém
    // largura/escala e expande só a altura para inspecionar cada alvo inteiro,
    // sem confundir um botão parcialmente rolado com um controle menor que 48dp.
    tester.view.physicalSize = Size(
      originalSize.width,
      originalSize.height + controller.position.maxScrollExtent.ceil() + 1,
    );
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(tester.takeException(), isNull);
  } finally {
    tester.view.physicalSize = originalSize;
    await tester.pumpAndSettle();
  }
}

class _HomeNutritionService extends FakeNutritionService {
  _HomeNutritionService({Map<String, dynamic>? value})
    : value =
          value ??
          {
            'quantidadeRegistros': 1,
            'totais': mealTestPayload()['totais'],
            'totaisCompletos': true,
            'possuiEstimativas': false,
          };

  Map<String, dynamic> value;
  Object? summaryError;

  @override
  Future<Map<String, dynamic>> summary([DateTime? date]) async {
    summaries++;
    if (summaryError != null) throw summaryError!;
    return {...value, 'data': recordDate(date ?? DateTime.utc(2026, 10, 2))};
  }
}

class _SavedRecord implements HabitRecord {
  const _SavedRecord(this.habit);
  @override
  final RecordHabit habit;
  @override
  int get id => 123;
  @override
  int get origin => 1;
  @override
  String? get notes => null;
  @override
  DateTime get dateTime => DateTime.utc(2026, 10, 2, 12);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    for (final (family, paths) in [
      (
        'Montserrat',
        [
          'assets/fonts/montserrat/Montserrat-SemiBold.ttf',
          'assets/fonts/montserrat/Montserrat-Bold.ttf',
        ],
      ),
      (
        'BeVietnamPro',
        [
          'assets/fonts/be-vietnam-pro/BeVietnamPro-Regular.ttf',
          'assets/fonts/be-vietnam-pro/BeVietnamPro-Medium.ttf',
          'assets/fonts/be-vietnam-pro/BeVietnamPro-SemiBold.ttf',
        ],
      ),
    ]) {
      final loader = FontLoader(family);
      for (final path in paths) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
  });
  setUp(
    () => dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nDEBUG_SCREENS=false',
    ),
  );

  testWidgets(
    'three independent summaries replace the repeated hero composition',
    (tester) async {
      final result = await _pump(tester);
      expect(result.home.status, HomeStatus.ready);
      expect(
        find.textContaining(RegExp(r'(Bom dia|Boa tarde|Boa noite), Cris')),
        findsOneWidget,
      );
      expect(find.text('Sexta-feira'), findsOneWidget);
      expect(find.text('2 de outubro'), findsOneWidget);
      expect(find.byType(HomeWaterCard), findsOneWidget);
      expect(find.byType(HomeSleepCard), findsOneWidget);
      expect(find.byType(MealHomeSummary), findsOneWidget);
      expect(find.text('1,69 L'), findsOneWidget);
      expect(find.text('6h 45min'), findsOneWidget);
      expect(find.text('Ver resumo de hoje'), findsNothing);
      expect(find.text('Resumo de hoje'), findsNothing);
      expect(find.text('Ver insights'), findsNothing);
      expect(find.text('Referência padrão'), findsNothing);
      expect(find.text('Meta com referência padrão'), findsNothing);
      expect(find.text('Meta configurada'), findsNothing);
      expect(find.byKey(const Key('home.pending.Mais')), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const Key('home.meal.card'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('home.water.card'))).dy,
        ),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('home.water.card'))).dy,
        tester.getTopLeft(find.byKey(const Key('home.sleep.card'))).dy,
      );
      expect(find.byKey(const Key('home.habits.row')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('greeting uses first display name and exact Brasília boundaries', () {
    for (final (hour, text) in [
      (0, 'Boa noite'),
      (4, 'Boa noite'),
      (5, 'Bom dia'),
      (11, 'Bom dia'),
      (12, 'Boa tarde'),
      (17, 'Boa tarde'),
      (18, 'Boa noite'),
      (23, 'Boa noite'),
    ]) {
      final time = DateTime.utc(2026, 10, 2, hour);
      expect(HomeGreeting.text(time, '  Cris   Santos  '), '$text, Cris');
      expect(HomeGreeting.text(time, null), '$text!');
      expect(HomeGreeting.nextBoundary(time).isAfter(time), isTrue);
    }
    expect(HomeGreeting.text(DateTime.utc(2026, 10, 2, 10), '   '), 'Bom dia!');
    expect(
      HomeGreeting.nextBoundary(DateTime.utc(2026, 10, 2, 23)),
      DateTime.utc(2026, 10, 3, 5),
    );
  });

  testWidgets('greeting updates at the next boundary and on resume', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 10, 2, 11, 59, 59);
    await _pump(tester, clock: () => now);
    expect(find.text('Bom dia, Cris'), findsOneWidget);
    now = DateTime.utc(2026, 10, 2, 12);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Boa tarde, Cris'), findsOneWidget);
    now = DateTime.utc(2026, 10, 2, 18);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Boa noite, Cris'), findsOneWidget);
  });

  testWidgets(
    'latest meal opens detail, loads its private photo on demand and tolerates photo failure',
    (tester) async {
      final service = _HomeNutritionService()
        ..saved = MealNutrition({
          ...mealTestPayload(),
          'dataHoraRegistro': '2026-10-02T12:15:00',
          'possuiFoto': true,
        });
      RouteSettings? route;
      await _pump(tester, nutrition: service, onRoute: (r) => route = r);
      expect(service.lastPageSize, 1);
      expect(service.lastRange?.start, DateTime.utc(2026, 10, 2));
      expect(service.photos, 0); // Last meal is below the initial viewport.
      final latest = find.byKey(const Key('home.latestMeal.open'));
      await tester.ensureVisible(latest);
      await tester.pumpAndSettle();
      expect(service.photos, greaterThan(0));
      expect(find.byTooltip('Atualizar foto da refeição'), findsOneWidget);
      expect(find.byKey(const Key('home.water.card')), findsOneWidget);
      await tester.tap(latest);
      await tester.pumpAndSettle();
      expect(route?.name, AppRoutes.mealDetail);
      expect(route?.arguments, 77);
    },
  );

  testWidgets(
    'empty latest meal is omitted; a list failure has independent retry',
    (tester) async {
      final service = _HomeNutritionService(
        value: {
          'quantidadeRegistros': 0,
          'totais': mealTestPayload()['totais'],
          'totaisCompletos': false,
          'possuiEstimativas': false,
        },
      );
      await _pump(tester, nutrition: service);
      expect(find.text('Última refeição'), findsNothing);
      expect(service.historyReads, 0);
      service.value['quantidadeRegistros'] = 1;
      service.historyError = mealTimeout;
      await _pullToRefresh(tester);
      await tester.pumpAndSettle();
      final retry = find.byKey(const Key('home.latestMeal.retry'));
      expect(retry, findsOneWidget);
      service.historyError = null;
      service.saved = MealNutrition({
        ...mealTestPayload(),
        'dataHoraRegistro': '2026-10-02T12:15:00',
      });
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home.latestMeal.open')), findsOneWidget);
      expect(service.saves, 0);
    },
  );

  for (final priorities in [
    <String>[],
    ['agua'],
    ['sono'],
  ]) {
    testWidgets('priorities $priorities do not hide any Home domain', (
      tester,
    ) async {
      final methods = <String>[];
      await _pump(
        tester,
        handler: (request) async {
          methods.add(request.method);
          return jsonResponse(
            envelope(_payload(request, priorities: priorities)),
          );
        },
      );
      for (final id in ['water', 'sleep', 'meal']) {
        expect(find.byKey(Key('home.$id.card')), findsOneWidget);
        expect(find.byKey(Key('home.quick.$id')), findsOneWidget);
      }
      expect(find.text('Sugestões para começar'), findsNothing);
      expect(methods, everyElement('GET'));
    });
  }

  testWidgets('weekly and mixed goals preserve API totals and percentages', (
    tester,
  ) async {
    await _pump(
      tester,
      handler: (request) async => jsonResponse(
        envelope(
          _payload(
            request,
            water: homeWaterPayload(
              period: homeGoalPayload(
                start: '2026-09-27',
                end: '2026-10-03',
                periodicity: 'mista',
                achieved: 3400,
                target: 14000,
                percentage: 128.17,
              ),
            ),
            sleep: homeSleepPayload(
              dailyGoal: null,
              periods: [
                homeGoalPayload(
                  start: '2026-09-27',
                  end: '2026-10-03',
                  periodicity: 'semanal',
                  achieved: 1230,
                  target: 3360,
                  percentage: 136.61,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Meta mista · 128,2%'), findsOneWidget);
    expect(find.text('Meta semanal · 136,6%'), findsOneWidget);
    expect(find.text('3,4 L / 14 L'), findsOneWidget);
    expect(find.text('20h 30min / 56h'), findsOneWidget);
    expect(find.text('27/09 a 03/10'), findsNWidgets(2));
    final water = find.byKey(const Key('home.water.card'));
    final sleep = find.byKey(const Key('home.sleep.card'));
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.descendant(
              of: water,
              matching: find.byType(LinearProgressIndicator),
            ),
          )
          .value,
      1,
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.descendant(
              of: sleep,
              matching: find.byType(LinearProgressIndicator),
            ),
          )
          .value,
      1,
    );
  });

  testWidgets(
    'default goal references are disclosed without relabeling configured goals',
    (tester) async {
      await _pump(
        tester,
        handler: (request) async => jsonResponse(
          envelope(
            _payload(
              request,
              water: homeWaterPayload(
                period: homeGoalPayload(
                  configured: false,
                  defaultApplied: true,
                ),
              ),
              sleep: homeSleepPayload(
                periods: [
                  homeGoalPayload(
                    target: 480,
                    achieved: 405,
                    configured: true,
                    defaultApplied: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('home.water.card')),
          matching: find.text('Referência padrão'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('home.sleep.card')),
          matching: find.text('Meta com referência padrão'),
        ),
        findsOneWidget,
      );
      expect(find.text('Meta configurada'), findsNothing);
    },
  );

  testWidgets('goals outside the displayed day never produce progress', (
    tester,
  ) async {
    await _pump(
      tester,
      handler: (request) async => jsonResponse(
        envelope(
          _payload(
            request,
            water: homeWaterPayload(
              period: homeGoalPayload(
                start: '2026-10-03',
                end: '2026-10-03',
                percentage: 90,
              ),
            ),
            sleep: homeSleepPayload(
              periods: [
                homeGoalPayload(
                  start: '2026-10-03',
                  end: '2026-10-03',
                  percentage: 90,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('1,69 L'), findsOneWidget);
    expect(find.text('6h 45min'), findsOneWidget);
    expect(find.text('Sem meta disponível para este dia'), findsNWidgets(2));
    for (final domain in ['water', 'sleep']) {
      final bar = tester.widget<LinearProgressIndicator>(
        find.descendant(
          of: find.byKey(Key('home.$domain.card')),
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      expect(
        bar.value,
        0,
      ); // Trilha neutra, sem progresso de uma meta inválida.
    }
  });

  testWidgets('meal-only data has no misleading global empty state', (
    tester,
  ) async {
    await _pump(
      tester,
      handler: (request) async => jsonResponse(
        envelope(
          _payload(
            request,
            water: homeWaterPayload(consumed: 0, records: 0),
            sleep: homeSleepPayload(minutes: 0, records: 0),
          ),
        ),
      ),
    );
    expect(find.text('Que tal um gole?'), findsOneWidget);
    expect(find.text('Como foi seu sono?'), findsOneWidget);
    expect(find.text('1 refeição registrada no dia'), findsOneWidget);
    expect(find.text('Ainda sem registros hoje'), findsNothing);
    expect(find.text('Seu dia começa com um registro.'), findsNothing);
  });

  testWidgets('empty states remain specific to each domain', (tester) async {
    await _pump(
      tester,
      nutrition: _HomeNutritionService(
        value: {
          'quantidadeRegistros': 0,
          'totais': <Object>[],
          'totaisCompletos': true,
          'possuiEstimativas': false,
        },
      ),
      handler: (request) async => jsonResponse(
        envelope(
          _payload(
            request,
            water: homeWaterPayload(consumed: 0, records: 0),
            sleep: homeSleepPayload(minutes: 0, records: 0),
          ),
        ),
      ),
    );
    expect(find.text('Que tal um gole?'), findsOneWidget);
    expect(find.text('Como foi seu sono?'), findsOneWidget);
    expect(find.text('Seu primeiro registro começa aqui'), findsOneWidget);
    expect(find.text('Fazer primeiro registro'), findsNWidgets(3));
    expect(find.byKey(const Key('nutrition.graph.row')), findsNothing);
    expect(find.text('0 L'), findsNothing);
    expect(find.text('0min'), findsNothing);
  });

  testWidgets(
    'partial nutrition keeps estimates and absent nutrients explicit',
    (tester) async {
      await _pump(
        tester,
        nutrition: _HomeNutritionService(
          value: {
            'quantidadeRegistros': 2,
            'totais': [
              {
                'codigo': 'ENERGIA_KCAL',
                'nome': 'Energia',
                'unidade': 'kcal',
                'quantidade': 380,
                'completo': false,
                'possuiTrace': false,
              },
            ],
            'totaisCompletos': false,
            'possuiEstimativas': true,
          },
        ),
      );
      expect(find.text('2 refeições registradas no dia'), findsOneWidget);
      expect(find.text('Resumo parcial · Inclui estimativas'), findsOneWidget);
      expect(find.text('— g'), findsNWidgets(3));
      expect(find.textContaining('restantes'), findsNothing);
    },
  );

  testWidgets('initial loading does not invent metrics or repeat requests', (
    tester,
  ) async {
    final gate = Completer<http.Response>();
    var waterCalls = 0;
    final result = await _pump(
      tester,
      settle: false,
      handler: (request) async {
        if (request.url.path.endsWith('resumo-diario')) {
          waterCalls++;
          return gate.future;
        }
        return jsonResponse(envelope(_payload(request)));
      },
    );
    await tester.pump();
    expect(result.home.status, HomeStatus.loading);
    expect(find.text('Carregando água…'), findsOneWidget);
    expect(find.text('Carregando sono…'), findsOneWidget);
    expect(find.text('1,69 L'), findsNothing);
    await _pullToRefresh(tester);
    expect(waterCalls, 1);
    gate.complete(jsonResponse(envelope(homeWaterPayload())));
    await tester.pumpAndSettle();
    expect(result.home.status, HomeStatus.ready);
  });

  testWidgets('refresh preserves same-day snapshot and coalesces requests', (
    tester,
  ) async {
    var refreshing = false;
    var waterCalls = 0;
    final gate = Completer<http.Response>();
    final result = await _pump(
      tester,
      handler: (request) async {
        if (request.url.path.endsWith('resumo-diario')) {
          waterCalls++;
          if (refreshing) return gate.future;
        }
        return jsonResponse(envelope(_payload(request)));
      },
    );
    refreshing = true;
    await _pullToRefresh(tester);
    expect(result.home.status, HomeStatus.loading);
    expect(find.text('1,69 L'), findsOneWidget);
    expect(find.text('Atualizando…'), findsWidgets);
    expect(waterCalls, 2);
    await _pullToRefresh(tester);
    expect(waterCalls, 2);
    gate.complete(
      jsonResponse(
        envelope(
          homeWaterPayload(
            consumed: 1900,
            period: homeGoalPayload(achieved: 1900, percentage: 82.61),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1,9 L'), findsOneWidget);
    expect(waterCalls, 2);
  });

  testWidgets('water failure preserves sleep and meals and retry only reads', (
    tester,
  ) async {
    var fail = false;
    final methods = <String>[];
    await _pump(
      tester,
      handler: (request) async {
        methods.add(request.method);
        if (fail && request.url.path.endsWith('resumo-diario')) {
          return jsonResponse(envelope(null, success: false), status: 503);
        }
        return jsonResponse(envelope(_payload(request)));
      },
    );
    fail = true;
    await _pullToRefresh(tester);
    await tester.pumpAndSettle();
    expect(find.text('1,69 L'), findsOneWidget);
    expect(find.text('6h 45min'), findsOneWidget);
    expect(find.text('1 refeição registrada no dia'), findsOneWidget);
    expect(find.textContaining('Atualização pendente.'), findsOneWidget);
    expect(find.byKey(const Key('home.water.retry')), findsOneWidget);
    fail = false;
    await tester.ensureVisible(find.byKey(const Key('home.water.retry')));
    await tester.tap(find.byKey(const Key('home.water.retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home.water.retry')), findsNothing);
    expect(methods, everyElement('GET'));
  });

  testWidgets(
    'meal refresh failure preserves the snapshot and its retry recovers',
    (tester) async {
      final nutrition = _HomeNutritionService();
      await _pump(tester, nutrition: nutrition);
      nutrition.summaryError = mealTimeout;
      await _pullToRefresh(tester);
      await tester.pumpAndSettle();
      expect(find.text('1,69 L'), findsOneWidget);
      expect(find.text('6h 45min'), findsOneWidget);
      expect(find.text('1 refeição registrada no dia'), findsOneWidget);
      expect(find.byKey(const Key('home.meal.retry')), findsOneWidget);
      nutrition.summaryError = null;
      await tester.ensureVisible(find.byKey(const Key('home.meal.retry')));
      await tester.tap(find.byKey(const Key('home.meal.retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home.meal.retry')), findsNothing);
      expect(nutrition.saves, 0);
    },
  );

  for (final (id, habit) in [
    ('water', RecordHabit.water),
    ('sleep', RecordHabit.sleep),
    ('meal', RecordHabit.meal),
  ]) {
    testWidgets('$id body opens the domain review with the API day', (
      tester,
    ) async {
      RouteSettings? route;
      await _pump(tester, onRoute: (value) => route = value);
      final review = find.byKey(Key('home.$id.review'));
      await tester.ensureVisible(review);
      await tester.tap(review);
      await tester.pumpAndSettle();
      expect(route?.name, switch (habit) {
        RecordHabit.water => AppRoutes.waterRecords,
        RecordHabit.sleep => AppRoutes.sleepRecords,
        RecordHabit.meal => AppRoutes.mealRecords,
      });
      final request = route!.arguments! as RecordReviewRequest;
      expect(request.habit, habit);
      expect(recordDate(request.date), '2026-10-02');
      expect(find.text('Destino de teste'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (id, routeName, habit) in [
    ('water', AppRoutes.waterEditor, RecordHabit.water),
    ('sleep', AppRoutes.sleepEditor, RecordHabit.sleep),
  ]) {
    testWidgets(
      '$id register action opens editor and preserves save feedback',
      (tester) async {
        RouteSettings? route;
        await _pump(
          tester,
          onRoute: (value) => route = value,
          routeResult: RecordEditorOutcome(
            record: _SavedRecord(habit),
            created: true,
          ),
        );
        final action = find.byKey(Key('home.quick.$id'));
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(route?.name, routeName);
        await tester.tap(find.text('Concluir'));
        await tester.pumpAndSettle();
        expect(find.text('Registro salvo.'), findsOneWidget);
        expect(find.byType(HomePage), findsOneWidget);
        expect(
          find.text('Desfazer'),
          habit == RecordHabit.water ? findsOneWidget : findsNothing,
        );
      },
    );
  }

  testWidgets('meal register opens the real meal entry route', (tester) async {
    RouteSettings? route;
    await _pump(tester, onRoute: (value) => route = value);
    await tester.ensureVisible(find.byKey(const Key('home.quick.meal')));
    await tester.tap(find.byKey(const Key('home.quick.meal')));
    await tester.pumpAndSettle();
    expect(route?.name, AppRoutes.mealEntry);
  });

  testWidgets('Profile keeps the session and back returns to Home', (
    tester,
  ) async {
    final result = await _pump(tester, protectedApp: true);
    await tester.tap(find.byKey(const Key('home.nav.Perfil')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(result.auth.status, AuthStatus.authenticated);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('Insights and notifications retain their unavailable dialog', (
    tester,
  ) async {
    final methods = <String>[];
    await _pump(
      tester,
      handler: (request) async {
        methods.add(request.method);
        return jsonResponse(envelope(_payload(request)));
      },
    );
    final initialCalls = methods.length;
    for (final action in [
      find.byKey(const Key('home.nav.Insights')),
      find.byTooltip('Notificações'),
    ]) {
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('Ainda não implementado'), findsOneWidget);
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
    }
    expect(methods.length, initialCalls);
    expect(methods, everyElement('GET'));
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('401 closes protected pages, dialogs and previous Home data', (
    tester,
  ) async {
    var unauthorized = false;
    final result = await _pump(
      tester,
      protectedApp: true,
      handler: (request) async {
        if (unauthorized && request.url.path.endsWith('/prioridades')) {
          return http.Response('', 401);
        }
        return jsonResponse(envelope(_payload(request)));
      },
    );
    await tester.tap(find.byKey(const Key('home.nav.Perfil')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.settings')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.logout')));
    await tester.tap(find.byKey(const Key('settings.logout')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings.logout.dialog')), findsOneWidget);
    unauthorized = true;
    await result.home.refresh();
    await tester.pumpAndSettle();
    expect(find.byType(SessionExpiredPage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byKey(const Key('settings.logout.dialog')), findsNothing);
    expect(result.home.data, isNull);
    await tester.tap(find.text('Entrar novamente'));
    await tester.pumpAndSettle();
    Navigator.of(
      tester.element(find.byType(LoginPage)),
    ).pushNamed(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsNothing);
    expect(find.byType(LoginPage), findsWidgets);
  });

  testWidgets(
    'resume adopts the API day and requests sleep for that exact day',
    (tester) async {
      var nextDay = false;
      final sleepDates = <Map<String, String>>[];
      await _pump(
        tester,
        handler: (request) async {
          final date = nextDay ? '2026-10-03' : '2026-10-02';
          if (request.url.path.endsWith('/sono/resumo')) {
            sleepDates.add(request.url.queryParameters);
          }
          return jsonResponse(
            envelope(
              _payload(
                request,
                water: homeWaterPayload(date: date),
                sleep: homeSleepPayload(date: date),
              ),
            ),
          );
        },
      );
      nextDay = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Sábado'), findsOneWidget);
      expect(find.text('3 de outubro'), findsOneWidget);
      expect(sleepDates.last['inicio'], '2026-10-03');
      expect(sleepDates.last['fim'], '2026-10-03');
    },
  );

  for (final brightness in Brightness.values) {
    for (final width in [320.0, 360.0, 390.0, 430.0]) {
      for (final scale in [1.0, 1.25, 2.0]) {
        testWidgets(
          '${brightness.name} ${width.toInt()}dp text $scale keeps all cards and controls accessible',
          (tester) async {
            await _pump(
              tester,
              brightness: brightness,
              width: width,
              scale: scale,
              boldText: scale == 2,
            );
            expect(tester.takeException(), isNull);
            // A decisão considera o texto real, e não apenas um breakpoint.
            // Em largura reduzida ou escala alta a promoção é obrigatória.
            if (scale == 2) {
              expect(
                find.byKey(const Key('home.habits.column')),
                findsOneWidget,
              );
            } else {
              expect(
                find.byWidgetPredicate(
                  (widget) =>
                      widget.key == const Key('home.habits.row') ||
                      widget.key == const Key('home.habits.column'),
                ),
                findsOneWidget,
              );
            }
            if (width == 390 && scale == 1) {
              await _renderFullPage(tester, 'home-${brightness.name}-full.png');
            }
            final semantics = tester.ensureSemantics();
            for (final id in ['water', 'sleep', 'meal']) {
              final action = find.byKey(Key('home.quick.$id'));
              await tester.ensureVisible(action);
              await tester.pumpAndSettle();
              expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
              expect(tester.takeException(), isNull);
              await expectLater(
                tester,
                meetsGuideline(labeledTapTargetGuideline),
              );
            }
            await _expectCompleteTapTargets(tester);
            await tester.tap(find.byKey(const Key('home.nav.Hoje')));
            await tester.pumpAndSettle();
            expect(
              tester
                  .widget<SingleChildScrollView>(
                    find.byKey(const Key('home.scroll')),
                  )
                  .controller!
                  .offset,
              0,
            );
            semantics.dispose();
          },
        );
      }
    }
  }
}
