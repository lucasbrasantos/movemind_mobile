import '../../../core/http/api_client.dart';
import '../../home/models/home_models.dart';
import '../../records/data/record_api.dart';
import '../../records/models/record_models.dart';
import '../models/water_record.dart';

class WaterService {
  const WaterService(this._client);
  final ApiClient _client;
  static const _path = '/api/v1/me/registros/agua';
  Future<RecordPage<WaterRecord>> list(
    RecordRange range, {
    int page = 1,
  }) async {
    final query = Uri(
      queryParameters: {
        ...range.query,
        'pagina': '$page',
        'tamanhoPagina': '20',
        'ordenarPor': 'dataHoraRegistro',
        'direcao': 'desc',
      },
    ).query;
    return parseRecordResponse(
      await _client.get('$_path?$query'),
      (json) => RecordPage.fromJson(json, WaterRecord.fromJson),
    );
  }

  Future<WaterRecord> save(WaterDraft draft, {int? id}) async =>
      parseRecordResponse(
        id == null
            ? await _client.post(_path, body: draft.toJson())
            : await _client.put('$_path/$id', body: draft.toJson()),
        WaterRecord.fromJson,
      );
  Future<void> delete(int id) async =>
      checkRecordDeletion(await _client.delete('$_path/$id'));
  Future<HomeWaterSummary> summary({
    DateTime? date,
  }) async => parseRecordResponse(
    await _client.get(
      '$_path/resumo-diario${date == null ? '' : '?data=${recordDate(date)}'}',
    ),
    HomeWaterSummary.fromJson,
  );
}
