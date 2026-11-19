import '../../../core/http/api_client.dart';
import '../models/auth_challenge.dart';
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
      authenticated: false,
    );
    return response.decodeObject(AuthSession.fromJson);
  }

  Future<SessionInfo> validateSession() async => (await _apiClient.get(
    '/api/v1/auth/session',
  )).decodeObject(SessionInfo.fromJson);

  Future<AuthChallenge> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      '/api/v1/auth/register',
      authenticated: false,
      body: {
        'nomeCompleto': name.trim(),
        'email': email.trim(),
        'senha': password,
      },
    );
    return response.decodeObject(AuthChallenge.fromJson);
  }

  Future<AuthSession> confirmEmail(String id, String code) async {
    final response = await _apiClient.post(
      '/api/v1/auth/email/confirm',
      authenticated: false,
      body: {'desafioId': id, 'codigo': code},
    );
    return response.decodeObject(AuthSession.fromJson);
  }

  Future<AuthChallenge> resend(String id) async {
    final response = await _apiClient.post(
      '/api/v1/auth/email/resend',
      authenticated: false,
      body: {'desafioId': id},
    );
    return response.decodeObject(AuthChallenge.fromJson);
  }

  Future<AuthChallenge> forgotPassword(String email) async {
    final response = await _apiClient.post(
      '/api/v1/auth/password/forgot',
      authenticated: false,
      body: {'email': email.trim()},
    );
    return response.decodeObject(AuthChallenge.fromJson);
  }

  Future<void> resetPassword(String id, String code, String password) async {
    final response = await _apiClient.post(
      '/api/v1/auth/password/reset',
      authenticated: false,
      body: {'desafioId': id, 'codigo': code, 'senha': password},
    );
    response.decodeObject((value) => value);
  }

  Future<AuthSession> google(String credential, {String? name}) async {
    final response = await _apiClient.post(
      '/api/v1/auth/google',
      authenticated: false,
      body: {
        'firebaseIdToken': credential,
        if (name != null) 'nomeCompleto': name.trim(),
      },
    );
    return response.decodeObject(AuthSession.fromJson);
  }

  Future<AuthSession> linkGoogle(String credential, String proofToken) async {
    final response = await _apiClient.post(
      '/api/v1/auth/google/link',
      bearer: proofToken,
      body: {'firebaseIdToken': credential},
    );
    return response.decodeObject(AuthSession.fromJson);
  }

  Future<AccessMethods> accessMethods() async => (await _apiClient.get(
    '/api/v1/me/metodos-acesso',
  )).decodeObject(AccessMethods.fromJson);
}
