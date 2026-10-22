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
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/shell/app_shell.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/profile/pages/profile_page.dart';
import 'package:movemind/features/profile/providers/profile_store.dart';
import 'package:provider/provider.dart';

import 'profile_test_helpers.dart';
import 'test_helpers.dart';

Future<ProfileStore> _pump(
  WidgetTester tester, {
  double width = 390,
  double scale = 1,
  bool boldText = false,
  Brightness brightness = Brightness.dark,
  bool settle = true,
  bool inShell = false,
  Future<http.Response> Function(http.Request)? handler,
  VoidCallback? onHealth,
  VoidCallback? onPriorities,
  ValueChanged<String?>? onGoals,
  VoidCallback? onSettings,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final auth = await buildProfileAuth();
  final store = buildProfileStore(auth, handler: handler);
  final content = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        boldText: boldText,
        disableAnimations: true,
        padding: const EdgeInsets.only(top: 24, bottom: 24),
      ),
      child: child!,
    ),
    home: inShell
        ? const AppShell(startOnProfile: true)
        : Scaffold(
            body: ProfilePage(
              onHealth: onHealth ?? () {},
              onPriorities: onPriorities ?? () {},
              onGoals: onGoals ?? (_) {},
              onSettings: onSettings ?? () {},
            ),
          ),
  );
  final Widget providedContent;
  if (inShell) {
    final app = buildAppProvider(
      storage: MemoryThemeStorage(value: brightness.name),
    );
    await app.initialize();
    addTearDown(app.dispose);
    final home = buildHomeStore(auth);
    providedContent = AppProviders(
      appProvider: app,
      authStore: auth,
        realMealStore: buildRealMealStore(auth),
      homeStore: home,
      profileStore: store,
      child: content,
    );
  } else {
    providedContent = ChangeNotifierProvider.value(
      value: store,
      child: content,
    );
  }
  await tester.pumpWidget(
    RepaintBoundary(key: const Key('profile.capture'), child: providedContent),
  );
  if (settle) await tester.pumpAndSettle();
  return store;
}

Future<void> _renderFullPage(WidgetTester tester, String filename) async {
  final directory = Platform.environment['PROFILE_RENDER_DIR'];
  if (directory == null) return;
  final originalSize = tester.view.physicalSize;
  final scroll = tester.widget<SingleChildScrollView>(
    find.byKey(const Key('profile.scroll')),
  );
  final controller = scroll.controller!;
  try {
    tester.view.physicalSize = Size(
      originalSize.width,
      originalSize.height + controller.position.maxScrollExtent.ceil() + 1,
    );
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('profile.capture')),
      );
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(directory).create(recursive: true);
      await File(
        '$directory/$filename',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  } finally {
    tester.view.physicalSize = originalSize;
    await tester.pumpAndSettle();
  }
}

