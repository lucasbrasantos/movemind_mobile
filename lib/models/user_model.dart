class UserModel {
  const UserModel({
    required this.id,
    required this.aspNetUserId,
    required this.fullName,
    required this.email,
    this.socialName,
  });
  final int id;
  final String aspNetUserId;
  final String fullName;
  final String? socialName;
  final String email;

  String get displayName =>
      socialName?.trim().isNotEmpty == true ? socialName!.trim() : fullName;

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'] as int,
    aspNetUserId: json['aspNetUserId'] as String,
    fullName: json['nomeCompleto'] as String,
    socialName: json['nomeSocial'] as String?,
    email: json['email'] as String? ?? '',
  );
}
