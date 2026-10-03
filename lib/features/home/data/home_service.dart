import '../../../core/errors/api_exception.dart';
import '../../../core/http/api_client.dart';
import '../../auth/models/user_model.dart';
import '../models/home_models.dart';

class HomeService {
  const HomeService(this._client);
  final ApiClient _client;

  Future<UserModel> user() => _get('/api/v1/me', UserModel.fromJson);

  Future<HomePriorities> priorities() =>
      _get('/api/v1/me/prioridades', HomePriorities.fromJson);

  // Sem data no primeiro pedido, a API escolhe o dia de negócio em Brasília.
  Future<HomeWaterSummary> water() => _get(
    '/api/v1/me/registros/agua/resumo-diario',
    HomeWaterSummary.fromJson,
  );

  Future<HomeSleepSummary> sleep(DateTime date) {
    final day = date.toIso8601String().substring(0, 10);
    final query = Uri(queryParameters: {'inicio': day, 'fim': day}).query;
    return _get(
      '/api/v1/me/registros/sono/resumo?$query',
      HomeSleepSummary.fromJson,
    );
  }

  Future<T> _get<T>(String path, T Function(Map<String, dynamic>) parse) async {
    final response = await _client.get(path);
    final payload = response.payload;
    if (!response.isRequestSuccessful || payload is! Map<String, dynamic>) {
      throw _invalidResponse();
    }
    try {
      return parse(payload);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw _invalidResponse();
    }
  }

  static ApiException _invalidResponse() => const ApiException(
    type: ApiErrorType.invalidResponse,
    message: 'Não foi possível carregar os resumos da Home.',
  );
}
