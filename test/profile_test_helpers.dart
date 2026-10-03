import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/profile/data/profile_service.dart';
import 'package:movemind/features/profile/providers/profile_store.dart';

import 'test_helpers.dart';

Map<String, dynamic> profileHealthPayload() => {
  'id': 11,
  'pesoKg': 72.5,
  'alturaCm': 174,
  'objetivoPrincipal': 'Manter uma rotina equilibrada',
  'preferencias': 'Prefiro registrar ao fim do dia',
  'preferenciasUso': ['ritmo_livre'],
  'observacoes': 'Observação de teste preservada',
  'atualizadoEm': '2026-10-03T12:00:00Z',
};

Map<String, dynamic> profileHealthStatusPayload({
  bool exists = true,
  Map<String, dynamic>? profile,
}) => {
  'existe': exists,
  'perfilCompleto': exists,
  'perfil': exists ? profile ?? profileHealthPayload() : null,
};

Map<String, dynamic> profileGoalPayload({
  String habit = 'agua',
  int id = 21,
  num? target,
  String? unit,
  int periodicity = 1,
  String start = '2026-10-03',
  String? end,
  String? notes = 'Meta de teste',
}) => {
  'id': id,
  'tipoHabito': habit == 'agua' ? 1 : 2,
  'tipoHabitoNome': habit == 'agua' ? 'Agua' : 'Sono',
  'valorAlvo': target ?? (habit == 'agua' ? 2.3 : 8),
  'unidade': unit ?? (habit == 'agua' ? 'litros' : 'horas'),
  'periodicidade': periodicity,
  'periodicidadeNome': periodicity == 1 ? 'Diaria' : 'Semanal',
  'ativa': true,
  'dataInicioVigencia': '${start}T03:00:00Z',
  'dataFimVigencia': end == null ? null : '${end}T03:00:00Z',
  'inicio': start,
  'fim': end,
  'observacoes': notes,
};

Map<String, dynamic> profileGoalsPayload({
  bool waterExists = true,
  bool sleepExists = true,
  Map<String, dynamic>? water,
  Map<String, dynamic>? sleep,
  List<Map<String, dynamic>> scheduled = const [],
}) => {
  'existeAgua': waterExists,
  'existeSono': sleepExists,
  'agua': waterExists ? water ?? profileGoalPayload() : null,
  'sono': sleepExists
      ? sleep ?? profileGoalPayload(habit: 'sono', id: 22)
      : null,
  'agendadas': scheduled,
};

Object profilePayload(http.Request request, {int userId = 7}) =>
    switch (request.url.path) {
      '/api/v1/me' => {
        ...authPayload()['usuario'] as Map<String, dynamic>,
        'id': userId,
        'nomeSocial': 'Cris',
      },
      '/api/v1/me/perfil-saude' => profileHealthStatusPayload(),
      '/api/v1/me/prioridades' => {
        'tipos': ['agua', 'sono'],
      },
      '/api/v1/me/metas' => profileGoalsPayload(),
      _ => throw StateError(
        'Unexpected profile request: ${request.method} ${request.url.path}',
      ),
    };

Future<AuthStore> buildProfileAuth({MemorySessionStorage? storage}) async {
  storage ??= MemorySessionStorage();
  storage.value = StoredSession(
    token: 'first-token',
    expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
  );
  final auth = buildAuthStore(
    storage: storage,
    handler: (request) async => jsonResponse(
      envelope(
        request.url.path.endsWith('/login')
            ? {
                ...authPayload(),
                'token': 'second-token',
                'usuario': {
                  ...authPayload()['usuario'] as Map<String, dynamic>,
                  'id': 8,
                },
              }
            : sessionPayload(),
      ),
    ),
  );
  await auth.initialize();
  addTearDown(auth.dispose);
  return auth;
}

ProfileStore buildProfileStore(
  AuthStore authStore, {
  Future<http.Response> Function(http.Request request)? handler,
  Future<void> Function()? onSaved,
}) {
  var health = profileHealthPayload();
  var priorities = <String>['agua', 'sono'];
  var goals = profileGoalsPayload();
  final service = ProfileService(
    ApiClient(
      baseUrl: 'http://localhost:5013',
      timeout: const Duration(seconds: 2),
      tokenProvider: () => authStore.token,
      onUnauthorized: authStore.handleUnauthorized,
      httpClient: MockClient(
        handler ??
            (request) async {
              if (request.method == 'PUT') {
                final input = jsonDecode(request.body) as Map<String, dynamic>;
                final Object response;
                switch (request.url.path) {
                  case '/api/v1/me/perfil-saude':
                    health = {...health, ...input};
                    response = health;
                  case '/api/v1/me/prioridades':
                    priorities = (input['tipos'] as List).cast<String>();
                    response = {'tipos': priorities};
                  default:
                    final habit = request.url.path.split('/').last;
                    final goal = {
                      ...profileGoalPayload(habit: habit),
                      ...input,
                      'inicio': input['dataInicio'],
                      'fim': input['dataFim'],
                    };
                    goals = {...goals, habit: goal};
                    response = goal;
                }
                return jsonResponse(envelope(response));
              }
              return jsonResponse(
                envelope(switch (request.url.path) {
                  '/api/v1/me/perfil-saude' => profileHealthStatusPayload(
                    profile: health,
                  ),
                  '/api/v1/me/prioridades' => {'tipos': priorities},
                  '/api/v1/me/metas' => goals,
                  _ => profilePayload(
                    request,
                    userId: authStore.sessionInfo?.userId ?? 7,
                  ),
                }),
              );
            },
      ),
    ),
  );
  final store = ProfileStore(
    service: service,
    authStore: authStore,
    onSaved: onSaved,
  );
  addTearDown(store.dispose);
  return store;
}