Future<void> _checkTapTargets(WidgetTester tester) async {
  final originalSize = tester.view.physicalSize;
  final scroll = tester.widget<SingleChildScrollView>(
    find.byKey(const Key('profile.scroll')),
  );
  final controller = scroll.controller!;
  final semantics = tester.ensureSemantics();
  try {
    // Mede os alvos inteiros. Um controle parcialmente fora do viewport depois
    // da rolagem tem semântica recortada, sem ter sua área de toque reduzida.
    tester.view.physicalSize = Size(
      originalSize.width,
      originalSize.height + controller.position.maxScrollExtent.ceil() + 1,
    );
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  } finally {
    semantics.dispose();
    tester.view.physicalSize = originalSize;
    await tester.pumpAndSettle();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nDEBUG_SCREENS=false',
    ),
  );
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

  testWidgets(
    'identity and current goals come from the API, without demo values',
    (tester) async {
      final requests = <String>[];
      final store = await _pump(
        tester,
        handler: (request) async {
          requests.add(request.method);
          return jsonResponse(envelope(profilePayload(request)));
        },
      );
      expect(store.status, ProfileStatus.ready);
      expect(find.text('Cris'), findsOneWidget);
      expect(find.text('usuario@movemind.local'), findsOneWidget);
      expect(find.text('C'), findsOneWidget);
      expect(find.text('Dados de saúde cadastrados'), findsOneWidget);
      expect(find.text('2,3 L'), findsOneWidget);
      expect(find.text('8 h'), findsOneWidget);
      expect(find.text('Vigente · Diária'), findsNWidgets(2));
      expect(find.text('Desde 03/10/2026 · sem data final'), findsNWidgets(2));
      expect(find.text('2,5 L'), findsNothing);
      expect(find.textContaining('Versão 2.4'), findsNothing);
      expect(requests, everyElement('GET'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'health existence does not claim that all health fields are filled',
    (tester) async {
      await _pump(
        tester,
        handler: (request) async => jsonResponse(
          envelope(
            request.url.path.endsWith('/perfil-saude')
                ? profileHealthStatusPayload(
                    profile: {
                      ...profileHealthPayload(),
                      'pesoKg': null,
                      'alturaCm': null,
                      'objetivoPrincipal': null,
                      'preferencias': null,
                      'observacoes': null,
                      'preferenciasUso': <String>[],
                    },
                  )
                : profilePayload(request),
          ),
        ),
      );
      expect(find.text('Dados de saúde cadastrados'), findsOneWidget);
      expect(find.textContaining('preenchidos'), findsNothing);
      expect(find.textContaining('%'), findsNothing);
    },
  );

  testWidgets(
    'absent health and goals have explicit states and read-only initial loading',
    (tester) async {
      final methods = <String>[];
      await _pump(
        tester,
        handler: (request) async {
          methods.add(request.method);
          return jsonResponse(
            envelope(switch (request.url.path) {
              '/api/v1/me/perfil-saude' => profileHealthStatusPayload(
                exists: false,
              ),
              '/api/v1/me/metas' => profileGoalsPayload(
                waterExists: false,
                sleepExists: false,
              ),
              _ => profilePayload(request),
            }),
          );
        },
      );
      expect(find.text('Dados de saúde ainda não preenchidos'), findsOneWidget);
      expect(find.text('Ainda sem meta vigente'), findsNWidgets(2));
      expect(find.text('Definir meta'), findsNWidgets(2));
      expect(find.text('8 h'), findsNothing);
      expect(find.text('2,3 L'), findsNothing);
      expect(methods, everyElement('GET'));
    },
  );

  testWidgets(
    'weekly units and scheduled versions are shown separately without conversion',
    (tester) async {
      await _pump(
        tester,
        handler: (request) async => jsonResponse(
          envelope(
            request.url.path.endsWith('/metas')
                ? profileGoalsPayload(
                    water: profileGoalPayload(
                      target: 16000,
                      unit: 'mililitros',
                      periodicity: 2,
                    ),
                    sleep: profileGoalPayload(
                      habit: 'sono',
                      id: 22,
                      target: 3150,
                      unit: 'minutos',
                      periodicity: 2,
                    ),
                    scheduled: [
                      profileGoalPayload(
                        id: 33,
                        target: 2.1,
                        start: '2026-11-01',
                        end: '2026-11-30',
                      ),
                    ],
                  )
                : profilePayload(request),
          ),
        ),
      );
      expect(find.text('16000 mL'), findsOneWidget);
      expect(find.text('3150 min'), findsOneWidget);
      expect(find.text('Vigente · Semanal'), findsNWidgets(2));
      expect(find.text('Metas agendadas'), findsOneWidget);
      expect(find.text('Água · Agendada'), findsOneWidget);
      expect(find.text('2,1 L · Diária'), findsOneWidget);
      expect(find.text('01/11/2026 a 30/11/2026'), findsOneWidget);
      final active = find.byKey(const Key('profile.goal.agua'));
      expect(
        find.descendant(of: active, matching: find.text('2,1 L · Diária')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'initial loading has no identity or targets until the requests finish',
    (tester) async {
      final gate = Completer<void>();
      await _pump(
        tester,
        settle: false,
        handler: (request) async {
          await gate.future;
          return jsonResponse(envelope(profilePayload(request)));
        },
      );
      await tester.pump();
      expect(find.byKey(const Key('profile.loading')), findsOneWidget);
      expect(find.text('Cris'), findsNothing);
      expect(find.text('8 h'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile.loading')), findsNothing);
      expect(find.text('Cris'), findsOneWidget);
    },
  );

  testWidgets('failed loading shows retry and retry only reads the profile', (
    tester,
  ) async {
    var fail = true;
    final methods = <String>[];
    await _pump(
      tester,
      handler: (request) async {
        methods.add(request.method);
        return fail
            ? jsonResponse(envelope(null), status: 500)
            : jsonResponse(envelope(profilePayload(request)));
      },
    );
    expect(find.text('Não foi possível atualizar seu perfil'), findsOneWidget);
    expect(find.byKey(const Key('profile.retry')), findsOneWidget);
    expect(find.text('Cris'), findsNothing);
    fail = false;
    await tester.tap(find.byKey(const Key('profile.retry')));
    await tester.pumpAndSettle();
    expect(find.text('Cris'), findsOneWidget);
    expect(find.byKey(const Key('profile.retry')), findsNothing);
    expect(methods, everyElement('GET'));
  });

  testWidgets(
    'pull down refresh loads updated API values and retains loading context',
    (tester) async {
      var socialName = 'Cris';
      final counts = <String, int>{};
      final store = await _pump(
        tester,
        handler: (request) async {
          counts.update(
            request.url.path,
            (value) => value + 1,
            ifAbsent: () => 1,
          );
          return jsonResponse(
            envelope(
              request.url.path == '/api/v1/me'
                  ? {
                      ...profilePayload(request) as Map<String, dynamic>,
                      'nomeSocial': socialName,
                    }
                  : profilePayload(request),
            ),
          );
        },
      );
      socialName = 'Cristina';
      await tester.drag(
        find.byKey(const Key('profile.scroll')),
        const Offset(0, 350),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(store.status, ProfileStatus.ready);
      expect(find.text('Cristina'), findsOneWidget);
      expect(counts.values, everyElement(2));
    },
  );

  testWidgets(
    'profile opens the appropriate editor and settings callbacks without PUT',
    (tester) async {
      final actions = <String>[];
      final methods = <String>[];
      await _pump(
        tester,
        handler: (request) async {
          methods.add(request.method);
          return jsonResponse(envelope(profilePayload(request)));
        },
        onHealth: () => actions.add('health'),
        onPriorities: () => actions.add('priorities'),
        onGoals: (habit) => actions.add('goals:$habit'),
        onSettings: () => actions.add('settings'),
      );
      await tester.tap(find.byKey(const Key('profile.settings')));
      await tester.tap(find.byKey(const Key('profile.identity.health')));
      await tester.ensureVisible(find.byKey(const Key('profile.goal.agua')));
      await tester.tap(find.byKey(const Key('profile.goal.agua')));
      await tester.ensureVisible(find.byKey(const Key('profile.goal.sono')));
      await tester.tap(find.byKey(const Key('profile.goal.sono')));
      for (final action in ['health', 'priorities', 'goals', 'settings']) {
        final finder = find.byKey(Key('profile.adjust.$action'));
        await tester.ensureVisible(finder);
        await tester.tap(finder);
      }
      expect(actions, [
        'settings',
        'health',
        'goals:agua',
        'goals:sono',
        'health',
        'priorities',
        'goals:null',
        'settings',
      ]);
      expect(methods, everyElement('GET'));
    },
  );

  for (final brightness in Brightness.values) {
    for (final width in [320.0, 360.0, 390.0]) {
      for (final scale in [1.0, 1.2, 1.8]) {
        testWidgets(
          'profile ${brightness.name} ${width.toInt()}dp scale $scale has no overflow',
          (tester) async {
            await _pump(
              tester,
              width: width,
              scale: scale,
              brightness: brightness,
              boldText: scale == 1.8,
              inShell: true,
            );
            expect(tester.takeException(), isNull);
            final scroll = tester.widget<SingleChildScrollView>(
              find.byKey(const Key('profile.scroll')),
            );
            scroll.controller!.jumpTo(
              scroll.controller!.position.maxScrollExtent,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text('Preferências e ajustes'), findsOneWidget);
            final selected = tester
                .widgetList<Semantics>(find.byType(Semantics))
                .singleWhere(
                  (semantics) => semantics.properties.label == 'Perfil',
                );
            expect(selected.properties.selected, isTrue);
            await _checkTapTargets(tester);
            if (width == 390 && scale == 1) {
              await _renderFullPage(
                tester,
                'profile-${brightness.name}-full.png',
              );
            }
          },
        );
      }
    }
  }
}
