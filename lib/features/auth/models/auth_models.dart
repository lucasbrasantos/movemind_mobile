import 'user_model.dart';

class LoginRequest {
  const LoginRequest({required this.email, required this.password});
  final String email;
  final String password;
  Map<String, dynamic> toJson() => {'Email': email.trim(), 'Senha': password};
}

class AuthSession {
  const AuthSession({
    required this.token,
    required this.expiresAt,
    required this.user,
    required this.roles,
  });
  final String token;
  final DateTime expiresAt;
  final UserModel user;
  final List<String> roles;

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    token: json['token'] as String,
    expiresAt: DateTime.parse(json['expiresAt'] as String).toUtc(),
    user: UserModel.fromJson(json['usuario'] as Map<String, dynamic>),
    roles: _stringList(json['roles']),
  );
}

class SessionInfo {
  const SessionInfo({
    required this.authenticated,
    required this.roles,
    this.aspNetUserId,
    this.userId,
    this.email,
  });
  final bool authenticated;
  final String? aspNetUserId;
  final int? userId;
  final String? email;
  final List<String> roles;

  factory SessionInfo.fromJson(Map<String, dynamic> json) {
    if (json['autenticado'] is! bool ||
        (json['autenticado'] == true &&
            (json['usuarioId'] is! int ||
                (json['usuarioId'] as int) <= 0 ||
                json['aspNetUserId'] is! String ||
                (json['aspNetUserId'] as String).isEmpty ||
                json['email'] is! String ||
                (json['email'] as String).isEmpty))) {
      throw const FormatException('Invalid session response');
    }
    return SessionInfo(
      authenticated: json['autenticado'] as bool,
      aspNetUserId: json['aspNetUserId'] as String?,
      userId: json['usuarioId'] as int?,
      email: json['email'] as String?,
      roles: _stringList(json['roles']),
    );
  }
}

List<String> _stringList(Object? value) => value is List
    ? value.whereType<String>().toList(growable: false)
    : const <String>[];
