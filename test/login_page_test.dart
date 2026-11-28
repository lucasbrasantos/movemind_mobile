import 'meal_real_test_helpers.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/auth/pages/login_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/pages/home_page.dart';

import 'test_helpers.dart';
import 'profile_test_helpers.dart';

Future<AuthStore> _pumpLogin(
  WidgetTester tester, {
  required Brightness brightness,
  required Future<http.Response> Function(http.Request) handler,
}) async {
  final store = buildAuthStore(
    storage: MemorySessionStorage(),
    handler: handler,
  );
  await store.initialize();
  addTearDown(store.dispose);
  await tester.pumpWidget(
    AppProviders(
      appProvider: buildAppProvider(),
      authStore: store,
      realMealStore: buildRealMealStore(store),
      homeStore: buildHomeStore(store),
      profileStore: buildProfileStore(store),
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        onGenerateRoute: (settings) =>
            RouteGenerator.generateRoute(settings, authStatus: store.status),
        home: const LoginPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

void main() {
  setUp(() => dotenv.loadFromString(envString: 'APP_NAME=MoveMind'));

  testWidgets('dark login uses the local photo and brand without extra flows', (
    tester,
  ) async {
    await _pumpLogin(
      tester,
      brightness: Brightness.dark,
      handler: (_) async => jsonResponse(envelope(null)),
    );

    final photo = tester.widget<Image>(find.byKey(const Key('login.hero')));
    final brand = tester.widget<Image>(find.byKey(const Key('login.logo')));
    expect(
      (photo.image as AssetImage).assetName,
      'assets/images/drinking-water-1.png',
    );
    expect(
      (brand.image as AssetImage).assetName,
      'assets/brand/logo-horizontal-dark.png',
    );
    expect(
      tester.getCenter(find.byKey(const Key('login.logo'))).dx,
      closeTo(tester.getCenter(find.byKey(const Key('login.hero'))).dx, 0.1),
    );
    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.text('Entre para continuar seu ritmo.'), findsOneWidget);
    expect(find.text('Política de Privacidade'), findsOneWidget);
    expect(find.text('Esqueceu a senha?'), findsNothing);
    expect(find.text('Continuar com Google'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);
    expect(find.text('Esqueci minha senha'), findsOneWidget);
    expect(find.textContaining('Criar agora'), findsNothing);
    expect(find.text('seu@email.com'), findsOneWidget);
    expect(find.text('Digite sua senha'), findsOneWidget);
    final photoRect = tester.getRect(find.byKey(const Key('login.hero')));
    final formRect = tester.getRect(find.byKey(const Key('login.form')));
    expect(photoRect.bottom, greaterThan(formRect.top));
    expect(photoRect.bottom, lessThan(formRect.bottom));
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller!
          .text,
      isEmpty,
    );

    await tester.ensureVisible(find.text('Política de Privacidade'));
    await tester.tap(find.text('Política de Privacidade'));
    await tester.pumpAndSettle();
    expect(find.text('Fotos de refeições'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('light login keeps the same layout and uses light brand', (
    tester,
  ) async {
    await _pumpLogin(
      tester,
      brightness: Brightness.light,
      handler: (_) async => jsonResponse(envelope(null)),
    );
    final photo = tester.widget<Image>(find.byKey(const Key('login.hero')));
    final brand = tester.widget<Image>(find.byKey(const Key('login.logo')));
    expect(
      (photo.image as AssetImage).assetName,
      'assets/images/drinking-water-1.png',
    );
    expect(
      (brand.image as AssetImage).assetName,
      'assets/brand/logo-horizontal-light.png',
    );
    expect(
      tester.getCenter(find.byKey(const Key('login.logo'))).dx,
      closeTo(tester.getCenter(find.byKey(const Key('login.hero'))).dx, 0.1),
    );
    expect(find.byKey(const Key('login.form')), findsOneWidget);
    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.text('Entre para continuar seu ritmo.'), findsOneWidget);
    expect(find.byTooltip('Mostrar senha'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('switching themes preserves layout and form state', (
    tester,
  ) async {
    final store = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (_) async => jsonResponse(envelope(null)),
    );
    await store.initialize();
    addTearDown(store.dispose);
    final app = buildAppProvider();
    addTearDown(app.dispose);

    Future<void> pumpTheme(ThemeMode mode) async {
      await tester.pumpWidget(
        AppProviders(
          appProvider: app,
          authStore: store,
        realMealStore: buildRealMealStore(store),
          homeStore: buildHomeStore(store),
          profileStore: buildProfileStore(store),
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: mode,
            home: const LoginPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpTheme(ThemeMode.dark);
    final heroRect = tester.getRect(find.byKey(const Key('login.hero')));
    final formRect = tester.getRect(find.byKey(const Key('login.form')));
    await tester.enterText(find.byType(TextFormField).first, 'user@test.com');

    await pumpTheme(ThemeMode.light);
    expect(tester.getRect(find.byKey(const Key('login.hero'))), heroRect);
    expect(tester.getRect(find.byKey(const Key('login.form'))), formRect);
    expect(
      (tester.widget<Image>(find.byKey(const Key('login.logo'))).image
              as AssetImage)
          .assetName,
      'assets/brand/logo-horizontal-light.png',
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller!
          .text,
      'user@test.com',
    );
  });

  testWidgets('email validates on blur and password can be revealed', (
    tester,
  ) async {
    await _pumpLogin(
      tester,
      brightness: Brightness.dark,
      handler: (_) async => jsonResponse(envelope(null)),
    );
    final email = find.byType(TextFormField).at(0);
    final password = find.byType(TextFormField).at(1);
    final passwordEditor = find.descendant(
      of: password,
      matching: find.byType(EditableText),
    );
    await tester.enterText(email, 'invalido');
    await tester.tap(password);
    await tester.pumpAndSettle();
    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    expect(tester.widget<EditableText>(passwordEditor).obscureText, isTrue);
    await tester.tap(find.byTooltip('Mostrar senha'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(passwordEditor).obscureText, isFalse);
    expect(find.byTooltip('Ocultar senha'), findsOneWidget);
  });

  testWidgets('dark login validates before calling the service', (
    tester,
  ) async {
    var calls = 0;
    await _pumpLogin(
      tester,
      brightness: Brightness.dark,
      handler: (_) async {
        calls++;
        return jsonResponse(envelope(null));
      },
    );
    final button = find.text('Entrar');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Informe o e-mail.'), findsOneWidget);
    expect(find.text('Informe a senha.'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('failed login shows the backend message near the form', (
    tester,
  ) async {
    final store = await _pumpLogin(
      tester,
      brightness: Brightness.dark,
      handler: (_) async => jsonResponse(
        envelope(null, success: false, error: 'Credenciais invalidas.'),
        status: 401,
      ),
    );
    await tester.enterText(find.byType(TextFormField).at(0), 'user@test.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'bad');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(store.status, AuthStatus.unauthenticated);
    expect(find.text('Credenciais invalidas.'), findsOneWidget);
  });

  testWidgets('loading disables submit and does not send twice', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    var calls = 0;
    final store = await _pumpLogin(
      tester,
      brightness: Brightness.dark,
      handler: (_) {
        calls++;
        return response.future;
      },
    );
    await tester.enterText(find.byType(TextFormField).at(0), 'user@test.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    expect(store.status, AuthStatus.authenticating);
    expect(find.text('Entrando…'), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(calls, 1);
    response.complete(
      jsonResponse(envelope(null, success: false, error: 'Tente novamente.')),
    );
    await tester.pumpAndSettle();
    expect(store.status, AuthStatus.unauthenticated);
  });

  for (final mode in ['dark', 'light']) {
    testWidgets('$mode login reaches Home and logout returns to login', (
      tester,
    ) async {
      final themeStorage = MemoryThemeStorage(value: mode);
      final app = buildAppProvider(storage: themeStorage);
      await app.initialize();
      final store = buildAuthStore(
        storage: MemorySessionStorage(),
        handler: (_) async => jsonResponse(envelope(authPayload())),
      );
      await store.initialize();
      addTearDown(app.dispose);
      addTearDown(store.dispose);
      await tester.pumpWidget(
        AppProviders(
          appProvider: app,
          authStore: store,
        realMealStore: buildRealMealStore(store),
          homeStore: buildHomeStore(store),
          profileStore: buildProfileStore(store),
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'user@test.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret');
      await tester.ensureVisible(find.text('Entrar'));
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      await tester.tap(find.byKey(const Key('home.nav.Perfil')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile.settings')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('settings.logout')));
      await tester.tap(find.byKey(const Key('settings.logout')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings.logout.dialog')), findsOneWidget);
      expect(store.status, AuthStatus.authenticated);
      await tester.tap(find.byKey(const Key('settings.logout.confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login.hero')), findsOneWidget);
      expect(themeStorage.value, mode);
    });
  }

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('${mode.name} login remains scrollable with large text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final store = buildAuthStore(
        storage: MemorySessionStorage(),
        handler: (_) async => jsonResponse(envelope(null)),
      );
      await store.initialize();
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
          child: AppProviders(
            appProvider: buildAppProvider(),
            authStore: store,
        realMealStore: buildRealMealStore(store),
            homeStore: buildHomeStore(store),
            profileStore: buildProfileStore(store),
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: mode,
              home: const LoginPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Entrar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Entrar'), findsOneWidget);
    });
  }

  for (final size in [
    const Size(360, 780),
    const Size(375, 812),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    for (final brightness in [Brightness.dark, Brightness.light]) {
      testWidgets(
        '${brightness.name} login works at ${size.width}dp with keyboard',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          await _pumpLogin(
            tester,
            brightness: brightness,
            handler: (_) async => jsonResponse(envelope(null)),
          );
          final password = find.byType(TextFormField).at(1);
          await tester.showKeyboard(password);
          tester.view.viewInsets = const FakeViewPadding(bottom: 320);
          addTearDown(tester.view.resetViewInsets);
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Entrar'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Entrar'), findsOneWidget);
        },
      );
    }
  }
}
