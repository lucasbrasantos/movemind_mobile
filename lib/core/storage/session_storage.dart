import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredSession {
  const StoredSession({required this.token, required this.expiresAt});
  final String token;
  final DateTime expiresAt;
}

abstract class SessionStorage {
  Future<StoredSession?> read();
  Future<void> save({required String token, required DateTime expiresAt});
  Future<void> clear();
}

class SecureSessionStorage implements SessionStorage {
  SecureSessionStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  static const _tokenKey = 'auth_token';
  static const _expiresAtKey = 'auth_expires_at';
  static const _stateKey = 'auth_session_state';
  final FlutterSecureStorage _storage;

  @override
  Future<StoredSession?> read() async {
    final values = await _storage.readAll();
    final state = values[_stateKey];
    // Ausência do marcador preserva sessões anteriores à atualização.
    if (state != null && state != 'active') return null;
    final token = values[_tokenKey];
    final expiresAt = DateTime.tryParse(values[_expiresAtKey] ?? '');
    if (token == null || token.isEmpty || expiresAt == null) {
      if (token != null || values[_expiresAtKey] != null) await clear();
      return null;
    }
    return StoredSession(token: token, expiresAt: expiresAt.toUtc());
  }

  @override
  Future<void> save({
    required String token,
    required DateTime expiresAt,
  }) async {
    try {
      await _storage.write(key: _stateKey, value: 'pending');
      await _storage.write(key: _tokenKey, value: token);
      await _storage.write(
        key: _expiresAtKey,
        value: expiresAt.toUtc().toIso8601String(),
      );
      await _storage.write(key: _stateKey, value: 'active');
    } catch (_) {
      try {
        await clear();
      } catch (_) {}
      rethrow;
    }
  }

  @override
  Future<void> clear() async {
    Object? failure;
    // Mesmo se a remoção física falhar, o marcador impede restauração posterior.
    try {
      await _storage.write(key: _stateKey, value: 'revoked');
    } catch (error) {
      failure = error;
    }
    for (final key in [_tokenKey, _expiresAtKey]) {
      try {
        await _storage.delete(key: key);
      } catch (error) {
        failure ??= error;
      }
    }
    if (failure != null) throw failure;
  }
}
