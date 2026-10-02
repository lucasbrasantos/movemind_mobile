import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/core/storage/onboarding_storage.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/onboarding/providers/onboarding_gate.dart';

import 'test_helpers.dart';

class MemoryOnboardingStorage implements OnboardingStorage {
  final complete = <int>{};
  bool failRead = false;
  bool failWrite = false;

  @override
  Future<bool> isComplete(int userId) async {
    if (failRead) throw StateError('read');
    return complete.contains(userId);
  }

  @override
  Future<void> markComplete(int userId) async {
    if (failWrite) throw StateError('write');
    complete.add(userId);
  }
}

void main() {
  Future<void> signIn(AuthStore auth) async {
    if (auth.status == AuthStatus.initializing) {
      await auth.initialize();
    }
    final success = await auth.login(
      email: 'usuario@movemind.local',
      password: 'senha',
    );
    expect(success, isTrue);
    await Future<void>.delayed(Duration.zero);
  }

  test('first login shows onboarding and completion survives logout', () async {
    final session = MemorySessionStorage();
    final auth = buildAuthStore(
      storage: session,
      handler: (request) async => jsonResponse(envelope(authPayload())),
    );
    final storage = MemoryOnboardingStorage();
    final gate = OnboardingGate(
      authStore: auth,
      storage: storage,
      enabled: true,
      force: false,
    );
    await signIn(auth);
    expect(gate.readyFor(7), isTrue);
    expect(gate.shouldShow, isTrue);
    expect(await gate.complete(), isTrue);
    expect(gate.shouldShow, isFalse);
    await auth.logout();
    await signIn(auth);
    expect(gate.shouldShow, isFalse);
    gate.dispose();
    auth.dispose();
  });

  test('debug force reopens only on a new authenticated entry', () async {
    final auth = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (request) async => jsonResponse(envelope(authPayload())),
    );
    final storage = MemoryOnboardingStorage()..complete.add(7);
    final gate = OnboardingGate(
      authStore: auth,
      storage: storage,
      enabled: true,
      force: true,
    );
    await signIn(auth);
    expect(gate.shouldShow, isTrue);
    expect(await gate.complete(), isTrue);
    expect(gate.shouldShow, isFalse);
    await auth.logout();
    await signIn(auth);
    expect(gate.shouldShow, isTrue);
    gate.dispose();
    auth.dispose();
  });

  test('storage failure retains the wizard for retry', () async {
    final auth = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (request) async => jsonResponse(envelope(authPayload())),
    );
    final storage = MemoryOnboardingStorage()..failWrite = true;
    final gate = OnboardingGate(
      authStore: auth,
      storage: storage,
      enabled: true,
      force: false,
    );
    await signIn(auth);
    expect(await gate.complete(), isFalse);
    expect(gate.shouldShow, isTrue);
    storage.failWrite = false;
    expect(await gate.complete(), isTrue);
    gate.dispose();
    auth.dispose();
  });

  test('disabled skips local lookup', () async {
    final auth = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (request) async => jsonResponse(envelope(authPayload())),
    );
    final gate = OnboardingGate(
      authStore: auth,
      storage: MemoryOnboardingStorage()..failRead = true,
      enabled: false,
      force: true,
    );
    await signIn(auth);
    expect(gate.readyFor(7), isTrue);
    expect(gate.shouldShow, isFalse);
    gate.dispose();
    auth.dispose();
  });

  test('account switch resolves the marker for the new user', () async {
    var account = 7;
    final auth = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (request) async {
        final payload = authPayload();
        (payload['usuario'] as Map<String, dynamic>)['id'] = account;
        return jsonResponse(envelope(payload));
      },
    );
    final storage = MemoryOnboardingStorage()..complete.add(7);
    final gate = OnboardingGate(
      authStore: auth,
      storage: storage,
      enabled: true,
      force: false,
    );
    await signIn(auth);
    expect(gate.shouldShow, isFalse);
    await auth.logout();
    account = 8;
    await signIn(auth);
    expect(gate.readyFor(8), isTrue);
    expect(gate.shouldShow, isTrue);
    expect(storage.complete, contains(7));
    gate.dispose();
    auth.dispose();
  });
}
