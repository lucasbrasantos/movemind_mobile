import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/core/storage/session_storage.dart';

class _KeyStore extends FlutterSecureStorage {
  final values = <String, String>{};
  bool failDelete = false;
  String? failWrite;
  @override
  Future<Map<String, String>> readAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => Map.of(values);
  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (key == failWrite) throw StateError('write failed');
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (failDelete) throw StateError('delete failed');
    values.remove(key);
  }
}

void main() {
  test('legacy sessions remain readable and new saves are complete', () async {
    final keyStore = _KeyStore()
      ..values.addAll({
        'auth_token': 'legacy',
        'auth_expires_at': DateTime.now()
            .toUtc()
            .add(const Duration(hours: 1))
            .toIso8601String(),
      });
    final storage = SecureSessionStorage(storage: keyStore);
    expect((await storage.read())?.token, 'legacy');
    await storage.save(
      token: 'new',
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
    expect((await storage.read())?.token, 'new');
  });
  test(
    'failed physical deletion cannot restore the previous session',
    () async {
      final keyStore = _KeyStore();
      final storage = SecureSessionStorage(storage: keyStore);
      await storage.save(
        token: 'current',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );
      keyStore.failDelete = true;
      await expectLater(storage.clear(), throwsStateError);
      expect(await SecureSessionStorage(storage: keyStore).read(), isNull);
    },
  );
  test('partial save is never restored even when cleanup also fails', () async {
    final keyStore = _KeyStore()
      ..failWrite = 'auth_expires_at'
      ..failDelete = true;
    final storage = SecureSessionStorage(storage: keyStore);
    await expectLater(
      storage.save(
        token: 'partial',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
      throwsStateError,
    );
    expect(await SecureSessionStorage(storage: keyStore).read(), isNull);
  });
}
