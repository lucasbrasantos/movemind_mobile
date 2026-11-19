import 'meal_real_test_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/pages/login_page.dart';
import 'package:movemind/features/auth/pages/session_expired_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/features/profile/pages/settings_page.dart';
import 'package:movemind/features/startup/pages/session_loading_page.dart';

import 'test_helpers.dart';
import 'profile_test_helpers.dart';

Future<AuthStore> _pumpAuthenticatedApp(WidgetTester tester) async {
  final storage = MemorySessionStorage()
    ..value = StoredSession(
      token: 'saved-token',
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
  final auth = buildAuthStore(
    storage: storage,
    handler: (_) async => jsonResponse(envelope(sessionPayload())),
  );
  await auth.initialize();
  addTearDown(auth.dispose);
  final app = buildAppProvider();
  await app.initialize();
  addTearDown(app.dispose);
  await tester.pumpWidget(
    AppProviders(
      appProvider: app,
      authStore: auth,
        realMealStore: buildRealMealStore(auth),
      homeStore: buildHomeStore(auth),
      profileStore: buildProfileStore(auth),
      child: const MyApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  expect(find.byType(HomePage), findsOneWidget);
  return auth;
}

Future<void> _openPreview(WidgetTester tester) async {
  if (find.byType(SettingsPage).evaluate().isEmpty) {
    await tester.tap(find.byKey(const Key('home.nav.Perfil')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.settings')));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.text('Visualizar tela de teste'));
  await tester.tap(find.text('Visualizar tela de teste'));
}

void main() {
  testWidgets('debug screen 1 previews expiration without ending the session', (
    tester,
  ) async {
    dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nDEBUG_SCREENS=true\nCURRENT_SCREEN=1',
    );
    final auth = await _pumpAuthenticatedApp(tester);
    await _openPreview(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SessionExpiredPage), findsOneWidget);
    expect(auth.status, AuthStatus.authenticated);
    await tester.tap(find.text('Entrar novamente'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(auth.status, AuthStatus.authenticated);

    await _openPreview(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fechar prévia'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);

    await _openPreview(tester);
    await tester.pumpAndSettle();
    await auth.logout();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(SessionExpiredPage), findsNothing);
  });

  testWidgets('debug screen 2 previews the animated startup', (tester) async {
    dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nDEBUG_SCREENS=true\nCURRENT_SCREEN=2',
    );
    final auth = await _pumpAuthenticatedApp(tester);
    await _openPreview(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SessionLoadingPage), findsOneWidget);
    expect(find.byKey(const Key('startup.pulse')), findsOneWidget);
    expect(auth.status, AuthStatus.authenticated);
    await tester.tap(find.byTooltip('Fechar prévia'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('disabled previews stay hidden and cannot open from a route', (
    tester,
  ) async {
    dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nDEBUG_SCREENS=false\nCURRENT_SCREEN=1',
    );
    await _pumpAuthenticatedApp(tester);
    await tester.tap(find.byKey(const Key('home.nav.Perfil')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.settings')));
    await tester.pumpAndSettle();
    expect(find.text('Visualizar tela de teste'), findsNothing);
    Navigator.of(
      tester.element(find.byType(SettingsPage)),
    ).pushNamed(AppRoutes.debugPreview);
    await tester.pumpAndSettle();
    expect(find.byType(SessionExpiredPage), findsNothing);
    expect(find.byTooltip('Fechar prévia'), findsNothing);
  });

  testWidgets('unknown debug screen shows configuration guidance', (
    tester,
  ) async {
    dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nDEBUG_SCREENS=true\nCURRENT_SCREEN=99',
    );
    await _pumpAuthenticatedApp(tester);
    await _openPreview(tester);
    await tester.pumpAndSettle();
    expect(find.text('Prévia indisponível'), findsOneWidget);
    expect(find.textContaining('CURRENT_SCREEN inválido'), findsOneWidget);
  });

  testWidgets('preview route never bypasses authentication', (tester) async {
    dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nDEBUG_SCREENS=true\nCURRENT_SCREEN=1',
    );
    final auth = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (_) async => jsonResponse(envelope(null)),
    );
    await auth.initialize();
    addTearDown(auth.dispose);
    final app = buildAppProvider();
    await app.initialize();
    addTearDown(app.dispose);
    await tester.pumpWidget(
      AppProviders(
        appProvider: app,
        authStore: auth,
        realMealStore: buildRealMealStore(auth),
        homeStore: buildHomeStore(auth),
        profileStore: buildProfileStore(auth),
        child: const MyApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    Navigator.of(
      tester.element(find.byType(LoginPage)),
    ).pushNamed(AppRoutes.debugPreview);
    await tester.pumpAndSettle();
    expect(find.byType(SessionExpiredPage), findsNothing);
    expect(find.byType(LoginPage), findsWidgets);
  });
}
