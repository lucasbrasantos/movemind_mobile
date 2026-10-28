import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/config/app_config.dart';
import '../../../core/http/api_client.dart';
import '../../records/data/record_api.dart';
import '../../records/models/record_models.dart';
import '../models/nutrition_models.dart';

class MealService {
  MealService(this.client, {Duration? uploadTimeout})
    : uploadTimeout = uploadTimeout ?? AppConfig.mealUploadTimeout;
  final ApiClient client;
  final Duration uploadTimeout;
  static const path = '/api/v1/me/registros/refeicoes';

  Future<Json> _get(String url) async =>
      parseRecordResponse(await client.get(url), (j) => j);
  Future<T> _read<T>(String url, T Function(Json) parse) async =>
      (await client.get(url)).decodeObject(parse);
  Future<MealAnalysis> upload(String filePath, String requestId) async {
    final file = await http.MultipartFile.fromPath(
      'Imagem',
      filePath,
      filename: 'refeicao.jpg',
      contentType: MediaType('image', 'jpeg'),
    );
    return parseRecordResponse(
      await client.multipart(
        '$path/analises',
        fields: {'IdRequisicao': requestId},
        files: [file],
        timeout: uploadTimeout,
      ),
      MealAnalysis.new,
    );
  }

  Future<MealAnalysis> analysis(int id) async =>
      _read('$path/analises/$id', MealAnalysis.new);
  Future<MealAnalysis> analysisByRequest(String id) async =>
      _read('$path/analises/requisicoes/$id', MealAnalysis.new);
  Future<void> cancel(int id) async =>
      checkRecordDeletion(await client.delete('$path/analises/$id'));
  Future<MealAnalysis> reprocess(int id, String requestId) async =>
      parseRecordResponse(
        await client.post(
          '$path/analises/$id/reprocessar',
          body: {'idRequisicao': requestId},
        ),
        MealAnalysis.new,
      );
  Future<List<CatalogFood>> alternatives(int id, String itemId) async {
    final response = await client.get(
      '$path/analises/$id/alimentos/$itemId/alternativas',
    );
    return response.decodePayload((data) {
      // The persisted alternatives contract is an object, not another search.
      final values = data is List ? data : mealObject(data)['alternativas'];
      return mealObjects(values).map(CatalogFood.new).toList();
    });
  }

  Future<({List<CatalogFood> items, bool hasMore})> search(
    String text,
    int page,
  ) async {
    final query = Uri(
      queryParameters: {
        'busca': text,
        'pagina': '$page',
        'tamanhoPagina': '20',
        'ordenarPor': 'nome',
        'direcao': 'asc',
      },
    ).query;
    return _read(
      '/api/v1/alimentos?$query',
      (json) => (
        items: mealObjects(json['itens']).map(CatalogFood.new).toList(),
        hasMore: page < (json['totalPaginas'] as int),
      ),
    );
  }

  Future<CatalogFood> food(int id) async =>
      _read('/api/v1/alimentos/$id', CatalogFood.new);
  Future<MealNutrition> preview(Json payload, {int? id}) async =>
      parseRecordResponse(
        await client.post(
          id == null ? '$path/previa' : '$path/$id/previa',
          body: payload,
        ),
        MealNutrition.new,
      );
  Future<MealNutrition> save(Json payload, {int? id}) async =>
      parseRecordResponse(
        id == null
            ? await client.post(path, body: payload)
            : await client.put('$path/$id', body: payload),
        MealNutrition.new,
      );
  Future<MealNutrition> get(int id) async =>
      _read('$path/$id', MealNutrition.new);
  Future<MealNutrition> byRequest(String id) async =>
      _read('$path/requisicoes/$id', MealNutrition.new);
  Future<void> delete(int id) async =>
      checkRecordDeletion(await client.delete('$path/$id'));
  Future<RecordPage<MealNutrition>> list(
    RecordRange range, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final query = Uri(
      queryParameters: {
        ...range.query,
        'pagina': '$page',
        'tamanhoPagina': '$pageSize',
        'ordenarPor': 'dataHoraRegistro',
        'direcao': 'desc',
      },
    ).query;
    return _read(
      '$path?$query',
      (json) => RecordPage.fromJson(json, MealNutrition.new),
    );
  }

  /// Omitting the date asks the API for its own current civil day. Explicit
  /// dates keep the Home domains aligned without depending on the device zone.
  Future<Json> summary([DateTime? date]) => _get(
    '$path/resumo-diario${date == null ? '' : '?data=${recordDate(recordDay(date))}'}',
  );
  Future<Json> photo(int id, {bool analysis = false}) =>
      _get('$path/${analysis ? 'analises/' : ''}$id/foto');
}
