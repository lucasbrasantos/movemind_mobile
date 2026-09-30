import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/models/auth_models.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';

import 'test_helpers.dart';

class _FailingClearStorage extends MemorySessionStorage {
  @override
  Future<void> clear() async => throw StateError('Secure storage failed');
}

void main() {
  test('serializes login using the backend contract', () {
    expect(
      const LoginRequest(email: ' user@test.com ', password: 'secret').toJson(),
      {'Email': 'user@test.com', 'Senha': 'secret'},
    );
  });

  test('valid login stores token and exposes authenticated session', () async {
    final storage = MemorySessionStorage();
    late http.Request sent;
    final store = buildAuthStore(
      storage: storage,
      handler: (request) async {
        sent = request;
        return jsonResponse(envelope(authPayload()));
      },
    );
    await store.initialize();
    expect(
      await store.login(email: 'user@test.com', password: 'secret'),
      isTrue,
    );
    expect(jsonDecode(sent.body), {
      'Email': 'user@test.com',
      'Senha': 'secret',
    });
    expect(storage.value?.token, 'jwt-token');
    expect(store.status, AuthStatus.authenticated);
    expect(store.userEmail, 'usuario@movemind.local');
  });

  test(
    'invalid credentials do not invoke the authenticated 401 handler',
    () async {
      final storage = MemorySessionStorage();
      final store = buildAuthStore(
        storage: storage,
        handler: (_) async => jsonResponse(
          envelope(null, success: false, error: 'Credenciais invalidas.'),
          status: 401,
        ),
      );
      await store.initialize();
      final clearsBeforeLogin = storage.clearCount;
      expect(
        await store.login(email: 'user@test.com', password: 'bad'),
        isFalse,
      );
      expect(storage.clearCount, clearsBeforeLogin);
      expect(store.errorMessage, 'Credenciais invalidas.');
    },
  );

  test('restores only a locally valid session confirmed by the API', () async {
    final storage = MemorySessionStorage()
      ..value = StoredSession(
        token: 'saved-token',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );
    final store = buildAuthStore(
      storage: storage,
      handler: (request) async {
        expect(request.headers['authorization'], 'Bearer saved-token');
        return jsonResponse(envelope(sessionPayload()));
      },
    );
    await store.initialize();
    expect(store.status, AuthStatus.authenticated);
    expect(store.userEmail, 'usuario@movemind.local');
  });

  test('expired local session is cleared without an API call', () async {
    final storage = MemorySessionStorage()
      ..value = StoredSession(
        token: 'expired',
        expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      );
    var requests = 0;
    final store = buildAuthStore(
      storage: storage,
      handler: (_) async {
        requests++;
        return jsonResponse(envelope(sessionPayload()));
      },
    );
    await store.initialize();
    expect(requests, 0);
    expect(storage.value, isNull);
    expect(store.status, AuthStatus.sessionExpired);
  });

  test('missing session goes to login without an expiration warning', () async {
    final store = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (_) async => jsonResponse(envelope(sessionPayload())),
    );
    await store.initialize();
    expect(store.status, AuthStatus.unauthenticated);
    expect(store.errorMessage, isNull);
  });

  test('API denial of a saved session shows expiration', () async {
    final storage = MemorySessionStorage()
      ..value = StoredSession(
        token: 'saved-token',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );
    final store = buildAuthStore(
      storage: storage,
      handler: (_) async =>
          jsonResponse(envelope({...sessionPayload(), 'autenticado': false})),
    );
    await store.initialize();
    expect(store.status, AuthStatus.sessionExpired);
    expect(storage.value, isNull);
  });

  test('failed secure deletion never reopens the protected session', () async {
    final storage = _FailingClearStorage()
      ..value = StoredSession(
        token: 'saved-token',
        expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      );
    final store = buildAuthStore(
      storage: storage,
      handler: (_) async => jsonResponse(envelope(sessionPayload())),
    );
    await store.initialize();
    expect(store.status, AuthStatus.sessionExpired);
    expect(store.token, isNull);
    expect(store.isAuthenticated, isFalse);
  });

  test('rejected or unreachable session clears local authentication', () async {
    for (final (response, expectedStatus) in <(http.Response, AuthStatus)>[
      (http.Response('', 401), AuthStatus.sessionExpired),
      (http.Response('<html>not json</html>', 401), AuthStatus.sessionExpired),
      (http.Response('', 503), AuthStatus.unauthenticated),
    ]) {
      final storage = MemorySessionStorage()
        ..value = StoredSession(
          token: 'saved-token',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        );
      final store = buildAuthStore(
        storage: storage,
        handler: (_) async => response,
      );
      await store.initialize();
      expect(store.status, expectedStatus);
      expect(storage.value, isNull);
      expect(storage.clearCount, 1);
    }
  });

  test(
    'late validation success cannot reopen a session invalidated by 401',
    () async {
      final storage = MemorySessionStorage()
        ..value = StoredSession(
          token: 'saved-token',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        );
      final requestStarted = Completer<void>();
      final response = Completer<http.Response>();
      final store = buildAuthStore(
        storage: storage,
        handler: (_) {
          requestStarted.complete();
          return response.future;
        },
      );
      final initialization = store.initialize();
      await requestStarted.future;
      await store.handleUnauthorized();
      response.complete(jsonResponse(envelope(sessionPayload())));
      await initialization;
      expect(store.status, AuthStatus.sessionExpired);
      expect(store.token, isNull);
      expect(storage.clearCount, 1);
    },
  );

  test('401 during bootstrap clears and notifies only once', () async {
    final storage = MemorySessionStorage()
      ..value = StoredSession(
        token: 'saved-token',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );
    var notifications = 0;
    final store = buildAuthStore(
      storage: storage,
      handler: (_) async => http.Response('', 401),
    )..addListener(() => notifications++);

    await store.initialize();

    expect(storage.clearCount, 1);
    expect(notifications, 1);
    expect(store.status, AuthStatus.sessionExpired);
    expect(store.errorMessage, isNull);
  });

  test('concurrent unauthorized notifications share a single clear', () async {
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
    final before = storage.clearCount;
    await Future.wait([store.handleUnauthorized(), store.handleUnauthorized()]);
    expect(storage.clearCount, before + 1);
    expect(store.status, AuthStatus.sessionExpired);
    store.acknowledgeSessionExpiration();
    expect(store.status, AuthStatus.unauthenticated);
    await store.handleUnauthorized();
    expect(store.status, AuthStatus.unauthenticated);
    expect(storage.clearCount, before + 1);
  });

  test('logout clears memory and storage', () async {
    final storage = MemorySessionStorage();
    final store = buildAuthStore(
      storage: storage,
      handler: (_) async => jsonResponse(envelope(authPayload())),
    );
    await store.initialize();
    await store.login(email: 'user@test.com', password: 'secret');
    await store.logout();
    expect(storage.value, isNull);
    expect(store.token, isNull);
    expect(store.status, AuthStatus.unauthenticated);
  });
}
