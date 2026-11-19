import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/data/auth_service.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/auth/pages/login_page.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/shared/widgets/app_feedback.dart';
import 'meal_real_test_helpers.dart';
import 'profile_test_helpers.dart';
import 'test_helpers.dart';

void main() {
  setUp(() => dotenv.loadFromString(envString: 'APP_NAME=MoveMind'));
  MemorySessionStorage saved() => MemorySessionStorage()
    ..value = StoredSession(
      token: 'saved-token',
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );

  for (final (name, handler)
      in <(String, Future<http.Response> Function(http.Request))>[
        (
          'connection refused',
          (_) async => throw const SocketException('refused'),
        ),
        ('timeout', (_) async => throw TimeoutException('timeout')),
        (
          'API unavailable',
          (_) async => jsonResponse({
            ...envelope(null, success: false),
            'code': 'internal_error',
          }, status: 503),
        ),
        ('HTML proxy', (_) async => http.Response('<html>502</html>', 502)),
        (
          'missing endpoint',
          (_) async => jsonResponse({
            ...envelope(null, success: false),
            'code': 'endpoint_not_found',
          }, status: 404),
        ),
        (
          'malformed success',
          (_) async => jsonResponse(envelope({'unknown': 'invalid'})),
        ),
        (
          'business failure in 2xx',
          (_) async => jsonResponse(envelope(null, success: false)),
        ),
      ]) {
    test(
      'startup preserves saved credentials and blocks access on $name',
      () async {
        final storage = saved();
        var calls = 0;
        final auth = buildAuthStore(
          storage: storage,
          handler: (request) {
            calls++;
            return handler(request);
          },
        );
        addTearDown(auth.dispose);
        await auth.initialize();
        expect(auth.status, AuthStatus.initializationFailed);
        expect(auth.isAuthenticated, isFalse);
        expect(auth.errorMessage, isNotEmpty);
        expect(storage.value?.token, 'saved-token');
        expect(storage.clearCount, 0);
        expect(calls, 1);
        expect(await auth.login(email: 'u@test.com', password: 'p'), isFalse);
        expect(calls, 1);
      },
    );
  }

  test(
    'explicit retry restores the same session without rewriting or removing it',
    () async {
      final storage = saved();
      var calls = 0;
      final auth = buildAuthStore(
        storage: storage,
        handler: (_) async {
          calls++;
          return calls == 1
              ? http.Response('', 503)
              : jsonResponse(envelope(sessionPayload()));
        },
      );
      addTearDown(auth.dispose);
      await auth.initialize();
      expect(calls, 1);
      await auth.initialize();
      expect(auth.isAuthenticated, isTrue);
      expect(auth.errorMessage, isNull);
      expect(auth.token, 'saved-token');
      expect(storage.clearCount, 0);
      expect(calls, 2);
    },
  );

  test(
    'expiration while waiting invalidates late validation success or failure',
    () async {
      for (final response in [
        jsonResponse(envelope(sessionPayload())),
        http.Response('', 503),
      ]) {
        var now = DateTime.utc(2026, 10, 22, 10);
        final storage = MemorySessionStorage()
          ..value = StoredSession(
            token: 'saved-token',
            expiresAt: now.add(const Duration(seconds: 10)),
          );
        final responseGate = Completer<http.Response>();
        final started = Completer<void>();
        late AuthStore auth;
        final client = ApiClient(
          baseUrl: 'https://local.test',
          timeout: const Duration(seconds: 1),
          tokenProvider: () => auth.token,
          onUnauthorized: () => auth.handleUnauthorized(),
          httpClient: MockClient((_) {
            started.complete();
            return responseGate.future;
          }),
          diagnosticLogger: (_) {},
        );
        auth = AuthStore(
          authService: AuthService(client),
          sessionStorage: storage,
          clock: () => now,
        );
        final initial = auth.initialize();
        await started.future;
        now = now.add(const Duration(seconds: 11));
        responseGate.complete(response);
        await initial;
        expect(auth.status, AuthStatus.sessionExpired);
        expect(storage.value, isNull);
        auth.dispose();
      }
    },
  );

  test(
    'logout during retry discards late success and duplicate retries',
    () async {
      final storage = saved();
      final started = Completer<void>();
      final response = Completer<http.Response>();
      var calls = 0;
      final auth = buildAuthStore(
        storage: storage,
        handler: (_) {
          if (++calls == 1) return Future.value(http.Response('', 503));
          started.complete();
          return response.future;
        },
      );
      addTearDown(auth.dispose);
      await auth.initialize();
      final retry = auth.initialize();
      await started.future;
      await auth.initialize();
      expect(calls, 2);
      await auth.logout();
      response.complete(jsonResponse(envelope(sessionPayload())));
      await retry;
      expect(auth.status, AuthStatus.unauthenticated);
      expect(auth.token, isNull);
      expect(storage.value, isNull);
    },
  );

  testWidgets(
    'startup recovery gates deep links, retries and clears old feedback at logout',
    (tester) async {
      final storage = saved();
      var available = false;
      final auth = buildAuthStore(
        storage: storage,
        handler: (_) async => available
            ? jsonResponse(envelope(sessionPayload()))
            : http.Response('', 503),
      );
      final home = buildHomeStore(auth);
      final app = buildAppProvider();
      final profile = buildProfileStore(auth);
      final meals = buildRealMealStore(auth);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        auth.dispose();
        app.dispose();
      });
      await auth.initialize();
      await tester.pumpWidget(
        AppProviders(
          appProvider: app,
          authStore: auth,
          homeStore: home,
          profileStore: profile,
          realMealStore: meals,
          child: const MyApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Tentar novamente'), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
      Navigator.of(
        tester.element(find.text('Tentar novamente')),
      ).pushNamed(AppRoutes.settings);
      await tester.pumpAndSettle();
      expect(find.text('Tentar novamente'), findsOneWidget);
      available = true;
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      AppFeedback.show(
        tester.element(find.byType(HomePage)),
        'Operação da sessão antiga.',
        actionLabel: 'Atualizar',
        onAction: () {},
      );
      await tester.pumpAndSettle();
      expect(find.text('Operação da sessão antiga.'), findsOneWidget);
      await auth.logout();
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Operação da sessão antiga.'), findsNothing);
      expect(storage.value, isNull);
    },
  );

  testWidgets(
    'recovery offers an explicit return to login that clears saved credentials',
    (tester) async {
      final storage = saved();
      final auth = buildAuthStore(
        storage: storage,
        handler: (_) async => http.Response('', 503),
      );
      final home = buildHomeStore(auth);
      final app = buildAppProvider();
      final meals = buildRealMealStore(auth);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        auth.dispose();
        app.dispose();
      });
      await auth.initialize();
      await tester.pumpWidget(
        AppProviders(
          appProvider: app,
          authStore: auth,
          homeStore: home,
          realMealStore: meals,
          child: const MyApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ir para o login'));
      await tester.tap(find.text('Ir para o login'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(storage.value, isNull);
    },
  );
}
