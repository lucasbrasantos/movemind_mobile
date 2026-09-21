import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/storage/session_storage.dart';
import '../data/auth_service.dart';
import '../models/auth_models.dart';
import '../models/user_model.dart';

enum AuthStatus { initializing, unauthenticated, authenticating, authenticated }

class AuthStore extends ChangeNotifier {
  AuthStore({
    required AuthService authService,
    required SessionStorage sessionStorage,
  }) : _authService = authService,
       _sessionStorage = sessionStorage;

  final AuthService _authService;
  final SessionStorage _sessionStorage;
  AuthStatus _status = AuthStatus.initializing;
  String? _token;
  UserModel? _user;
  SessionInfo? _sessionInfo;
  List<String> _userRoles = const [];
  String? _errorMessage;
  Future<void>? _unauthorizedOperation;

  AuthStatus get status => _status;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading =>
      _status == AuthStatus.initializing ||
      _status == AuthStatus.authenticating;
  String? get token => _token;
  UserModel? get user => _user;
  SessionInfo? get sessionInfo => _sessionInfo;
  String? get userEmail => _sessionInfo?.email ?? _user?.email;
  List<String> get roles => _sessionInfo?.roles ?? _userRoles;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    if (_status != AuthStatus.initializing) return;
    try {
      final stored = await _sessionStorage.read();
      if (stored == null || !stored.expiresAt.isAfter(DateTime.now().toUtc())) {
        await _clearSession(errorMessage: null);
        return;
      }
      _token = stored.token;
      final session = await _authService.validateSession();
      if (!session.authenticated) {
        await _clearSession(
          errorMessage: 'Sua sessao expirou. Entre novamente.',
        );
        return;
      }
      _sessionInfo = session;
      _status = AuthStatus.authenticated;
      _errorMessage = null;
      notifyListeners();
    } on ApiException catch (error) {
      // O ApiClient ja invalidou a sessao quando recebeu 401 com Bearer.
      // Evita uma segunda limpeza e uma segunda notificacao no bootstrap.
      if (error.type == ApiErrorType.unauthorized &&
          _status == AuthStatus.unauthenticated) {
        return;
      }
      await _clearSession(errorMessage: error.message);
    } catch (_) {
      await _clearSession(
        errorMessage: 'Nao foi possivel validar sua sessao. Entre novamente.',
      );
    }
  }

  Future<bool> login({required String email, required String password}) async {
    if (_status == AuthStatus.authenticating) return false;
    _status = AuthStatus.authenticating;
    _errorMessage = null;
    notifyListeners();
    try {
      final auth = await _authService.login(email: email, password: password);
      await _sessionStorage.save(token: auth.token, expiresAt: auth.expiresAt);
      _token = auth.token;
      _user = auth.user;
      _userRoles = auth.roles;
      _sessionInfo = SessionInfo(
        authenticated: true,
        aspNetUserId: auth.user.aspNetUserId,
        userId: auth.user.id,
        email: auth.user.email,
        roles: auth.roles,
      );
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = error.type == ApiErrorType.unauthorized
          ? 'Credenciais invalidas.'
          : error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Nao foi possivel entrar. Tente novamente.';
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() => _clearSession(errorMessage: null);

  Future<void> handleUnauthorized() {
    final ongoing = _unauthorizedOperation;
    if (ongoing != null) return ongoing;
    final operation = _clearSession(
      errorMessage: 'Sua sessao expirou. Entre novamente.',
    );
    _unauthorizedOperation = operation;
    return operation.whenComplete(() {
      if (identical(_unauthorizedOperation, operation)) {
        _unauthorizedOperation = null;
      }
    });
  }

  Future<void> _clearSession({required String? errorMessage}) async {
    _token = null;
    _user = null;
    _sessionInfo = null;
    _userRoles = const [];
    _errorMessage = errorMessage;
    _status = AuthStatus.unauthenticated;
    await _sessionStorage.clear();
    notifyListeners();
  }
}
