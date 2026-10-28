import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/data/meal_draft_storage.dart';
import 'package:movemind/features/meals/data/meal_photo_normalizer.dart';
import 'package:movemind/features/meals/data/meal_service.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/providers/meal_store.dart';
import 'package:movemind/features/records/models/record_models.dart';
import 'meals_test_helpers.dart';
import 'profile_test_helpers.dart';
import 'test_helpers.dart';

Json cloneMeal(Json j) => mealObject(jsonDecode(jsonEncode(j)));
const mealMissing = ApiException(
  type: ApiErrorType.notFound,
  origin: ApiErrorOrigin.api,
  code: 'meal_not_found',
  statusCode: 404,
  message: 'Não encontrado',
);
const mealRequestMissing = ApiException(
  type: ApiErrorType.notFound,
  origin: ApiErrorOrigin.api,
  code: 'meal_request_not_found',
  statusCode: 404,
  message: 'Confirmação não encontrada.',
);
const mealTimeout = ApiException(
  type: ApiErrorType.timeout,
  message: 'Timeout',
);

Json mealTestPayload({
  int id = 77,
  String version = 'version1',
  List<Json>? items,
  String? requestId,
}) => {
  'id': id,
  'idRequisicao': requestId,
  'versao': version,
  'descricao': 'Almoço',
  'dataHoraRegistro': '2026-10-21T12:15:00',
  'categoria': null,
  'observacoes': null,
  'origemRegistro': 1,
  'possuiFoto': false,
  'totaisCompletos': false,
  'possuiEstimativas': false,
  'itens':
      items ??
      [
        {
          'id': 201,
          'alimentoId': 5,
          'descricao': 'Arroz cozido',
          'gramas': 150,
          'fonteDados': 'TBCA',
          'nutrientes': [
            {
              'codigo': 'TBCA_ENERGIA_KCAL',
              'nome': 'Energia',
              'unidade': 'kcal',
              'quantidade': 195,
              'quantidadePor100g': 130,
              'possuiTrace': false,
            },
          ],
        },
      ],
  'totais': [
    for (final entry in mealNutrients.entries)
      {
        'codigo': entry.key,
        'nome': entry.value.$1,
        'unidade': entry.value.$2,
        'quantidade': switch (entry.key) {
          'ENERGIA_KCAL' => 380,
          'CARBOIDRATO_DISPONIVEL_G' => 42,
          'PROTEINAS_G' => 24,
          'GORDURAS_G' => 9,
          _ => null,
        },
        'completo': entry.key != 'SODIO_MG',
        'possuiTrace': entry.key == 'SODIO_MG',
      },
  ],
};
Json analysisTestPayload({
  int state = 4,
  List<Json>? foods,
  String stamp = '2026-10-21T15:00:00Z',
}) => {
  'id': 44,
  'estado': state,
  'finalizadaEmUtc': stamp,
  'podeReprocessar': state == 6,
  'etapaProcessamento': 'Correlacao',
  'alimentos':
      foods ??
      [
        {
          'itemId': 'uuid-rice',
          'nome': 'Arroz',
          'gramasEstimados': 150,
          'fonteDados': 'TBCA',
          'alimentoPrincipal': {
            'id': 5,
            'nome': 'Arroz cozido',
            'descricao': 'Integral, sem óleo',
          },
          'requerRevisao': false,
        },
        {
          'itemId': 'uuid-toast',
          'nome': 'Torrada',
          'gramasEstimados': 40,
          'fonteDados': 'IAEstimada',
          'estimativaConcluida': true,
          'requerRevisao': false,
        },
        {
          'itemId': 'uuid-other',
          'nome': 'Molho',
          'gramasEstimados': null,
          'requerRevisao': true,
          'motivo': 'Composição não identificada',
        },
      ],
};

class MemoryMealStorage implements MealDraftStorage {
  final drafts = <int, Json>{}, receipts = <int, Json>{};
  bool fail = false;
  @override
  Future<Json?> read(int owner) async =>
      drafts[owner] == null ? null : cloneMeal(drafts[owner]!);
  @override
  Future<void> write(int owner, Json value) async {
    if (fail) throw StateError('storage');
    drafts[owner] = cloneMeal(value);
  }

