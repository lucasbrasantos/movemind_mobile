class AuthChallenge {
  const AuthChallenge({
    required this.id,
    required this.maskedEmail,
    required this.expiresAt,
    required this.resendAt,
  });
  final String id;
  final String maskedEmail;
  final DateTime expiresAt;
  final DateTime resendAt;
  factory AuthChallenge.fromJson(Map<String, dynamic> json) => AuthChallenge(
    id: json['desafioId'] as String,
    maskedEmail: json['emailMascarado'] as String,
    expiresAt: DateTime.parse(json['expiraEm'] as String).toUtc(),
    resendAt: DateTime.parse(json['reenviarEm'] as String).toUtc(),
  );
  Map<String, dynamic> toJson() => {
    'desafioId': id,
    'emailMascarado': maskedEmail,
    'expiraEm': expiresAt.toIso8601String(),
    'reenviarEm': resendAt.toIso8601String(),
  };
}

class AccessMethods {
  const AccessMethods({required this.hasPassword, required this.googleLinked});
  final bool hasPassword;
  final bool googleLinked;
  factory AccessMethods.fromJson(Map<String, dynamic> json) => AccessMethods(
    hasPassword: json['possuiSenha'] == true,
    googleLinked: json['googleVinculado'] == true,
  );
}
