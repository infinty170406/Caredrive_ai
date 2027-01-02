import 'user_role.dart';

class AuthUser {
  final String id;
  final String username;
  final String email;
  final UserRole role;
  final String? fullName;

  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    this.fullName,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String? ?? json['sub'] as String? ?? '',
      username: json['username'] as String? ?? json['preferred_username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: UserRole.fromString(json['role'] as String? ?? (json['roles'] != null && (json['roles'] as List).isNotEmpty ? json['roles'][0].toString() : 'EXAMINER')),
      fullName: json['fullName'] as String? ?? json['name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'role': role.code,
        'fullName': fullName,
      };
}
