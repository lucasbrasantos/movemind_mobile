import '../../../core/http/api_client.dart';
import '../../auth/models/user_model.dart';
import '../../sleep/data/sleep_service.dart';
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

  Future<HomeSleepSummary> sleep(DateTime date) =>
      SleepService(_client).summary(date, byWakeDate: true);

  Future<T> _get<T>(String path, T Function(Map<String, dynamic>) parse) async {
    final response = await _client.get(path);
    return response.decodeObject(parse);
  }
}
