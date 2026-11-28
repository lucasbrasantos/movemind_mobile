import '../../../core/http/api_client.dart';
import '../../home/models/home_models.dart';
import '../../records/data/record_api.dart';
import '../../records/models/record_models.dart';
import '../models/sleep_record.dart';

class SleepService {
  const SleepService(this._client);
  final ApiClient _client;
  static const _path = '/api/v1/me/registros/sono';

  Future<HomeSleepSummary> summary(
    DateTime date, {
    bool byWakeDate = false,
  }) async {
    final day = recordDate(date);
    final query = Uri(
      queryParameters: {
        'inicio': day,
        'fim': day,
        if (byWakeDate) 'porFimSono': 'true',
      },
    ).query;
    final response = await _client.get('$_path/resumo?$query');
    return response.decodeObject(HomeSleepSummary.fromJson);
  }

  Future<RecordPage<SleepRecord>> list(
    RecordRange range, {
    int page = 1,
    bool byWakeDate = false,
  }) async {
    final query = Uri(
      queryParameters: {
        ...range.query,
        'pagina': '$page',
        'tamanhoPagina': '20',
        if (byWakeDate) 'porFimSono': 'true',
        'ordenarPor': byWakeDate ? 'fimSono' : 'inicioSono',
        'direcao': 'desc',
      },
    ).query;
    return parseRecordResponse(
      await _client.get('$_path?$query'),
      (json) => RecordPage.fromJson(json, SleepRecord.fromJson),
    );
  }

  Future<SleepRecord> save(SleepDraft draft, {int? id}) async =>
      parseRecordResponse(
        id == null
            ? await _client.post(_path, body: draft.toJson())
            : await _client.put('$_path/$id', body: draft.toJson()),
        SleepRecord.fromJson,
      );
  Future<void> delete(int id) async =>
      checkRecordDeletion(await _client.delete('$_path/$id'));
}
