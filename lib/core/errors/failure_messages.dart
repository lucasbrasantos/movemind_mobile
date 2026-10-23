import 'api_exception.dart';

enum FailureOperation {
  general,
  signIn,
  restoreSession,
  register,
  google,
  load,
  save,
  remove,
  requestCode,
}

abstract final class FailureMessages {
  static String message(
    Object error, {
    FailureOperation operation = FailureOperation.general,
    String? subject,
    DateTime? now,
  }) {
    if (error is! ApiException) return _fallback(operation, subject);
    if (error.origin == ApiErrorOrigin.local &&
        error.code == 'session_storage_failed') {
      return 'Não foi possível salvar sua sessão com segurança. Tente entrar novamente.';
    }
    if (error.origin == ApiErrorOrigin.api) {
      final known = switch (error.code) {
        'email_delivery_failed' =>
          'Não foi possível confirmar o envio. Aguarde e solicite outro código.',
        'google_unavailable' =>
          'Google indisponível. Tente novamente ou entre com sua senha.',
        'invalid_google_credential' =>
          'Não foi possível validar sua conta Google. Tente entrar novamente.',
        _ => null,
      };
      if (known != null) return known;
    }
    if (error.type == ApiErrorType.rateLimited) {
      final retry = error.retryAt(now);
      final seconds = retry == null
          ? null
          : (retry.difference((now ?? DateTime.now()).toUtc()).inMilliseconds /
                    1000)
                .ceil();
      if (seconds != null && seconds > 0) {
        final wait = seconds <= 60
            ? '$seconds segundos'
            : '${(seconds / 60).ceil()} minutos';
        return 'Muitas solicitações. Aguarde $wait antes de tentar novamente.';
      }
      return 'Muitas solicitações. Aguarde antes de tentar novamente.';
    }
    if (operation == FailureOperation.google &&
        error.origin == ApiErrorOrigin.local) {
      return 'Google indisponível. Tente novamente ou entre com sua senha.';
    }
    if (error.type == ApiErrorType.connection) {
      return 'Não conseguimos conectar ao MoveMind. Confira sua conexão e tente novamente.';
    }
    if (error.type == ApiErrorType.timeout) {
      return 'O MoveMind demorou para responder. Tente novamente em instantes.';
    }
    if (error.origin == ApiErrorOrigin.unexpectedResponse ||
        error.code == 'endpoint_not_found' ||
        (error.statusCode == 404 &&
            (operation == FailureOperation.signIn ||
                operation == FailureOperation.google))) {
      return operation == FailureOperation.signIn ||
              operation == FailureOperation.google
          ? 'O serviço de acesso está indisponível no momento. Tente novamente em instantes.'
          : _fallback(operation, subject);
    }
    if (error.type == ApiErrorType.unauthorized) {
      return operation == FailureOperation.signIn
          ? (_businessMessage(error) ?? 'E-mail ou senha incorretos.')
          : 'Sua sessão expirou. Entre novamente.';
    }
    // Only a recognized business envelope may supply user-facing copy.
    final business = _businessMessage(error);
    if (business != null) return business;
    if (error.type == ApiErrorType.forbidden) {
      return 'Esta ação não está permitida para sua conta.';
    }
    if (error.type == ApiErrorType.conflict) {
      return 'As informações mudaram. Atualize os dados antes de continuar.';
    }
    if (error.type == ApiErrorType.validation &&
        error.origin == ApiErrorOrigin.local) {
      return error.message;
    }
    return _fallback(operation, subject);
  }

  static String? _businessMessage(ApiException error) {
    const knownCodes = {
      'validation_failed',
      'forbidden',
      'conflict',
      'operation_failed',
      'resource_not_found',
      'meal_not_found',
      'meal_request_not_found',
      'meal_analysis_not_found',
      'meal_analysis_request_not_found',
      'invalid_registration',
      'email_exists',
      'registration_conflict',
      'invalid_credentials',
      'account_inactive',
      'email_confirmation_required',
      'email_already_confirmed',
      'invalid_code',
      'invalid_password',
      'authentication_conflict',
      'google_link_required',
      'google_name_required',
      'google_registration_failed',
      'google_identity_conflict',
      'recent_auth_required',
      'google_email_mismatch',
    };
    final value = error.message.trim();
    if (error.origin != ApiErrorOrigin.api ||
        error.type == ApiErrorType.server ||
        error.type == ApiErrorType.invalidResponse ||
        (error.code != null && !knownCodes.contains(error.code)) ||
        value.isEmpty ||
        value.length > 1000 ||
        RegExp(
          r'<[^>]+>|https?://|Exception|StackTrace|\bat [\w.]+\(',
          caseSensitive: false,
        ).hasMatch(value)) {
      return null;
    }
    // Older servers have no code. Their recognized 4xx business envelope stays
    // readable, but never proves absence for recovering an uncertain write.
    return value;
  }

  static String _fallback(
    FailureOperation operation,
    String? subject,
  ) => switch (operation) {
    FailureOperation.signIn || FailureOperation.google =>
      'Não foi possível acessar sua conta agora. Tente novamente em instantes.',
    FailureOperation.restoreSession =>
      'Não foi possível validar sua sessão agora. Tente novamente em instantes.',
    FailureOperation.register =>
      'Não foi possível confirmar seu cadastro. Tente entrar com seu e-mail e senha para continuar.',
    FailureOperation.load =>
      'Não foi possível carregar ${subject ?? "estas informações"} agora. Tente novamente.',
    FailureOperation.save =>
      'Não foi possível salvar ${subject ?? "as alterações"} agora. Tente novamente.',
    FailureOperation.remove =>
      'Não foi possível excluir ${subject ?? "o registro"} agora. Tente novamente.',
    FailureOperation.requestCode =>
      'Não foi possível confirmar o envio do código. Aguarde antes de solicitar outro.',
    _ => 'Não foi possível concluir agora. Tente novamente em instantes.',
  };
}
