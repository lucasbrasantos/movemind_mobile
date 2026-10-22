import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/data/auth_challenge_storage.dart';
import 'package:movemind/features/auth/data/auth_service.dart';
import 'package:movemind/features/auth/data/google_auth_service.dart';
import 'package:movemind/features/auth/models/auth_challenge.dart';
import 'package:movemind/features/auth/pages/auth_flow_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'test_helpers.dart';

class MemoryChallengeStorage implements AuthChallengeStorage {
  AuthChallenge? value;
  @override
  Future<AuthChallenge?> read() async => value;
  @override
  Future<void> save(AuthChallenge challenge) async {
    value = challenge;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

class _Google implements GoogleAuthService {
  Future<String?> Function() result = () async => 'temporary-google-credential';
  @override
  Future<String?> authenticate() => result();
}

class _BlockingStorage extends MemorySessionStorage {
  final saving = Completer<void>();
  final release = Completer<void>();
  @override
  Future<void> save({
    required String token,
    required DateTime expiresAt,
  }) async {
    saving.complete();
    await release.future;
    await super.save(token: token, expiresAt: expiresAt);
  }
}

class _FailingSaveStorage extends MemorySessionStorage {
  @override
  Future<void> save({
    required String token,
    required DateTime expiresAt,
  }) async => throw StateError('save failed');
}

class _LateFailingClearStorage extends MemorySessionStorage {
  bool fail = false;
  @override
  Future<void> clear() async {
    if (fail) throw StateError('clear failed');
    await super.clear();
  }
}

Map<String, dynamic> challengePayload() => {
  'desafioId': '021a4444-1111-2222-3333-444444444444',
  'emailMascarado': 'p***@example.test',
  'expiraEm': DateTime.now()
      .toUtc()
      .add(const Duration(minutes: 5))
      .toIso8601String(),
  'reenviarEm': DateTime.now()
      .toUtc()
      .add(const Duration(seconds: 60))
      .toIso8601String(),
};
http.Response businessError(String code, {Object? payload, int status = 409}) =>
    jsonResponse({
      ...envelope(payload, success: false, error: code),
      'code': code,
    }, status: status);

AuthStore _store({
  required Future<http.Response> Function(http.Request) handler,
  MemorySessionStorage? storage,
  MemoryChallengeStorage? pending,
  _Google? google,
}) {
  late AuthStore auth;
  final api = ApiClient(
    baseUrl: 'http://test.local',
    timeout: const Duration(seconds: 10),
    tokenProvider: () => auth.token,
    onUnauthorized: () => auth.handleUnauthorized(),
    httpClient: MockClient(handler),
  );
  auth = AuthStore(
    authService: AuthService(api),
    sessionStorage: storage ?? MemorySessionStorage(),
    challengeStorage: pending,
    googleService: google,
  );
  return auth;
}

void main() {
  test(
    'confirmed password reset stays successful when local cleanup fails',
    () async {
      final storage = _LateFailingClearStorage();
      final pending = MemoryChallengeStorage()
        ..value = AuthChallenge.fromJson(challengePayload());
      final auth = _store(
        storage: storage,
        pending: pending,
        handler: (r) async => jsonResponse(
          envelope(
            r.url.path.endsWith('/forgot')
                ? challengePayload()
                : {'senhaRedefinida': true},
          ),
        ),
      );
      await auth.initialize();
      await auth.forgotPassword('pessoa@example.test');
      storage.fail = true;
      expect(await auth.resetPassword('123456', 'SenhaTeste#123'), isTrue);
      expect(auth.step, AuthStep.login);
      expect(auth.token, isNull);
      expect(auth.errorMessage, isNull);
      expect(pending.value, isNull);
      expect(auth.notice, contains('Senha definida'));
      auth.dispose();
    },
  );
  test(
    'registration persists only confirmation metadata and confirmation saves the session',
    () async {
      final storage = MemorySessionStorage();
      final pending = MemoryChallengeStorage();
      final auth = _store(
        storage: storage,
        pending: pending,
        handler: (r) async {
          expect(r.headers['authorization'], isNull);
          if (r.url.path.endsWith('register')) {
            expect(jsonDecode(r.body), {
              'nomeCompleto': 'Pessoa',
              'email': 'pessoa@example.test',
              'senha': 'Senha#123',
            });
            return jsonResponse(envelope(challengePayload()));
          }
          return jsonResponse(envelope(authPayload()));
        },
      );
      await auth.initialize();
      expect(
        await auth.register(
          name: 'Pessoa',
          email: 'pessoa@example.test',
          password: 'Senha#123',
        ),
        isTrue,
      );
      expect(auth.step, AuthStep.confirmEmail);
      expect(auth.token, isNull);
      final serialized = jsonEncode(pending.value!.toJson());
      expect(serialized, isNot(contains('Senha#123')));
      expect(serialized, isNot(contains('pessoa@example.test')));
      expect(await auth.confirmEmail('123456'), isTrue);
      expect(storage.value?.token, 'jwt-token');
      expect(pending.value, isNull);
      expect(auth.isAuthenticated, isTrue);
      auth.dispose();
    },
  );

  test(
    'pending confirmation is restored and SMTP failure still opens explicit resend',
    () async {
      final pending = MemoryChallengeStorage()
        ..value = AuthChallenge.fromJson(challengePayload());
      final auth = _store(
        pending: pending,
        handler: (_) async => businessError(
          'email_delivery_failed',
          payload: challengePayload(),
          status: 503,
        ),
      );
      await auth.initialize();
      expect(auth.step, AuthStep.confirmEmail);
      await auth.cancelFlow();
      auth.showStep(AuthStep.register);
      expect(
        await auth.register(
          name: 'Pessoa',
          email: 'pessoa@example.test',
          password: 'Senha#123',
        ),
        isFalse,
      );
      expect(auth.step, AuthStep.confirmEmail);
      expect(auth.challenge, isNotNull);
      expect(auth.token, isNull);
      auth.dispose();
    },
  );

  test(
    'recovery metadata and code are not persisted and reset returns to login',
    () async {
      final pending = MemoryChallengeStorage();
      final auth = _store(
        pending: pending,
        handler: (r) async => jsonResponse(
          envelope(
            r.url.path.endsWith('forgot')
                ? challengePayload()
                : {'senhaRedefinida': true},
          ),
        ),
      );
      await auth.initialize();
      await auth.forgotPassword('pessoa@example.test');
      expect(auth.step, AuthStep.resetPassword);
      expect(pending.value, isNull);
      expect(await auth.resetPassword('123456', 'Senha#123'), isTrue);
      expect(auth.step, AuthStep.login);
      expect(auth.token, isNull);
      expect(auth.notice, contains('Senha definida'));
      auth.dispose();
    },
  );

  test(
    'late login response after logout does not save or reopen a session',
    () async {
      final response = Completer<http.Response>();
      final storage = MemorySessionStorage();
      final auth = _store(storage: storage, handler: (_) => response.future);
      await auth.initialize();
      final login = auth.login(
        email: 'pessoa@example.test',
        password: 'Senha#123',
      );
      await auth.logout();
      response.complete(jsonResponse(envelope(authPayload())));
      expect(await login, isFalse);
      expect(storage.value, isNull);
      expect(auth.token, isNull);
      expect(auth.status, AuthStatus.unauthenticated);
      auth.dispose();
    },
  );

  test(
    'logout is serialized after an in-flight secure-storage write',
    () async {
      final storage = _BlockingStorage();
      final auth = _store(
        storage: storage,
        handler: (_) async => jsonResponse(envelope(authPayload())),
      );
      await auth.initialize();
      final login = auth.login(
        email: 'pessoa@example.test',
        password: 'Senha#123',
      );
      await storage.saving.future;
      final logout = auth.logout();
      expect(auth.token, isNull);
      storage.release.complete();
      await logout;
      expect(await login, isFalse);
      expect(storage.value, isNull);
      expect(auth.status, AuthStatus.unauthenticated);
      auth.dispose();
    },
  );

  test(
    'cancel invalidates an in-flight login and failed secure storage never authenticates',
    () async {
      final response = Completer<http.Response>();
      final auth = _store(handler: (_) => response.future);
      await auth.initialize();
      final login = auth.login(
        email: 'pessoa@example.test',
        password: 'Senha#123',
      );
      await auth.cancelFlow();
      response.complete(jsonResponse(envelope(authPayload())));
      expect(await login, isFalse);
      expect(auth.token, isNull);
      auth.dispose();
      final failed = _store(
        storage: _FailingSaveStorage(),
        handler: (_) async => jsonResponse(envelope(authPayload())),
      );
      await failed.initialize();
      expect(
        await failed.login(email: 'pessoa@example.test', password: 'Senha#123'),
        isFalse,
      );
      expect(failed.isAuthenticated, isFalse);
      expect(failed.errorMessage, contains('segurança'));
      failed.dispose();
    },
  );

  test(
    'Google cancellation is silent and a late chooser cannot replace a later account',
    () async {
      final google = _Google()..result = () async => null;
      var requests = 0;
      final auth = _store(
        google: google,
        handler: (_) async {
          requests++;
          return jsonResponse(envelope(authPayload()));
        },
      );
      await auth.initialize();
      expect(await auth.signInWithGoogle(), isFalse);
      expect(requests, 0);
      expect(auth.errorMessage, isNull);
      final chooser = Completer<String?>();
      google.result = () => chooser.future;
      final signingIn = auth.signInWithGoogle();
      await auth.logout();
      await auth.login(email: 'pessoa@example.test', password: 'Senha#123');
      chooser.complete('stale-credential');
      expect(await signingIn, isFalse);
      expect(requests, 1);
      expect(auth.token, 'jwt-token');
      auth.dispose();
    },
  );

  test(
    'Google collision proves the existing account and persists only the linked session',
    () async {
      final storage = MemorySessionStorage();
      final linkResponse = Completer<http.Response>();
      final linking = Completer<void>();
      final google = _Google();
      final auth = _store(
        storage: storage,
        google: google,
        handler: (r) async {
          if (r.url.path.endsWith('/google')) {
            return businessError(
              'google_link_required',
              payload: {'email': 'pessoa@example.test'},
            );
          }
          if (r.url.path.endsWith('/login')) {
            return jsonResponse(
              envelope({...authPayload(), 'token': 'proof-token'}),
            );
          }
          expect(r.url.path, '/api/v1/auth/google/link');
          expect(r.headers['authorization'], 'Bearer proof-token');
          linking.complete();
          return linkResponse.future;
        },
      );
      await auth.initialize();
      await auth.signInWithGoogle();
      expect(auth.step, AuthStep.googleLink);
      expect(auth.linkEmail, 'pessoa@example.test');
      final login = auth.login(
        email: 'pessoa@example.test',
        password: 'Senha#123',
      );
      await linking.future;
      expect(auth.token, isNull);
      expect(storage.value, isNull);
      linkResponse.complete(
        jsonResponse(envelope({...authPayload(), 'token': 'linked-token'})),
      );
      expect(await login, isTrue);
      expect(storage.value?.token, 'linked-token');
      expect(auth.isAuthenticated, isTrue);
      auth.dispose();
    },
  );

  test(
    'invalid Google credential and wrong reauthentication password preserve a valid MoveMind session',
    () async {
      final storage = MemorySessionStorage()
        ..value = StoredSession(
          token: 'current-token',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        );
      var recentRequired = false;
      final auth = _store(
        storage: storage,
        google: _Google(),
        handler: (r) async {
          if (r.url.path.endsWith('/session')) {
            return jsonResponse(envelope(sessionPayload()));
          }
          if (r.url.path.endsWith('/login')) {
            expect(r.headers['authorization'], isNull);
            return businessError('invalid_credentials', status: 401);
          }
          return businessError(
            recentRequired
                ? 'recent_auth_required'
                : 'invalid_google_credential',
            status: recentRequired ? 403 : 400,
          );
        },
      );
      await auth.initialize();
      await auth.signInWithGoogle(connect: true);
      expect(auth.token, 'current-token');
      expect(auth.isAuthenticated, isTrue);
      recentRequired = true;
      await auth.signInWithGoogle(connect: true);
      expect(auth.step, AuthStep.googleLink);
      await auth.login(email: 'pessoa@example.test', password: 'incorreta');
      expect(auth.token, 'current-token');
      expect(auth.isAuthenticated, isTrue);
      auth.dispose();
    },
  );

  test(
    'multiple submissions share one operation and no code is submitted without a challenge',
    () async {
      final response = Completer<http.Response>();
      var requests = 0;
      final auth = _store(
        handler: (_) {
          requests++;
          return response.future;
        },
      );
      await auth.initialize();
      final first = auth.register(
        name: 'Pessoa',
        email: 'pessoa@example.test',
        password: 'Senha#123',
      );
      expect(
        await auth.register(
          name: 'Pessoa',
          email: 'pessoa@example.test',
          password: 'Senha#123',
        ),
        isFalse,
      );
      response.complete(jsonResponse(envelope(challengePayload())));
      await first;
      expect(requests, 1);
      auth.dispose();
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'registration and recovery support ${brightness.name} with large text and keyboard',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = _store(
          handler: (_) async => jsonResponse(envelope(challengePayload())),
        );
        await auth.initialize();
        auth.showStep(AuthStep.register);
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: auth,
            child: MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.dark()
                  : AppTheme.light(),
              builder: (_, child) => MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 780),
                  textScaler: TextScaler.linear(2),
                  viewInsets: EdgeInsets.only(bottom: 280),
                ),
                child: child!,
              ),
              home: const AuthFlowPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final confirmation = find.byKey(const Key('auth.confirm_password'));
        await tester.ensureVisible(confirmation);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        auth.showStep(AuthStep.forgotPassword);
        await tester.pumpAndSettle();
        expect(find.text('Recupere seu acesso'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        auth.dispose();
      },
    );
  }

  testWidgets(
    'public registration route opens registration while protected route stays behind login',
    (tester) async {
      final auth = _store(handler: (_) async => jsonResponse(envelope(null)));
      await auth.initialize();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: MaterialApp(
            theme: AppTheme.light(),
            initialRoute: AppRoutes.register,
            onGenerateRoute: (s) =>
                RouteGenerator.generateRoute(s, authStatus: auth.status),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Crie sua conta'), findsOneWidget);
      await auth.cancelFlow();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.light(),
            initialRoute: AppRoutes.settings,
            onGenerateRoute: (s) =>
                RouteGenerator.generateRoute(s, authStatus: auth.status),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bem-vindo de volta'), findsOneWidget);
      expect(find.text('Métodos de acesso'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      auth.dispose();
    },
  );
}
