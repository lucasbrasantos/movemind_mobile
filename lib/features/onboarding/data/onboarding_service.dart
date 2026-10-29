import '../../../core/http/api_client.dart';
import '../../profile/models/nutrition_suggestion.dart';
import '../../profile/models/nutrition_goal_models.dart';
import '../../profile/models/profile_models.dart' show invalidProfileData;

class OnboardingService {
  const OnboardingService(this._client);
  final ApiClient _client;

  Future<Map<String, dynamic>> _get(String path) async {
    return (await _client.get(path)).decodeObject((value) => value);
  }

  Future<Map<String, dynamic>> _put(
    String path,
    Map<String, dynamic> body,
  ) async {
    return (await _client.put(path, body: body)).decodeObject((value) => value);
  }

  Future<Map<String, dynamic>> priorities() => _get('/api/v1/me/prioridades');
  Future<Map<String, dynamic>> profile() => _get('/api/v1/me/perfil-saude');
  Future<Map<String, dynamic>> goals() async {
    return (await _client.get('/api/v1/me/metas')).decodeObject((value) {
      final food = value['alimentacao'];
      if (food != null) {
        if (food is! Map<String, dynamic>) {
          throw invalidProfileData();
        }
        NutritionGoals.fromJson(food);
      }
      return value;
    });
  }

  Future<Map<String, dynamic>> savePriorities(List<String> types) =>
      _put('/api/v1/me/prioridades', {'tipos': types});
  Future<Map<String, dynamic>> saveProfile(Map<String, dynamic> body) =>
      _put('/api/v1/me/perfil-saude', body);
  Future<Map<String, dynamic>> saveGoals(Map<String, dynamic> body) =>
      _put('/api/v1/me/metas', body);

  Future<Map<String, dynamic>> saveFoodGoals(Map<String, dynamic> body) async {
    return (await _client.put(
      '/api/v1/me/metas/alimentacao',
      body: body,
    )).decodeObject((value) {
      NutritionGoals.fromJson(value);
      return value;
    });
  }

  Future<NutritionSuggestion> suggest(NutritionSuggestionInput input) async =>
      (await _client.post(
        '/api/v1/me/metas/alimentacao/sugestao',
        body: input.toJson(),
      )).decodeObject(NutritionSuggestion.fromJson);
}
