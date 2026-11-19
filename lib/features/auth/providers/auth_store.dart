import 'package:flutter/foundation.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/storage/session_storage.dart';
import '../data/auth_service.dart';
import '../data/auth_challenge_storage.dart';
import '../data/google_auth_service.dart';
import '../models/auth_challenge.dart';
import '../models/auth_models.dart';
import '../models/user_model.dart';

enum AuthStatus {
  initializing,
  initializationFailed,
  unauthenticated,
  authenticating,
  authenticated,
  sessionExpired,
}

enum AuthStep {
  login,
  register,
  confirmEmail,
  forgotPassword,
  resetPassword,
  googleLink,
  googleName,
}

class AuthStore extends ChangeNotifier {
  AuthStore({
    required AuthService authService,
    required SessionStorage sessionStorage,
    AuthChallengeStorage? challengeStorage,
    GoogleAuthService? googleService,
    DateTime Function()? clock,
  }) : _authService = authService,
       _sessionStorage = sessionStorage,
       _challengeStorage = challengeStorage,
       _googleService = googleService,
       _clock = clock ?? DateTime.now;
  final AuthService _authService;
  final SessionStorage _sessionStorage;
  final AuthChallengeStorage? _challengeStorage;
  final GoogleAuthService? _googleService;
  final DateTime Function() _clock;
  AuthStatus _status = AuthStatus.initializing;
  AuthStep _step = AuthStep.login;
  String? _token;
  DateTime? _expiresAt;
  UserModel? _user;
  SessionInfo? _sessionInfo;
  List<String> _userRoles = const [];
  String? _errorMessage;
  String? _notice;
  AuthChallenge? _challenge;
  String? _recoveryEmail;
  String? _pendingGoogleToken;
  String? _linkEmail;
  AccessMethods? _methods;
  bool _busy = false;
  bool _disposed = false;
  int _generation = 0;
  Future<void> _storageQueue = Future.value();
  Future<void>? _unauthorizedOperation;

  AuthStatus get status => _status;
  AuthStep get step => _step;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _busy || _status == AuthStatus.initializing;
  String? get token => _token;
  UserModel? get user => _user;
  SessionInfo? get sessionInfo => _sessionInfo;
  String? get userEmail => _sessionInfo?.email ?? _user?.email;
  List<String> get roles => _sessionInfo?.roles ?? _userRoles;
  String? get errorMessage => _errorMessage;
  String? get notice => _notice;
  bool consumeNotice(String expected) {
    if (_notice != expected) return false;
    _notice = null;
    return true;
  }

