import '../../../core/errors/api_exception.dart';
import '../../../core/http/api_client.dart';

class OnboardingService {
  const OnboardingService(this._client);
  final ApiClient _client;

  Future<Map<String, dynamic>> _get(String path) async {
    final value = (await _client.get(path)).payload;
    if (value is Map<String, dynamic>) return value;
    throw const ApiException(
      type: ApiErrorType.invalidResponse,
      message: 'A API retornou dados invalidos.',
    );
  }

  Future<Map<String, dynamic>> _put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final value = (await _client.put(path, body: body)).payload;
    if (value is Map<String, dynamic>) return value;
    throw const ApiException(
      type: ApiErrorType.invalidResponse,
      message: 'A API retornou dados invalidos.',
    );
  }

  Future<Map<String, dynamic>> priorities() => _get('/api/v1/me/prioridades');
  Future<Map<String, dynamic>> profile() => _get('/api/v1/me/perfil-saude');
  Future<Map<String, dynamic>> goals() => _get('/api/v1/me/metas');

  Future<Map<String, dynamic>> savePriorities(List<String> types) =>
      _put('/api/v1/me/prioridades', {'tipos': types});
  Future<Map<String, dynamic>> saveProfile(Map<String, dynamic> body) =>
      _put('/api/v1/me/perfil-saude', body);
  Future<Map<String, dynamic>> saveGoals(Map<String, dynamic> body) =>
      _put('/api/v1/me/metas', body);
}