  @override
  Future<void> clear(int owner) async {
    if (fail) throw StateError('storage');
    drafts.remove(owner);
  }

  @override
  Future<void> receipt(int owner, int mealId, String? requestId) async {
    if (fail) throw StateError('storage');
    receipts[owner] = {'mealId': mealId, 'requestId': requestId};
  }

  @override
  Future<Json?> lastReceipt(int owner) async => receipts[owner];
}

class TestMealNormalizer implements MealPhotoNormalizer {
  Object? error;
  @override
  Future<MealPhoto> normalize(MealPhoto photo) async {
    if (error != null) throw error!;
    return photo;
  }

  @override
  Future<void> release(MealPhoto photo) async {}
}

class FakeNutritionService extends MealService {
  FakeNutritionService()
    : super(
        ApiClient(
          baseUrl: 'https://test.local',
          timeout: const Duration(seconds: 1),
          tokenProvider: () => 'test',
          onUnauthorized: () async {},
          httpClient: MockClient((_) async => jsonResponse(envelope({}))),
        ),
        uploadTimeout: const Duration(seconds: 90),
      );
  int uploads = 0,
      reads = 0,
      saves = 0,
      retries = 0,
      deletes = 0,
      previewReads = 0,
      summaries = 0;
  Json analysisValue = analysisTestPayload();
  MealNutrition? saved;
  Json? lastPayload;
  int? previewId;
  Object? uploadError, saveError, getError, lookupError, retryError;
  bool failAfterSave = false;
  Completer<MealAnalysis>? pendingRead;
  Completer<MealNutrition>? pendingPreview, pendingSave;
  @override
  Future<MealAnalysis> upload(String filePath, String requestId) async {
    uploads++;
    if (uploadError != null) throw uploadError!;
    return MealAnalysis(analysisValue);
  }

  @override
  Future<MealAnalysis> analysis(int id) async {
    reads++;
    if (getError != null) throw getError!;
    return pendingRead == null
        ? MealAnalysis(cloneMeal(analysisValue))
        : pendingRead!.future;
  }

  @override
  Future<MealAnalysis> analysisByRequest(String id) async {
    if (lookupError != null) throw lookupError!;
    return MealAnalysis(cloneMeal(analysisValue));
  }

  @override
  Future<void> cancel(int id) async {
    analysisValue = analysisTestPayload(state: 7);
  }

  @override
  Future<MealAnalysis> reprocess(int id, String requestId) async {
    retries++;
    if (retryError != null) throw retryError!;
    analysisValue = analysisTestPayload(state: 2, stamp: 'new-result');
    return MealAnalysis(analysisValue);
  }

  @override
  Future<MealNutrition> save(Json payload, {int? id}) async {
    saves++;
    lastPayload = cloneMeal(payload);
    if (saveError != null && !failAfterSave) throw saveError!;
    if (pendingSave != null) return pendingSave!.future;
    saved = MealNutrition({
      ...mealTestPayload(requestId: payload['idRequisicao'] as String?),
      ...payload,
      'id': id ?? 77,
      'versao': 'version2',
      'possuiEstimativas': mealObjects(
        payload['itens'],
      ).any((i) => i['analiseItemId'] != null),
      'itens': [
        for (final (index, item) in mealObjects(payload['itens']).indexed)
          {
            ...item,
            'id': item['id'] ?? index + 201,
            'fonteDados': item['alimentoId'] != null
                ? 'TBCA'
                : item['analiseItemId'] != null
                ? 'IAEstimada'
                : 'Manual',
            'nutrientes': [],
          },
      ],
    });
    if (failAfterSave) throw saveError ?? mealTimeout;
    return saved!;
  }

  @override
  Future<MealNutrition> byRequest(String id) async {
    if (lookupError != null) throw lookupError!;
    if (saved == null) throw mealRequestMissing;
    return saved!;
  }

