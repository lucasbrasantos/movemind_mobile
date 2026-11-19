import 'meal_real_test_helpers.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/pages/login_page.dart';
import 'package:movemind/features/auth/pages/session_expired_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/features/startup/pages/session_loading_page.dart';

import 'test_helpers.dart';

Future<AuthStore> _expiredStore() async {
  final storage = MemorySessionStorage()
    ..value = StoredSession(
      token: 'expired-token',
      expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
    );
  final store = buildAuthStore(
    storage: storage,
    handler: (_) async => jsonResponse(envelope(sessionPayload())),
  );
  await store.initialize();
  return store;
}

void main() {
  setUp(() => dotenv.loadFromString(envString: 'APP_NAME=MoveMind'));

  for (final brightness in [Brightness.dark, Brightness.light]) {
    testWidgets(
      'startup uses the $brightness theme and indeterminate loading',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            home: const SessionLoadingPage(),
          ),
        );
        final logo = tester.widget<Image>(find.byType(Image).first);
        final molecule = tester.widget<Image>(
          find.byKey(const Key('startup.molecule')),
        );
        expect(
          (logo.image as AssetImage).assetName,
          brightness == Brightness.dark
              ? 'assets/brand/mark-dark.png'
              : 'assets/brand/mark-light.png',
        );
        expect(
          (molecule.image as AssetImage).assetName,
          'assets/images/water-molecule.png',
        );
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .value,
          isNull,
        );
        expect(find.text('Preparando seu dia'), findsOneWidget);
        final pulse = tester.widget<ScaleTransition>(
          find.byKey(const Key('startup.pulse')),
        );
        final initialScale = pulse.scale.value;
        await tester.pump(const Duration(milliseconds: 300));
        expect(pulse.scale.value, isNot(initialScale));
        expect(
          find.text('Restaurando sua sessão com segurança.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('session expired uses the $brightness theme and safe CTA', (
      tester,
    ) async {
      final store = await _expiredStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(
        AppProviders(
          appProvider: buildAppProvider(),
          authStore: store,
        realMealStore: buildRealMealStore(store),
          homeStore: buildHomeStore(store),
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            home: const SessionExpiredPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final logo = tester.widget<Image>(find.byType(Image).first);
      expect(
        (logo.image as AssetImage).assetName,
        brightness == Brightness.dark
            ? 'assets/brand/logo-horizontal-dark.png'
            : 'assets/brand/logo-horizontal-light.png',
      );
      expect(
        tester.getCenter(find.byType(Image).first).dx,
        closeTo(tester.getCenter(find.byType(Scaffold)).dx, 1),
      );
      expect(find.text('Sua sessão terminou'), findsOneWidget);
      expect(find.text('Entrar novamente'), findsOneWidget);
      expect(find.byKey(const Key('sessionExpired.artwork')), findsOneWidget);
      expect(find.byType(IconButton), findsNothing);
      expect(find.textContaining('401'), findsNothing);
    });
  }

  testWidgets('reduced motion keeps a static, labeled startup indicator', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const SessionLoadingPage(),
        ),
      ),
    );
    expect(find.byKey(const Key('startup.staticProgress')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.bySemanticsLabel('Restaurando sessão'), findsOneWidget);
    final pulse = tester.widget<ScaleTransition>(
      find.byKey(const Key('startup.pulse')),
    );
    expect(pulse.scale.value, 1);
    await tester.pump(const Duration(milliseconds: 300));
    expect(pulse.scale.value, 1);
    semantics.dispose();
  });

  testWidgets('startup lasts 400 ms without delaying session validation', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    var calls = 0;
    final storage = MemorySessionStorage()
      ..value = StoredSession(
        token: 'saved-token',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );
    final store = buildAuthStore(
      storage: storage,
      handler: (_) {
        calls++;
        return response.future;
      },
    );
    addTearDown(store.dispose);
    await tester.pumpWidget(
      AppProviders(
        appProvider: buildAppProvider(),
        authStore: store,
        realMealStore: buildRealMealStore(store),
        homeStore: buildHomeStore(store),
        child: const MyApp(),
      ),
    );
    final initialization = store.initialize();
    await tester.pump();
    expect(calls, 1);
    expect(find.byType(SessionLoadingPage), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SessionLoadingPage), findsOneWidget);
    response.complete(jsonResponse(envelope(sessionPayload())));
    await initialization;
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets(
    'expired session replaces protected routes and returns to login',
    (tester) async {
      final themeStorage = MemoryThemeStorage(value: 'dark');
      final app = buildAppProvider(storage: themeStorage);
      await app.initialize();
      addTearDown(app.dispose);
      final storage = MemorySessionStorage()
        ..value = StoredSession(
          token: 'saved-token',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        );
      final store = buildAuthStore(
        storage: storage,
        handler: (_) async => jsonResponse(envelope(sessionPayload())),
      );
      await store.initialize();
      addTearDown(store.dispose);
      await tester.pumpWidget(
        AppProviders(
          appProvider: app,
          authStore: store,
        realMealStore: buildRealMealStore(store),
          homeStore: buildHomeStore(store),
          child: const MyApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);

      Navigator.of(
        tester.element(find.byType(HomePage)),
      ).pushNamed(AppRoutes.home);
      await tester.pumpAndSettle();
      await store.handleUnauthorized();
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsNothing);
      expect(find.byType(SessionExpiredPage), findsOneWidget);
      expect(storage.value, isNull);

      await tester.tap(find.text('Entrar novamente'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(SessionExpiredPage), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsNothing);
      expect(app.themeMode, ThemeMode.dark);
      expect(themeStorage.value, 'dark');
    },
  );

  for (final size in [
    const Size(360, 780),
    const Size(375, 812),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    for (final brightness in [Brightness.dark, Brightness.light]) {
      testWidgets('session pages fit ${size.width}dp in $brightness', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final store = await _expiredStore();
        addTearDown(store.dispose);
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(1.8),
              disableAnimations: true,
            ),
            child: AppProviders(
              appProvider: buildAppProvider(),
              authStore: store,
        realMealStore: buildRealMealStore(store),
              homeStore: buildHomeStore(store),
              child: MaterialApp(
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: brightness == Brightness.dark
                    ? ThemeMode.dark
                    : ThemeMode.light,
                home: const SessionExpiredPage(),
              ),
            ),
          ),
        );
        await tester.ensureVisible(find.text('Entrar novamente'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(1.8),
              disableAnimations: true,
            ),
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: brightness == Brightness.dark
                  ? ThemeMode.dark
                  : ThemeMode.light,
              home: const SessionLoadingPage(),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('Preparando seu dia'), findsOneWidget);
      });
    }
  }
}
