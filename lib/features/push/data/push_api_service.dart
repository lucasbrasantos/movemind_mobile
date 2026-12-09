import '../../../core/http/api_client.dart';
import '../models/push_inbox.dart';

class PushApiService {
  const PushApiService(this._client);

  final ApiClient _client;
  static const _path = '/api/v1/me/push';
  static const _inbox = '$_path/notificacoes';

  Future<PushInboxPage> inbox({int? before}) async {
    final path = before == null ? _inbox : '$_inbox?antesDe=$before';
    return (await _client.get(path)).decodePayload(PushInboxPage.fromJson);
  }

  Future<void> read(int id, String bearer) async {
    await _client.post('$_inbox/$id/lida', bearer: bearer);
  }

  Future<void> recordMealReady(
    int analysisId,
    String completedAtUtc,
    String bearer, {
    required bool read,
  }) async {
    final response = await _client.post(
      '$_inbox/analises/$analysisId',
      bearer: bearer,
      body: {'finalizadaEmUtc': completedAtUtc, 'lida': read},
    );
    response.decodePayload((_) {});
  }

  Future<void> updateInbox(
    int throughId,
    String bearer, {
    required bool archive,
  }) async {
    final action = archive ? 'limpar-lidas' : 'ler-todas';
    await _client.post(
      '$_inbox/$action',
      bearer: bearer,
      body: {'ateId': throughId},
    );
  }

  Future<void> register(
    String installationKey,
    String fid,
    String bearer,
  ) async {
    await _client.post(
      '$_path/registrar',
      bearer: bearer,
      body: {'instalacaoId': installationKey, 'fid': fid},
    );
  }

  Future<void> unregister(String installationKey, String bearer) async {
    await _client.post(
      '$_path/remover',
      bearer: bearer,
      body: {'instalacaoId': installationKey},
    );
  }
}
