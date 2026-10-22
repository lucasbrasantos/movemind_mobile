import 'meal_real_test_helpers.dart';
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
import 'package:movemind/features/home/widgets/home_summary.dart';

import 'test_helpers.dart';
import 'profile_test_helpers.dart';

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
  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('home.capture'),
      child: AppProviders(
        appProvider: app,
        authStore: auth,
        realMealStore: buildRealMealStore(auth),
        homeStore: home,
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
                home: const AppShell(),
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
    'real summary values and name replace mockup numbers; hero opens the summary',
    (tester) async {
      final result = await _pump(tester);
      expect(result.home.status, HomeStatus.ready);
      expect(find.text('Olá, Cris'), findsOneWidget);
      expect(find.text('Hoje, 2 de outubro'), findsOneWidget);
      expect(find.text('1,69 L'), findsNWidgets(2));
      expect(find.text('6 h 45 min'), findsNWidgets(2));
      expect(find.text('64%'), findsNothing);
      expect(find.text('3 de 5 ações essenciais'), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      await tester.tap(find.text('Ver resumo de hoje'));
      await tester.pumpAndSettle();
      final scroll = tester.widget<SingleChildScrollView>(
        find.byKey(const Key('home.scroll')),
      );
      expect(scroll.controller!.offset, greaterThan(0));
      expect(find.text('1,69 L de 2,3 L no período'), findsOneWidget);
      expect(find.text('6 h 45 min de 8 h no período'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final type in ['agua', 'sono']) {
    testWidgets(
      '$type priority controls presence of quick cards and summaries',
      (tester) async {
        await _pump(
          tester,
          handler: (request) async =>
              jsonResponse(envelope(_payload(request, priorities: [type]))),
        );
        expect(find.byKey(Key('home.quick.$type')), findsOneWidget);
        expect(
          find.byKey(Key('home.quick.${type == 'agua' ? 'sono' : 'agua'}')),
          findsNothing,
        );
        expect(
          find.text(type == 'agua' ? 'Sono iniciado hoje' : 'Água hoje'),
          findsNothing,
        );
        expect(find.text('Sugestões para começar'), findsNothing);
      },
    );
  }

  testWidgets('unconfigured priorities show clearly identified suggestions', (
    tester,
  ) async {
    final methods = <String>[];
    await _pump(
      tester,
      handler: (request) async {
        methods.add(request.method);
        return jsonResponse(envelope(_payload(request, priorities: [])));
      },
    );
    expect(find.text('Sugestões para começar'), findsOneWidget);
    expect(find.text('Sugestão'), findsNWidgets(2));
    expect(find.byKey(const Key('home.quick.agua')), findsOneWidget);
    expect(find.byKey(const Key('home.quick.sono')), findsOneWidget);
    expect(methods, everyElement('GET'));
  });

  testWidgets(
    'weekly and mixed goals use their own totals and API percentages',
    (tester) async {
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
                  percentage: 28.17,
                  defaultApplied: true,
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
                    percentage: 36.61,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Meta do período'), findsOneWidget);
      expect(find.text('Meta semanal'), findsOneWidget);
      expect(find.text('Meta diária'), findsNothing);
      expect(find.text('27/09 a 03/10'), findsNWidgets(2));
      expect(find.text('3,4 L de 14 L no período'), findsOneWidget);
      expect(find.text('20 h 30 min de 56 h no período'), findsOneWidget);
      expect(find.text('28,2% da meta'), findsOneWidget);
      expect(find.text('Meta com referência padrão'), findsOneWidget);
    },
  );

  testWidgets('no records uses the empty state and the real default goals', (
    tester,
  ) async {
    await _pump(
      tester,
      handler: (request) async => jsonResponse(
        envelope(
          _payload(
            request,
            water: homeWaterPayload(
              consumed: 0,
              records: 0,
              period: homeGoalPayload(
                target: 2000,
                achieved: 0,
                percentage: 0,
                configured: false,
                defaultApplied: true,
              ),
            ),
            sleep: homeSleepPayload(
              minutes: 0,
              records: 0,
              periods: [
                homeGoalPayload(
                  target: 480,
                  achieved: 0,
                  percentage: 0,
                  configured: false,
                  defaultApplied: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Seu dia começa com um registro.'), findsOneWidget);
    expect(find.text('Ainda sem registros hoje'), findsOneWidget);
    expect(find.text('Referência padrão'), findsNWidgets(2));
    expect(find.text('Não foi possível atualizar seu dia'), findsNothing);
    expect(find.text('Dia 1'), findsNothing);
  });

  testWidgets('loading has no metrics or error and respects reduced motion', (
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
    expect(find.text('Atualizando seu dia…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('1,69 L'), findsNothing);
    expect(find.byType(HomeSummary), findsNothing);
    expect(find.byKey(const Key('home.refresh')), findsNothing);
    await _pullToRefresh(tester);
    expect(waterCalls, 1);
    expect(result.home.status, HomeStatus.loading);
    gate.complete(jsonResponse(envelope(homeWaterPayload())));
    await tester.pumpAndSettle();
    expect(result.home.status, HomeStatus.ready);
  });

  testWidgets(
    'pull to refresh loads new API values without concurrent requests',
    (tester) async {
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
      expect(find.text('1,69 L'), findsNothing);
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
      expect(result.home.status, HomeStatus.ready);
      expect(find.text('1,9 L'), findsNWidgets(2));
      expect(waterCalls, 2);
    },
  );

  testWidgets('Profile keeps the session and back returns to Home', (
    tester,
  ) async {
    final result = await _pump(tester, protectedApp: true);
    for (final closeWithButton in [true, false]) {
      await tester.tap(find.byKey(const Key('home.nav.Perfil')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byKey(const Key('home.profile.dialog')), findsNothing);
      expect(result.auth.status, AuthStatus.authenticated);
      if (closeWithButton) {
        await tester.tap(find.byKey(const Key('home.nav.Hoje')));
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsNothing);
      expect(result.auth.status, AuthStatus.authenticated);
      expect(find.byType(HomePage), findsOneWidget);
    }
  });

  testWidgets(
    'refresh failure clears metrics; dismiss keeps retry and retry recovers',
    (tester) async {
      var fail = false;
      final result = await _pump(
        tester,
        brightness: Brightness.light,
        handler: (request) async {
          if (fail && request.url.path.endsWith('resumo-diario')) {
            return jsonResponse(envelope(null, success: false), status: 503);
          }
          return jsonResponse(envelope(_payload(request)));
        },
      );
      fail = true;
      await _pullToRefresh(tester);
      await tester.pumpAndSettle();
      expect(result.home.status, HomeStatus.error);
      expect(find.text('Dados temporariamente indisponíveis'), findsOneWidget);
      expect(find.text('1,69 L'), findsNothing);
      expect(find.byKey(const Key('home.loading')), findsNothing);
      expect(find.textContaining('sincronização'), findsNothing);
      expect(find.text('Modo offline'), findsNothing);
      await tester.tap(find.byTooltip('Dispensar aviso'));
      await tester.pumpAndSettle();
      expect(find.text('Não foi possível atualizar seu dia'), findsNothing);
      fail = false;
      await tester.ensureVisible(find.byKey(const Key('home.retry.fallback')));
      await tester.tap(find.byKey(const Key('home.retry.fallback')));
      await tester.pumpAndSettle();
      expect(result.home.status, HomeStatus.ready);
      expect(find.text('1,69 L'), findsNWidgets(2));
    },
  );

  testWidgets(
    'pending destinations show the agreed popup and never save records',
    (tester) async {
      final methods = <String>[];
      await _pump(
        tester,
        handler: (request) async {
          methods.add(request.method);
          return jsonResponse(envelope(_payload(request)));
        },
      );
      final initialCalls = methods.length;
      expect(find.textContaining('Em breve'), findsNothing);
      expect(find.text('Ainda não disponível'), findsNothing);
      for (final label in ['Insights']) {
        await tester.tap(find.byKey(Key('home.nav.$label')));
        await tester.pumpAndSettle();
        expect(find.text('Ainda não implementado'), findsOneWidget);
        expect(
          find.textContaining('$label: esta funcionalidade'),
          findsOneWidget,
        );
        await tester.tap(find.text('Entendi'));
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
      }
      for (final label in ['Mais']) {
        await tester.ensureVisible(find.byKey(Key('home.pending.$label')));
        await tester.tap(find.byKey(Key('home.pending.$label')));
        await tester.pumpAndSettle();
        expect(find.text('Ainda não implementado'), findsOneWidget);
        await tester.tap(find.text('Entendi'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Ver insights'));
      await tester.tap(find.text('Ver insights'));
      await tester.pumpAndSettle();
      expect(find.text('Ainda não implementado'), findsOneWidget);
      expect(
        find.textContaining('Insights: esta funcionalidade'),
        findsOneWidget,
      );
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home.nav.Hoje')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Notificações'));
      await tester.pumpAndSettle();
      expect(find.text('Ainda não implementado'), findsOneWidget);
      expect(methods.length, initialCalls);
      expect(methods, everyElement('GET'));
      expect(find.byType(TextFormField), findsNothing);
    },
  );

  testWidgets(
    '401 closes Home, Settings and its logout dialog; routes remain protected',
    (tester) async {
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
    },
  );

  testWidgets(
    'resuming the app refreshes the day without client calendar calculations',
    (tester) async {
      var nextDay = false;
      await _pump(
        tester,
        handler: (request) async {
          final date = nextDay ? '2026-10-03' : '2026-10-02';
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
      expect(find.text('Hoje, 3 de outubro'), findsOneWidget);
    },
  );

  for (final brightness in Brightness.values) {
    for (final width in [320.0, 360.0, 390.0]) {
      for (final scale in [1.0, 1.2, 1.8]) {
        testWidgets(
          '${brightness.name} ${width.toInt()}dp, text $scale keeps controls accessible and summary reachable',
          (tester) async {
            await _pump(
              tester,
              brightness: brightness,
              width: width,
              scale: scale,
              boldText: scale == 1.2,
            );
            expect(tester.takeException(), isNull);
            final navLabel = find.descendant(
              of: find.byKey(const Key('home.nav.Registros')),
              matching: find.text('Registros'),
            );
            if (navLabel.evaluate().isNotEmpty) {
              final paragraph = tester.renderObject<RenderParagraph>(navLabel);
              expect(
                paragraph
                    .getBoxesForSelection(
                      const TextSelection(baseOffset: 0, extentOffset: 9),
                    )
                    .map((box) => box.top)
                    .toSet(),
                hasLength(1),
              );
            }
            for (final (type, label) in [
              ('agua', 'Hidratação'),
              ('sono', 'Sono'),
            ]) {
              final card = find.byKey(Key('home.quick.$type'));
              final title = tester.renderObject<RenderParagraph>(
                find.descendant(of: card, matching: find.text(label)),
              );
              final lines = title
                  .getBoxesForSelection(
                    TextSelection(baseOffset: 0, extentOffset: label.length),
                  )
                  .map((box) => box.top)
                  .toSet();
              expect(
                lines,
                hasLength(1),
                reason: 'Título deve caber sem fragmentar',
              );
              expect(title.textScaler.scale(16), closeTo(16 * scale, 0.01));
            }
            if (width == 390 && scale == 1) {
              await _renderFullPage(tester, 'home-${brightness.name}-full.png');
            }
            final semantics = tester.ensureSemantics();
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await tester.tap(find.byKey(const Key('home.nav.Perfil')));
            await tester.pumpAndSettle();
            expect(find.byType(ProfilePage), findsOneWidget);
            expect(tester.takeException(), isNull);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await tester.tap(find.byKey(const Key('home.nav.Hoje')));
            await tester.pumpAndSettle();
            semantics.dispose();
            await tester.ensureVisible(find.text('Ver resumo de hoje'));
            await tester.tap(find.text('Ver resumo de hoje'));
            await tester.pumpAndSettle();
            expect(find.byType(HomeSummary), findsOneWidget);
            expect(tester.takeException(), isNull);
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
          },
        );
      }
    }
  }
}
