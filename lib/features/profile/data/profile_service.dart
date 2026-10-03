import '../../../core/errors/api_exception.dart';
import '../../../core/http/api_client.dart';
import '../../auth/models/user_model.dart';
import '../models/profile_models.dart';

class ProfileService {
  const ProfileService(this._client);
  final ApiClient _client;

  Future<UserModel> user() => _get('/api/v1/me', UserModel.fromJson);
  Future<Set<String>> priorities() =>
      _get('/api/v1/me/prioridades', profilePriorities);
  Future<HealthProfile?> health() => _get('/api/v1/me/perfil-saude', (json) {
    // GET has a status wrapper; PUT returns the profile object directly.
    final exists = json['existe'];
    final profile = json['perfil'];
    if (exists is! bool || (exists != (profile != null))) {
      throw invalidProfileData();
    }
    if (!exists) return null;
    if (profile is! Map<String, dynamic>) throw invalidProfileData();
    return HealthProfile.fromJson(profile);
  });
  Future<ProfileGoals> goals() =>
      _get('/api/v1/me/metas', ProfileGoals.fromJson);

  Future<HealthProfile> saveHealth(HealthProfile profile) =>
      _put('/api/v1/me/perfil-saude', profile.toJson(), HealthProfile.fromJson);

  Future<Set<String>> savePriorities(Set<String> priorities) => _put(
    '/api/v1/me/prioridades',
    {'tipos': priorities.toList()..sort()},
    profilePriorities,
  );

  Future<ProfileGoal> saveGoal(String habit, GoalInput input) {
    if (!const ['agua', 'sono'].contains(habit)) {
      throw ArgumentError.value(habit, 'habit');
    }
    // The individual endpoint leaves the other habit untouched.
    return _put('/api/v1/me/metas/$habit', input.toJson(), (json) {
      final result = ProfileGoal.fromJson(json);
      if (result.habit != habit) throw invalidProfileData();
      return result;
    });
  }

  Future<T> _get<T>(String path, T Function(Map<String, dynamic>) parse) async {
    final response = await _client.get(path);
    return _parse(
      response.isRequestSuccessful,
      response.payload,
      response.errorMessage,
      parse,
    );
  }

  Future<T> _put<T>(
    String path,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final response = await _client.put(path, body: body);
    return _parse(
      response.isRequestSuccessful,
      response.payload,
      response.errorMessage,
      parse,
    );
  }

  T _parse<T>(
    bool success,
    Object? payload,
    String message,
    T Function(Map<String, dynamic>) parse,
  ) {
    if (!success) {
      throw ApiException(
        type: ApiErrorType.validation,
        message: message.isEmpty
            ? 'Não foi possível concluir a operação.'
            : message,
      );
    }
    if (payload is! Map<String, dynamic>) throw invalidProfileData();
    try {
      return parse(payload);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw invalidProfileData();
    }
  }
}
