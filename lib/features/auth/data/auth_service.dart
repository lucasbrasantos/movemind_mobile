import '../../../core/errors/api_exception.dart';
import '../../../core/http/api_client.dart';
import '../../../core/http/api_response.dart';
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

  Map<String, dynamic> _payload(ApiResponse<dynamic> response) {
    if (!response.isRequestSuccessful) {
      throw ApiException(
        type: ApiErrorType.validation,
        message: response.errorMessage,
        code: response.code,
        payload: response.payload,
      );
    }
    if (response.payload is Map<String, dynamic>) {
      return response.payload as Map<String, dynamic>;
    }
    throw const ApiException(
      type: ApiErrorType.invalidResponse,
      message: 'A API retornou uma resposta inválida.',
    );
  }

  Future<AuthChallenge> register({
    required String name,
    required String email,
    required String password,
  }) async => AuthChallenge.fromJson(
    _payload(
      await _apiClient.post(
        '/api/v1/auth/register',
        authenticated: false,
        body: {
          'nomeCompleto': name.trim(),
          'email': email.trim(),
          'senha': password,
        },
      ),
    ),
  );

  Future<AuthSession> confirmEmail(String id, String code) async =>
      AuthSession.fromJson(
        _payload(
          await _apiClient.post(
            '/api/v1/auth/email/confirm',
            authenticated: false,
            body: {'desafioId': id, 'codigo': code},
          ),
        ),
      );

  Future<AuthChallenge> resend(String id) async => AuthChallenge.fromJson(
    _payload(
      await _apiClient.post(
        '/api/v1/auth/email/resend',
        authenticated: false,
        body: {'desafioId': id},
      ),
    ),
  );

  Future<AuthChallenge> forgotPassword(String email) async =>
      AuthChallenge.fromJson(
        _payload(
          await _apiClient.post(
            '/api/v1/auth/password/forgot',
            authenticated: false,
            body: {'email': email.trim()},
          ),
        ),
      );

  Future<void> resetPassword(String id, String code, String password) async {
    _payload(
      await _apiClient.post(
        '/api/v1/auth/password/reset',
        authenticated: false,
        body: {'desafioId': id, 'codigo': code, 'senha': password},
      ),
    );
  }

  Future<AuthSession> google(String credential, {String? name}) async =>
      AuthSession.fromJson(
        _payload(
          await _apiClient.post(
            '/api/v1/auth/google',
            authenticated: false,
            body: {
              'firebaseIdToken': credential,
              if (name != null) 'nomeCompleto': name.trim(),
            },
          ),
        ),
      );

  Future<AuthSession> linkGoogle(String credential, String proofToken) async =>
      AuthSession.fromJson(
        _payload(
          await _apiClient.post(
            '/api/v1/auth/google/link',
            bearer: proofToken,
            body: {'firebaseIdToken': credential},
          ),
        ),
      );

  Future<AccessMethods> accessMethods() async => AccessMethods.fromJson(
    _payload(await _apiClient.get('/api/v1/me/metodos-acesso')),
  );
}
