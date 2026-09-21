import '../../../core/errors/api_exception.dart';
import '../../../core/http/api_client.dart';
import '../models/auth_models.dart';

class AuthService {
  const AuthService(this._apiClient);
  final ApiClient _apiClient;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      '/api/v1/auth/login',
      body: LoginRequest(email: email, password: password).toJson(),
    );
    final payload = response.payload;
    if (payload is! Map<String, dynamic>) {
      throw const ApiException(
        type: ApiErrorType.invalidResponse,
        message: 'A API retornou uma sessao invalida.',
      );
    }
    return AuthSession.fromJson(payload);
  }

  Future<SessionInfo> validateSession() async {
    final response = await _apiClient.get('/api/v1/auth/session');
    final payload = response.payload;
    if (payload is! Map<String, dynamic>) {
      throw const ApiException(
        type: ApiErrorType.invalidResponse,
        message: 'A API retornou uma sessao invalida.',
      );
    }
    return SessionInfo.fromJson(payload);
  }
}
