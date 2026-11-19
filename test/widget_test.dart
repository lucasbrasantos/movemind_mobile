import 'meal_real_test_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_provider.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/auth/pages/login_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/pages/home_page.dart';

import 'test_helpers.dart';
import 'profile_test_helpers.dart';

void main() {
  setUp(() {
    dotenv.loadFromString(envString: 'APP_NAME=MoveMind');
  });

  testWidgets('shows loading and then login after session initialization', (
    tester,
  ) async {
    final store = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (_) async => jsonResponse(envelope(null)),
    );
    await tester.pumpWidget(
      _testApp(store, const MyApp(), wrapMaterial: false),
    );
    expect(find.text('Preparando seu dia'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await store.initialize();
    await tester.pump(const Duration(milliseconds: 399));
    expect(find.text('Preparando seu dia'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Login de desenvolvimento'), findsNothing);
  });

  testWidgets('login reports invalid credentials', (tester) async {
    final store = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (_) async => jsonResponse(
        envelope(null, success: false, error: 'Credenciais invalidas.'),
        status: 401,
      ),
    );
    await store.initialize();
    await tester.pumpWidget(_testApp(store, const LoginPage()));
    await tester.enterText(find.byType(TextFormField).at(0), 'user@test.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'bad');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Credenciais invalidas.'), findsOneWidget);
  });

  testWidgets('home displays the real session and logs out', (tester) async {
    final themeStorage = MemoryThemeStorage(value: 'dark');
    final app = buildAppProvider(storage: themeStorage);
    await app.initialize();
    final storage = MemorySessionStorage();
    final store = buildAuthStore(
      storage: storage,
      handler: (_) async => jsonResponse(envelope(authPayload())),
    );
    await store.initialize();
    await store.login(email: 'user@test.com', password: 'secret');
    await tester.pumpWidget(
      _testApp(store, const MyApp(), wrapMaterial: false, appProvider: app),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Olá, Usuario'), findsOneWidget);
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
    expect(store.status, AuthStatus.unauthenticated);
    expect(storage.value, isNull);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
    expect(app.themeMode, ThemeMode.dark);
    expect(themeStorage.value, 'dark');
  });

  testWidgets('authenticated session cannot navigate back to login', (
    tester,
  ) async {
    final storage = MemorySessionStorage();
    final store = buildAuthStore(
      storage: storage,
      handler: (_) async => jsonResponse(envelope(authPayload())),
    );
    await store.initialize();
    await store.login(email: 'user@test.com', password: 'secret');

    await tester.pumpWidget(
      AppProviders(
        appProvider: buildAppProvider(),
        authStore: store,
        realMealStore: buildRealMealStore(store),
        homeStore: buildHomeStore(store),
        profileStore: buildProfileStore(store),
        child: MaterialApp(
          theme: AppTheme.light(),
          initialRoute: AppRoutes.login,
          onGenerateRoute: (settings) =>
              RouteGenerator.generateRoute(settings, authStatus: store.status),
        ),
      ),
    );

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Entrar'), findsNothing);
  });
}

Widget _testApp(
  AuthStore store,
  Widget home, {
  bool wrapMaterial = true,
  AppProvider? appProvider,
}) => AppProviders(
  appProvider: appProvider ?? buildAppProvider(),
  authStore: store,
  realMealStore: buildRealMealStore(store),
  homeStore: buildHomeStore(store),
  profileStore: buildProfileStore(store),
  child: wrapMaterial ? MaterialApp(theme: AppTheme.light(), home: home) : home,
);
