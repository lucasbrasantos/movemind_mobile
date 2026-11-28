import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/app/app_provider.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/profile/pages/settings_page.dart';
import 'package:movemind/features/profile/providers/profile_store.dart';
import 'package:provider/provider.dart';

import 'profile_test_helpers.dart';
import 'test_helpers.dart';

Future<({AppProvider app, AuthStore auth, ProfileStore profile})> _pump(
  WidgetTester tester, {
  double width = 390,
  double scale = 1,
  Brightness brightness = Brightness.dark,
  MemoryThemeStorage? storage,
  bool darkEnabled = true,
  bool lightEnabled = true,
  bool preload = true,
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
        token: 'settings-session',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    handler: (_) async => jsonResponse(envelope(sessionPayload())),
  );
  await auth.initialize();
  addTearDown(auth.dispose);
  final app = AppProvider(
    themeStorage: storage ?? MemoryThemeStorage(value: brightness.name),
    darkEnabled: darkEnabled,
    lightEnabled: lightEnabled,
  );
  await app.initialize();
  addTearDown(app.dispose);
  final profile = buildProfileStore(auth, handler: handler);
  if (preload) await profile.ensureLoaded();
  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('settings.capture'),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: app),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: profile),
        ],
        child: Consumer2<AppProvider, AuthStore>(
          builder: (context, app, auth, child) => MaterialApp(
            key: ValueKey(auth.isAuthenticated),
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: app.themeMode,
            themeAnimationDuration: Duration.zero,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                boldText: scale == 1.2,
                disableAnimations: true,
                padding: const EdgeInsets.only(top: 24, bottom: 24),
              ),
              child: child!,
            ),
            home: auth.isAuthenticated
                ? const SettingsPage()
                : const Scaffold(body: Text('Sessão encerrada')),
            routes: {
              AppRoutes.debugPreview: (_) =>
                  const Scaffold(body: Text('Prévia de teste')),
            },
            onGenerateRoute: (settings) =>
                RouteGenerator.generateRoute(settings, authStatus: auth.status),
          ),
        ),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
  return (app: app, auth: auth, profile: profile);
}

