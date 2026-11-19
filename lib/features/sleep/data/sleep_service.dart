import '../../../core/http/api_client.dart';
import '../../home/models/home_models.dart';
import '../../records/data/record_api.dart';
import '../../records/models/record_models.dart';
import '../models/sleep_record.dart';

class SleepService {
  const SleepService(this._client);
  final ApiClient _client;
  Future<HomeSleepSummary> summary(DateTime date) async => parseRecordResponse(
    await _client.get(
      '$_path/resumo?inicio=${recordDate(date)}&fim=${recordDate(date)}',
    ),
    HomeSleepSummary.fromJson,
  );
  static const _path = '/api/v1/me/registros/sono';
  Future<RecordPage<SleepRecord>> list(
    RecordRange range, {
    int page = 1,
  }) async {
    final query = Uri(
      queryParameters: {
        ...range.query,
        'pagina': '$page',
        'tamanhoPagina': '20',
        'ordenarPor': 'inicioSono',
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
