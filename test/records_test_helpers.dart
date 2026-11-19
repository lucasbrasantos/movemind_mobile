import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/data/meal_service.dart';
import 'package:movemind/features/records/providers/records_store.dart';
import 'package:movemind/features/sleep/data/sleep_service.dart';
import 'package:movemind/features/water/data/water_service.dart';

Map<String, dynamic> waterRecordPayload({
  int id = 1,
  int volume = 350,
  String date = '2026-10-02T10:30:00',
  int origin = 1,
  String? notes,
}) => {
  'id': id,
  'dataHoraRegistro': date,
  'volumeMl': volume,
  'origemRegistro': origin,
  'origemRegistroNome': 'Manual',
  'observacoes': notes,
};
Map<String, dynamic> sleepRecordPayload({int id = 2, int? quality}) => {
  'id': id,
  'inicioSono': '2026-10-01T23:00:00',
  'fimSono': '2026-10-02T06:00:00',
  'duracaoMinutos': 420,
  'duracaoHoras': 7,
  'origemRegistro': 1,
  'origemRegistroNome': 'Manual',
  'qualidadeSono': quality,
  'observacoes': null,
};
Map<String, dynamic> recordPagePayload(
  List<Map<String, dynamic>> items, {
  int page = 1,
  int? total,
  int size = 20,
}) => {
  'itens': items,
  'pagina': page,
  'tamanhoPagina': size,
  'totalItens': total ?? items.length,
  'totalPaginas': ((total ?? items.length) / size).ceil(),
};

RecordsStore buildRecordsStore(
  AuthStore auth, {
  required Future<http.Response> Function(http.Request) handler,
  Future<bool> Function()? refreshHome,
  Duration timeout = const Duration(seconds: 1),
  MealService? meals,
  DateTime Function()? clock,
}) {
  final client = ApiClient(
    baseUrl: 'http://localhost:5013',
    timeout: timeout,
    tokenProvider: () => auth.token,
    onUnauthorized: auth.handleUnauthorized,
    httpClient: MockClient(handler),
  );
  final store = RecordsStore(
    water: WaterService(client),
    sleep: SleepService(client),
    meals: meals,
    authStore: auth,
    refreshHome: refreshHome ?? () async => true,
    clock: clock ?? () => DateTime(2026, 10, 2, 12),
  );
  addTearDown(store.dispose);
  return store;
}
