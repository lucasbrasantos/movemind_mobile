import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/app/app_provider.dart';
import 'package:movemind/core/storage/theme_preference_storage.dart';
import 'package:movemind/features/auth/data/auth_service.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/data/home_service.dart';
import 'package:movemind/features/home/providers/home_store.dart';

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

Map<String, dynamic> homeGoalPayload({
  String start = '2026-10-02',
  String end = '2026-10-02',
  String periodicity = 'diaria',
  num target = 2300,
  num achieved = 1690,
  num percentage = 73.48,
  bool configured = true,
  bool defaultApplied = false,
}) => {
  'inicio': start,
  'fim': end,
  'periodicidade': periodicity,
  'alvo': target,
  'realizado': achieved,
  'percentual': percentage,
  'metaConfigurada': configured,
  'metaPadraoAplicada': defaultApplied,
};

Map<String, dynamic> homeWaterPayload({
  String date = '2026-10-02',
  int consumed = 1690,
  int records = 2,
  Map<String, dynamic>? period,
}) => {
  'data': date,
  'totalConsumidoMl': consumed,
  'quantidadeRegistros': records,
  'periodoMeta': period ?? homeGoalPayload(start: date, end: date),
};

Map<String, dynamic> homeSleepPayload({
  String date = '2026-10-02',
  int minutes = 405,
  int records = 1,
  num? dailyGoal = 480,
  List<Map<String, dynamic>>? periods,
}) => {
  'inicio': date,
  'fim': date,
  'totalMinutos': minutes,
  'quantidadeRegistros': records,
  'metaDiariaMinutos': dailyGoal,
  'periodosMeta':
      periods ??
      [
        homeGoalPayload(
          start: date,
          end: date,
          target: 480,
          achieved: minutes,
          percentage: 84.38,
        ),
      ],
};

HomeStore buildHomeStore(
  AuthStore authStore, {
  Future<http.Response> Function(http.Request request)? handler,
}) {
  final client = ApiClient(
    baseUrl: 'http://localhost:5013',
    timeout: const Duration(seconds: 2),
    tokenProvider: () => authStore.token,
    onUnauthorized: authStore.handleUnauthorized,
    httpClient: MockClient(
      handler ??
          (request) async {
            final payload = switch (request.url.path) {
              '/api/v1/me' => {
                ...authPayload()['usuario'] as Map<String, dynamic>,
                'id': authStore.sessionInfo?.userId ?? 7,
              },
              '/api/v1/me/prioridades' => {
                'tipos': ['agua', 'sono'],
              },
              '/api/v1/me/registros/agua/resumo-diario' => homeWaterPayload(),
              '/api/v1/me/registros/sono/resumo' => homeSleepPayload(),
              _ => throw StateError(
                'Unexpected Home request: ${request.url.path}',
              ),
            };
            return jsonResponse(envelope(payload));
          },
    ),
  );
  final store = HomeStore(service: HomeService(client), authStore: authStore);
  addTearDown(store.dispose);
  return store;
}
