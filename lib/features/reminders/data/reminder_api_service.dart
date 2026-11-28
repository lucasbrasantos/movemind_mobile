import '../../../core/http/api_client.dart';
import '../models/reminder.dart';

class ReminderApiService {
  const ReminderApiService(this._client);

  final ApiClient _client;
  static const _path = '/api/v1/me/lembretes';

  Future<ReminderAgenda> getAgenda() async =>
      (await _client.get(_path)).decodePayload(
        (value) => ReminderAgenda.fromJson(value as Map<String, dynamic>),
      );

  Future<void> save(ReminderDraft draft, {int? id}) async {
    if (id == null) {
      await _client.post(_path, body: draft.toJson());
    } else {
      await _client.put('$_path/$id', body: draft.toJson());
    }
  }

  Future<void> setActive(int id, bool active) async {
    await _client.put('$_path/$id/estado', body: {'ativo': active});
  }

  Future<void> setPaused(bool paused) async {
    await _client.put('$_path/pausa', body: {'pausados': paused});
  }

  Future<void> remove(int id) async {
    await _client.delete('$_path/$id');
  }
}
