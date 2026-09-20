import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/core/auth_store.dart';
import 'package:movemind/core/app_routes.dart';
import 'package:movemind/main.dart';
import 'package:movemind/pages/home.dart';
import 'package:movemind/pages/login.dart';
import 'package:movemind/providers/app_provider.dart';
import 'package:movemind/routes.dart';
import 'package:provider/provider.dart';

import 'test_helpers.dart';

void main() {
  setUp(() {
    dotenv.testLoad(fileInput: 'APP_NAME=MoveMind');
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
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await store.initialize();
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
    final storage = MemorySessionStorage();
    final store = buildAuthStore(
      storage: storage,
      handler: (_) async => jsonResponse(envelope(authPayload())),
    );
    await store.initialize();
    await store.login(email: 'user@test.com', password: 'secret');
    await tester.pumpWidget(_testApp(store, const HomePage()));
    expect(find.text('Email: usuario@movemind.local'), findsOneWidget);
    expect(find.text('Perfis: Usuario'), findsOneWidget);
    await tester.tap(find.text('Sair da conta'));
    await tester.pump();
    expect(store.status, AuthStatus.unauthenticated);
    expect(storage.value, isNull);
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
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider(create: (_) => AppProvider()..initialize()),
        ],
        child: MaterialApp(
          initialRoute: AppRoutes.login,
          onGenerateRoute: (settings) => RouteGenerator.generateRoute(
            settings,
            isAuthenticated: store.isAuthenticated,
          ),
        ),
      ),
    );

    expect(find.text('Sessao atual'), findsOneWidget);
    expect(find.text('Entrar'), findsNothing);
  });
}

Widget _testApp(AuthStore store, Widget home, {bool wrapMaterial = true}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider(create: (_) => AppProvider()..initialize()),
      ],
      child: wrapMaterial ? MaterialApp(home: home) : home,
    );
