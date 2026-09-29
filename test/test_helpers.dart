import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/app/app_provider.dart';
import 'package:movemind/core/storage/theme_preference_storage.dart';
import 'package:movemind/features/auth/data/auth_service.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';

class MemoryThemeStorage implements ThemePreferenceStorage {
  MemoryThemeStorage({this.value});
  String? value;
  final writes = <String>[];
  bool failRead = false;
  bool failWrite = false;

  @override
  Future<String?> read() async {
    if (failRead) throw StateError('Preference read failed');
    return value;
  }

  @override
  Future<void> write(String mode) async {
    if (failWrite) throw StateError('Preference write failed');
    writes.add(mode);
    value = mode;
  }
}

AppProvider buildAppProvider({MemoryThemeStorage? storage}) =>
    AppProvider(themeStorage: storage ?? MemoryThemeStorage());

class MemorySessionStorage implements SessionStorage {
  StoredSession? value;
  int clearCount = 0;

  @override
  Future<void> clear() async {
    clearCount++;
    value = null;
  }

  @override
  Future<StoredSession?> read() async => value;

  @override
  Future<void> save({
    required String token,
    required DateTime expiresAt,
  }) async {
    value = StoredSession(token: token, expiresAt: expiresAt);
  }
}

Map<String, dynamic> envelope(
  Object? payload, {
  bool success = true,
  String error = '',
}) => {
  'isRequestSuccessful': success,
  'message': '',
  'errorMessage': error,
  'showSuccessMessage': false,
  'payload': payload,
};

http.Response jsonResponse(Object? body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

AuthStore buildAuthStore({
  required MemorySessionStorage storage,
  required Future<http.Response> Function(http.Request request) handler,
  Duration timeout = const Duration(seconds: 1),
}) {
  AuthStore? store;
  final client = ApiClient(
    baseUrl: 'http://localhost:5013',
    timeout: timeout,
    tokenProvider: () => store?.token,
    onUnauthorized: () => store?.handleUnauthorized() ?? Future.value(),
    httpClient: MockClient(handler),
  );
  store = AuthStore(authService: AuthService(client), sessionStorage: storage);
  return store;
}

Map<String, dynamic> authPayload() => {
  'token': 'jwt-token',
  'expiresAt': DateTime.now()
      .toUtc()
      .add(const Duration(hours: 1))
      .toIso8601String(),
  'usuario': {
    'id': 7,
    'aspNetUserId': 'identity-id',
    'nomeCompleto': 'Usuario Teste',
    'nomeSocial': null,
    'email': 'usuario@movemind.local',
  },
  'roles': ['Usuario'],
};

Map<String, dynamic> sessionPayload() => {
  'autenticado': true,
  'aspNetUserId': 'identity-id',
  'usuarioId': 7,
  'email': 'usuario@movemind.local',
  'roles': ['Usuario'],
};