  @override
  Future<MealNutrition> get(int id) async {
    if (getError != null) throw getError!;
    return saved ?? MealNutrition(mealTestPayload(id: id));
  }

  @override
  Future<void> delete(int id) async {
    deletes++;
    getError = mealMissing;
  }

  @override
  Future<MealNutrition> preview(Json payload, {int? id}) async {
    previewReads++;
    lastPayload = cloneMeal(payload);
    previewId = id;
    return pendingPreview == null
        ? MealNutrition(mealTestPayload())
        : pendingPreview!.future;
  }

  int historyReads = 0;
  Object? historyError;
  Completer<RecordPage<MealNutrition>>? historyGate;
  RecordRange? lastRange;
  int? lastPageSize;
  @override
  Future<RecordPage<MealNutrition>> list(
    RecordRange range, {
    int page = 1,
    int pageSize = 20,
  }) async {
    historyReads++;
    lastRange = range;
    lastPageSize = pageSize;
    if (historyError != null) throw historyError!;
    if (historyGate != null) return historyGate!.future;
    final items =
        saved != null &&
            !saved!.dateTime.isBefore(range.start) &&
            saved!.dateTime.isBefore(range.end.add(const Duration(days: 1)))
        ? [saved!]
        : <MealNutrition>[];
    return RecordPage(
      items: items.take(pageSize).toList(),
      page: page,
      pageSize: pageSize,
      totalItems: items.length,
      totalPages: items.isEmpty ? 0 : 1,
    );
  }

  @override
  Future<Json> summary([DateTime? date]) async {
    summaries++;
    return {
      'data': recordDate(date ?? brasiliaNow()),
      'quantidadeRegistros': saved == null ? 0 : 1,
      'totais': mealTestPayload()['totais'],
      'totaisCompletos': false,
      'possuiEstimativas': false,
    };
  }

  @override
  Future<({List<CatalogFood> items, bool hasMore})> search(
    String text,
    int page,
  ) async => (
    items: [
      CatalogFood({
        'id': 5,
        'nome': 'Arroz cozido',
        'descricao': 'Integral, sem óleo',
        'codigoTBCA': 'BRC001',
      }),
    ],
    hasMore: false,
  );
  @override
  Future<CatalogFood> food(int id) async => CatalogFood({
    'id': id,
    'nome': 'Arroz cozido',
    'descricao': 'Integral, sem óleo',
    'nutrientes': [],
  });
  @override
  Future<List<CatalogFood>> alternatives(int id, String itemId) async => [
    await food(5),
  ];
  int photos = 0;
  @override
  Future<Json> photo(int id, {bool analysis = false}) async {
    photos++;
    throw mealMissing;
  }
}

class RealMealRig {
  RealMealRig(this.auth, {MemoryMealStorage? storage})
    : storage = storage ?? MemoryMealStorage() {
    store = MealStore(
      service: service,
      auth: auth,
      storage: this.storage,
      picker: picker,
      normalizer: normalizer,
      onMutation: () async {
        mutations++;
      },
    );
  }
  final AuthStore auth;
  final MemoryMealStorage storage;
  final service = FakeNutritionService();
  final picker = TestMealPicker();
  final normalizer = TestMealNormalizer();
  late final MealStore store;
  int mutations = 0;
  static Future<RealMealRig> create({
    AuthStore? auth,
    MemoryMealStorage? storage,
  }) async {
    final rig = RealMealRig(auth ?? await buildProfileAuth(), storage: storage);
    addTearDown(rig.store.dispose);
    return rig;
  }

  Future<void> manual() async {
    await store.restore();
    await store.beginManual();
    store.putItem(
      store.manualItem()
        ..name = 'Preparação caseira'
        ..grams = '150',
    );
  }

  Future<void> photo() async {
    await store.restore();
    await store.selectPhoto(MealPhotoSource.gallery);
    await store.startAnalysis();
  }
}

MealStore buildRealMealStore(AuthStore auth) {
  final rig = RealMealRig(auth);
  addTearDown(rig.store.dispose);
  return rig.store;
}