Future<void> _renderFull(WidgetTester tester, String filename) async {
  final directory = Platform.environment['PROFILE_RENDER_DIR'];
  if (directory == null) return;
  final original = tester.view.physicalSize;
  final scroll = tester.widget<SingleChildScrollView>(
    find.byKey(const Key('settings.scroll')),
  );
  final controller = scroll.controller!;
  try {
    tester.view.physicalSize = Size(
      original.width,
      original.height + controller.position.maxScrollExtent.ceil() + 1,
    );
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('settings.capture')),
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
    tester.view.physicalSize = original;
    await tester.pumpAndSettle();
  }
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
      final font = FontLoader(family);
      for (final path in paths) {
        font.addFont(rootBundle.load(path));
      }
      await font.load();
    }
  });
  setUp(() => dotenv.loadFromString(envString: 'DEBUG_SCREENS=false'));

  testWidgets(
    'reduced motion keeps loading identity static until GET completes',
    (tester) async {
      final identity = Completer<http.Response>();
      final result = await _pump(
        tester,
        preload: false,
        settle: false,
        handler: (request) async => request.url.path == '/api/v1/me'
            ? identity.future
            : jsonResponse(envelope(profilePayload(request))),
      );
      await tester.pump();
      expect(result.profile.isLoading, isTrue);
      expect(find.text('Carregando identidade…'), findsOneWidget);
      expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byKey(const Key('settings.account.name')), findsNothing);
      expect(find.byKey(const Key('settings.account.email')), findsNothing);
      final pending = result.profile.ensureLoaded();
      identity.complete(
        jsonResponse(
          envelope(
            profilePayload(
              http.Request('GET', Uri.parse('http://localhost:5013/api/v1/me')),
            ),
          ),
        ),
      );
      await pending;
      await tester.pumpAndSettle();
      expect(find.text('Carregando identidade…'), findsNothing);
      expect(find.text('Cris'), findsOneWidget);
      expect(find.text('usuario@movemind.local'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'closing Settings during identity GET handles its late completion',
    (tester) async {
      final identity = Completer<http.Response>();
      final result = await _pump(
        tester,
        preload: false,
        settle: false,
        handler: (request) async => request.url.path == '/api/v1/me'
            ? identity.future
            : jsonResponse(envelope(profilePayload(request))),
      );
      await tester.pump();
      final pending = result.profile.ensureLoaded();
      expect(result.profile.isLoading, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      identity.complete(
        jsonResponse(
          envelope(
            profilePayload(
              http.Request('GET', Uri.parse('http://localhost:5013/api/v1/me')),
            ),
          ),
        ),
      );
      await pending;
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('appearance changes immediately and saves only enabled modes', (
    tester,
  ) async {
    final storage = MemoryThemeStorage(value: 'system');
    final result = await _pump(tester, storage: storage);
    for (final mode in [ThemeMode.dark, ThemeMode.light, ThemeMode.system]) {
      await tester.ensureVisible(
        find.byKey(Key('settings.theme.${mode.name}')),
      );
      await tester.tap(find.byKey(Key('settings.theme.${mode.name}')));
      await tester.pumpAndSettle();
      expect(result.app.themeMode, mode);
      expect(storage.value, mode.name);
    }
    expect(storage.writes, ['dark', 'light', 'system']);
    expect(find.byType(Switch), findsNothing);
    expect(find.byType(SegmentedButton<ThemeMode>), findsNothing);
  });

  testWidgets('disabled appearance modes are absent', (tester) async {
    await _pump(tester, darkEnabled: false);
    expect(find.byKey(const Key('settings.theme.dark')), findsNothing);
    expect(find.byKey(const Key('settings.theme.system')), findsOneWidget);
    expect(find.byKey(const Key('settings.theme.light')), findsOneWidget);
  });

  testWidgets(
    'failed persistence retains the visual choice and permits retry',
    (tester) async {
      final storage = MemoryThemeStorage(value: 'system')..failWrite = true;
      final result = await _pump(tester, storage: storage);
      await tester.tap(find.byKey(const Key('settings.theme.dark')));
      await tester.pumpAndSettle();
      expect(result.app.themeMode, ThemeMode.dark);
      expect(storage.value, 'system');
      expect(find.byKey(const Key('settings.theme.error')), findsOneWidget);
      storage.failWrite = false;
      await tester.ensureVisible(find.byKey(const Key('settings.theme.retry')));
      await tester.tap(find.byKey(const Key('settings.theme.retry')));
      await tester.pumpAndSettle();
      expect(storage.value, 'dark');
      expect(find.byKey(const Key('settings.theme.error')), findsNothing);
    },
  );

  testWidgets(
    'an earlier failed write does not replace latest choice feedback',
    (tester) async {
      final storage = _QueuedThemeStorage();
      final result = await _pump(tester, storage: storage);
      await tester.tap(find.byKey(const Key('settings.theme.dark')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('settings.theme.light')));
      await tester.pump();
      expect(result.app.themeMode, ThemeMode.light);
      storage.first.complete();
      await tester.pumpAndSettle();
      expect(storage.value, 'light');
      expect(find.byKey(const Key('settings.theme.error')), findsNothing);
      expect(find.byKey(const Key('settings.theme.saving')), findsNothing);
    },
  );

  testWidgets(
    'theme persistence completing after leaving the page is harmless',
    (tester) async {
      final storage = _QueuedThemeStorage();
      final result = await _pump(tester, storage: storage);
      await tester.tap(find.byKey(const Key('settings.theme.dark')));
      await tester.pump();
      await result.auth.logout();
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsNothing);
      storage.first.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('settings.theme.error')), findsNothing);
    },
  );

  testWidgets('identity failure exposes a read-only retry and no placeholder', (
    tester,
  ) async {
    var fail = true;
    final requests = <http.Request>[];
    await _pump(
      tester,
      handler: (request) async {
        requests.add(request);
        if (fail && request.url.path == '/api/v1/me') {
          return http.Response('', 503);
        }
        return jsonResponse(envelope(profilePayload(request)));
      },
    );
    expect(find.byKey(const Key('settings.account.name')), findsNothing);
    expect(find.byKey(const Key('settings.account.email')), findsNothing);
    expect(
      find.text('Não foi possível carregar sua identidade.'),
      findsOneWidget,
    );
    fail = false;
    await tester.ensureVisible(find.byKey(const Key('settings.account.retry')));
    await tester.tap(find.byKey(const Key('settings.account.retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings.account.retry')), findsNothing);
    expect(find.text('Cris'), findsOneWidget);
    expect(find.text('usuario@movemind.local'), findsOneWidget);
    expect(requests.map((request) => request.method), everyElement('GET'));
  });

  testWidgets('account reads me, pending rows explain on tap without writes', (
    tester,
  ) async {
    final methods = <String>[];
    await _pump(
      tester,
      handler: (request) async {
        methods.add(request.method);
        final payload = switch (request.url.path) {
          '/api/v1/me' => {
            ...authPayload()['usuario'] as Map<String, dynamic>,
            'nomeCompleto': 'Nome cadastrado',
            'nomeSocial': 'Nome social real',
            'email': 'real@movemind.local',
          },
          '/api/v1/me/perfil-saude' => profileHealthStatusPayload(),
          '/api/v1/me/prioridades' => {
            'tipos': ['agua', 'sono'],
          },
          '/api/v1/me/metas' => profileGoalsPayload(),
          _ => throw StateError('Unexpected Settings request ${request.url}'),
        };
        return jsonResponse(envelope(payload));
      },
    );
    expect(find.text('Nome social real'), findsOneWidget);
    expect(find.text('real@movemind.local'), findsOneWidget);
    expect(find.textContaining('Em breve'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    for (final label in ['Lembretes de hábitos', 'Resumo do dia']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('Ainda não implementado'), findsOneWidget);
      expect(
        find.textContaining('$label: esta funcionalidade'),
        findsOneWidget,
      );
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
    }
    expect(methods, everyElement('GET'));
  });

  testWidgets(
    'logout can be cancelled and clears the session only on confirm',
    (tester) async {
      final result = await _pump(tester);
      await tester.ensureVisible(find.byKey(const Key('settings.logout')));
      await tester.tap(find.byKey(const Key('settings.logout')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings.logout.dialog')), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(result.auth.isAuthenticated, isTrue);
      await tester.tap(find.byKey(const Key('settings.logout')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings.logout.confirm')));
      await tester.pumpAndSettle();
      expect(result.auth.isAuthenticated, isFalse);
      expect(find.byType(SettingsPage), findsNothing);
      expect(find.byKey(const Key('settings.logout.dialog')), findsNothing);
      expect(find.text('Sessão encerrada'), findsOneWidget);
    },
  );

  testWidgets('debug preview is opt-in and opens its existing route', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Visualizar tela de teste'), findsNothing);
    dotenv.loadFromString(envString: 'DEBUG_SCREENS=true');
    await _pump(tester);
    await tester.ensureVisible(find.text('Visualizar tela de teste'));
    await tester.tap(find.text('Visualizar tela de teste'));
    await tester.pumpAndSettle();
    expect(find.text('Prévia de teste'), findsOneWidget);
  });

  testWidgets('401 while logout confirmation is open removes page and dialog', (
    tester,
  ) async {
    final result = await _pump(tester);
    await tester.ensureVisible(find.byKey(const Key('settings.logout')));
    await tester.tap(find.byKey(const Key('settings.logout')));
    await tester.pumpAndSettle();
    await result.auth.handleUnauthorized();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byKey(const Key('settings.logout.dialog')), findsNothing);
    expect(result.auth.status, AuthStatus.sessionExpired);
  });

  for (final brightness in Brightness.values) {
    for (final width in [320.0, 360.0, 390.0]) {
      for (final scale in [1.0, 1.2, 1.8]) {
        testWidgets(
          '${brightness.name} $width dp text $scale keeps settings reachable',
          (tester) async {
            await _pump(
              tester,
              brightness: brightness,
              width: width,
              scale: scale,
            );
            expect(tester.takeException(), isNull);
            final semantics = tester.ensureSemantics();
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            if (width == 390 && scale == 1) {
              await _renderFull(tester, 'settings-${brightness.name}-full.png');
            }
            await tester.ensureVisible(find.text('Privacidade'));
            await tester.tap(find.text('Privacidade'));
            await tester.pumpAndSettle();
            expect(find.text('Versão de teste · 1.0'), findsOneWidget);
            expect(tester.takeException(), isNull);
            await tester.pageBack();
            await tester.pumpAndSettle();
            await tester.ensureVisible(
              find.byKey(const Key('settings.logout')),
            );
            await tester.tap(find.byKey(const Key('settings.logout')));
            await tester.pumpAndSettle();
            expect(
              find.byKey(const Key('settings.logout.dialog')),
              findsOneWidget,
            );
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            expect(tester.takeException(), isNull);
            await tester.tap(find.text('Cancelar'));
            await tester.pumpAndSettle();
            semantics.dispose();
          },
        );
      }
    }
  }
}

class _QueuedThemeStorage extends MemoryThemeStorage {
  _QueuedThemeStorage() : super(value: 'system');

  final first = Completer<void>();
  bool _first = true;

  @override
  Future<void> write(String mode) async {
    if (_first) {
      _first = false;
      await first.future;
      throw StateError('Earlier write failed');
    }
    await super.write(mode);
  }
}