  AuthChallenge? get challenge => _challenge;
  String? get linkEmail => _linkEmail;
  AccessMethods? get methods => _methods;
  bool _current(int generation) => !_disposed && generation == _generation;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final next = _storageQueue.then((_) => action());
    _storageQueue = next.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return next;
  }

  Future<void> _clearPersistence() async {
    try {
      await _sessionStorage.clear();
    } finally {
      await _challengeStorage?.clear();
    }
  }

  Future<void> initialize() async {
    if ((_status != AuthStatus.initializing &&
            _status != AuthStatus.initializationFailed) ||
        _busy) {
      return;
    }
    final retry = _status == AuthStatus.initializationFailed;
    _status = AuthStatus.initializing;
    _errorMessage = null;
    _busy = true;
    if (retry) _notify();
    final generation = ++_generation;
    try {
      final stored = await _serialize(_sessionStorage.read);
      if (!_current(generation)) return;
      if (stored == null) {
        await _serialize(_sessionStorage.clear);
        final pending = await _challengeStorage?.read();
        if (!_current(generation)) return;
        _challenge = pending;
        _step = pending == null ? AuthStep.login : AuthStep.confirmEmail;
        _status = AuthStatus.unauthenticated;
        _notify();
        return;
      }
      if (!stored.expiresAt.isAfter(_clock().toUtc())) {
        await _clearSession(nextStatus: AuthStatus.sessionExpired);
        return;
      }
      _token = stored.token;
      _expiresAt = stored.expiresAt;
      final session = await _authService.validateSession();
      if (!_current(generation) || _status != AuthStatus.initializing) return;
      if (!session.authenticated ||
          !stored.expiresAt.isAfter(_clock().toUtc())) {
        await _clearSession(nextStatus: AuthStatus.sessionExpired);
        return;
      }
      _sessionInfo = session;
      _status = AuthStatus.authenticated;
      _errorMessage = null;
      _notify();
    } on ApiException catch (error) {
      if (_current(generation) && _status == AuthStatus.initializing) {
        if (_expiresAt?.isAfter(_clock().toUtc()) == false ||
            error.type == ApiErrorType.unauthorized ||
            error.origin == ApiErrorOrigin.api &&
                error.type == ApiErrorType.forbidden) {
          await _clearSession(nextStatus: AuthStatus.sessionExpired);
        } else {
          _status = AuthStatus.initializationFailed;
          _errorMessage = FailureMessages.message(
            error,
            operation: FailureOperation.restoreSession,
          );
        }
      }
    } catch (_) {
      if (_current(generation) && _status == AuthStatus.initializing) {
        _status = AuthStatus.initializationFailed;
        _errorMessage =
            'Não foi possível acessar sua sessão agora. Tente novamente.';
      }
    } finally {
      if (_current(generation)) {
        _busy = false;
        _notify();
      }
    }
  }

  void showStep(AuthStep step) {
    if (isLoading) return;
    if (step == AuthStep.confirmEmail && _challenge == null) {
      step = AuthStep.login;
    }
    if (step == AuthStep.resetPassword &&
        (_challenge == null || _recoveryEmail == null)) {
      step = AuthStep.forgotPassword;
    }
    _step = step;
    _errorMessage = null;
    _notice = null;
    _notify();
  }

  Future<void> cancelFlow() async {
    ++_generation;
    _busy = false;
    if (_status == AuthStatus.authenticating) {
      _status = AuthStatus.unauthenticated;
    }
    _step = AuthStep.login;
    _challenge = null;
    _pendingGoogleToken = null;
    _linkEmail = null;
    _recoveryEmail = null;
    _errorMessage = null;
    _notice = null;
    final existingToken = _token;
    final existingExpiry = _expiresAt;
    _notify();
    try {
      await _serialize(() async {
        // Uma gravação iniciada antes do cancelamento termina antes desta limpeza/restauração.
        try {
          if (existingToken == null || existingExpiry == null) {
            await _sessionStorage.clear();
          } else {
            await _sessionStorage.save(
              token: existingToken,
              expiresAt: existingExpiry,
            );
          }
        } finally {
          await _challengeStorage?.clear();
        }
      });
    } catch (_) {}
  }

  Future<bool> _run(
    Future<void> Function(int generation) action, {
    FailureOperation operation = FailureOperation.general,
  }) async {
    if (isLoading ||
        _status == AuthStatus.sessionExpired ||
        _status == AuthStatus.initializationFailed) {
      return false;
    }
    final generation = ++_generation;
    _busy = true;
    _errorMessage = null;
    _notice = null;
    if (!isAuthenticated) _status = AuthStatus.authenticating;
    _notify();
    try {
      await action(generation);
      return _current(generation);
    } on ApiException catch (error) {
      if (!_current(generation)) return false;
      final payload = error.payload;
      if (payload is Map<String, dynamic> &&
          payload['desafioId'] is String &&
          (error.code == 'email_confirmation_required' ||
              error.code == 'email_delivery_failed' ||
              error.code == 'resend_wait' ||
              error.code == 'email_send_limit')) {
        _challenge = AuthChallenge.fromJson(payload);
        if (_step != AuthStep.resetPassword) {
          _step = AuthStep.confirmEmail;
          await _persistChallenge(generation);
        }
      }
      if (!_current(generation)) return false;
      if (error.code == 'invalid_google_credential') {
        _pendingGoogleToken = null;
        _linkEmail = null;
        _step = AuthStep.login;
      }
      _errorMessage = FailureMessages.message(error, operation: operation);
      return false;
    } catch (_) {
      if (_current(generation)) {
        _errorMessage = FailureMessages.message(
          StateError('operation'),
          operation: operation,
        );
      }
      return false;
    } finally {
      if (_current(generation)) {
        _busy = false;
        if (_status == AuthStatus.authenticating) {
          _status = AuthStatus.unauthenticated;
        }
        _notify();
      }
    }
  }

  Future<void> _persistChallenge(int generation) async {
    final pending = _challenge;
    if (pending == null) return;
    try {
      await _serialize(() async {
        if (_current(generation)) await _challengeStorage?.save(pending);
      });
    } catch (_) {
      if (_current(generation)) {
        _notice =
            'A confirmação não pôde ser guardada neste aparelho. Se fechar o app, entre novamente para retomar.';
      }
    }
  }

  Future<bool> login({required String email, required String password}) => _run(
    (g) async {
      final result = await _authService.login(email: email, password: password);
      if (_current(g)) {
        await _complete(result, g, link: _pendingGoogleToken != null);
      }
    },
    operation: FailureOperation.signIn,
  );

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) => _run((g) async {
    final pending = await _authService.register(
      name: name,
      email: email,
      password: password,
    );
    if (!_current(g)) return;
    _challenge = pending;
    _step = AuthStep.confirmEmail;
    await _persistChallenge(g);
  }, operation: FailureOperation.register);

  Future<bool> confirmEmail(String code) => _run((g) async {
    if (_challenge == null) return;
    final result = await _authService.confirmEmail(_challenge!.id, code);
    if (_current(g)) {
      await _complete(result, g, link: _pendingGoogleToken != null);
    }
  });

  Future<bool> resend() => _run((g) async {
    if (_challenge == null) return;
    final recovery = _step == AuthStep.resetPassword;
    final pending = recovery
        ? await _authService.forgotPassword(_recoveryEmail ?? userEmail ?? '')
        : await _authService.resend(_challenge!.id);
    if (!_current(g)) return;
    _challenge = pending;
    if (!recovery) await _persistChallenge(g);
    _notice = 'Código solicitado. Confira também a pasta de spam.';
  }, operation: FailureOperation.requestCode);

  Future<bool> forgotPassword(String email) => _run((g) async {
    final pending = await _authService.forgotPassword(email);
    if (!_current(g)) return;
    _recoveryEmail = email.trim();
    _challenge = pending;
    _step = AuthStep.resetPassword;
    _pendingGoogleToken = null;
    _linkEmail = null;
    _notice =
        'Se houver uma conta disponível, enviaremos um código para este e-mail.';
  }, operation: FailureOperation.requestCode);

  Future<bool> resetPassword(String code, String password) => _run((g) async {
    if (_challenge == null) return;
    await _authService.resetPassword(_challenge!.id, code, password);
    if (!_current(g)) return;
    _resetMemory();
    _status = AuthStatus.unauthenticated;
    try {
      await _serialize(_clearPersistence);
    } catch (_) {
      // A senha já mudou no servidor e os JWTs antigos foram revogados.
      // Falha local posterior não deve sugerir repetir o código consumido.
    }
    if (_current(g)) _notice = 'Senha definida. Entre com sua nova senha.';
  });

  Future<bool> signInWithGoogle({bool connect = false}) async {
    var cancelled = false;
    final success = await _run((g) async {
      final service = _googleService;
      if (service == null) {
        throw const ApiException(
          type: ApiErrorType.connection,
          message: 'Google indisponível neste aparelho.',
        );
      }
      final credential = await service.authenticate();
      if (!_current(g)) return;
      if (credential == null) {
        cancelled = true;
        return;
      }
      try {
        final result = connect && _token != null
            ? await _authService.linkGoogle(credential, _token!)
            : await _authService.google(credential);
        if (_current(g)) await _complete(result, g);
      } on ApiException catch (e) {
        if (_current(g) &&
            (e.code == 'google_link_required' ||
                e.code == 'recent_auth_required' ||
                e.code == 'google_name_required')) {
          _pendingGoogleToken = credential;
          _linkEmail = e.payload is Map
              ? (e.payload as Map)['email'] as String?
              : userEmail;
          _step = e.code == 'google_name_required'
              ? AuthStep.googleName
              : AuthStep.googleLink;
        }
        rethrow;
      }
    }, operation: FailureOperation.google);
    return success && !cancelled;
  }

  Future<bool> completeGoogleName(String name) => _run((g) async {
    if (_pendingGoogleToken == null) return;
    final result = await _authService.google(_pendingGoogleToken!, name: name);
    if (_current(g)) await _complete(result, g);
  });

  Future<bool> loadAccessMethods() => _run((g) async {
    final result = await _authService.accessMethods();
    if (_current(g)) _methods = result;
  });

  Future<void> _complete(
    AuthSession session,
    int generation, {
    bool link = false,
  }) async {
    if (link && _pendingGoogleToken != null) {
      session = await _authService.linkGoogle(
        _pendingGoogleToken!,
        session.token,
      );
    }
    if (!_current(generation)) return;
    if (session.token.isEmpty || !session.expiresAt.isAfter(_clock().toUtc())) {
      throw const ApiException(
        type: ApiErrorType.invalidResponse,
        message: 'A API retornou uma sessão inválida.',
      );
    }
    try {
      await _serialize(() async {
        if (!_current(generation)) return;
        await _sessionStorage.save(
          token: session.token,
          expiresAt: session.expiresAt,
        );
        await _challengeStorage?.clear();
      });
    } catch (_) {
      try {
        await _serialize(() async {
          if (_current(generation)) await _sessionStorage.clear();
        });
      } catch (_) {}
      throw const ApiException(
        type: ApiErrorType.unknown,
        code: 'session_storage_failed',
        message:
            'Não foi possível salvar sua sessão com segurança. Tente entrar novamente.',
      );
    }
    if (!_current(generation)) return;
    _token = session.token;
    _methods = null;
    _expiresAt = session.expiresAt;
    _user = session.user;
    _userRoles = session.roles;
    _sessionInfo = SessionInfo(
      authenticated: true,
      aspNetUserId: session.user.aspNetUserId,
      userId: session.user.id,
      email: session.user.email,
      roles: session.roles,
    );
    _challenge = null;
    _pendingGoogleToken = null;
    _linkEmail = null;
    _recoveryEmail = null;
    _step = AuthStep.login;
    _status = AuthStatus.authenticated;
  }

  Future<void> logout() => _clearSession();
  void acknowledgeSessionExpiration() {
    if (_status != AuthStatus.sessionExpired) return;
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    _notify();
  }

  Future<void> handleUnauthorized() {
    final ongoing = _unauthorizedOperation;
    if (ongoing != null) return ongoing;
    if (_token == null) return Future.value();
    final operation = _clearSession(nextStatus: AuthStatus.sessionExpired);
    _unauthorizedOperation = operation;
    return operation.whenComplete(() {
      if (identical(_unauthorizedOperation, operation)) {
        _unauthorizedOperation = null;
      }
    });
  }

  void _resetMemory() {
    _token = null;
    _expiresAt = null;
    _user = null;
    _sessionInfo = null;
    _userRoles = const [];
    _methods = null;
    _challenge = null;
    _pendingGoogleToken = null;
    _linkEmail = null;
    _recoveryEmail = null;
    _step = AuthStep.login;
    _errorMessage = null;
    _notice = null;
  }

  Future<void> _clearSession({
    String? errorMessage,
    AuthStatus nextStatus = AuthStatus.unauthenticated,
  }) async {
    ++_generation;
    _resetMemory();
    _busy = false;
    _errorMessage = errorMessage;
    _status = nextStatus;
    _notify();
    try {
      await _serialize(_clearPersistence);
    } catch (_) {
      /* A memória permanece inválida mesmo se a limpeza falhar. */
    }
  }

  @override
  void dispose() {
    ++_generation;
    _disposed = true;
    super.dispose();
  }
}
