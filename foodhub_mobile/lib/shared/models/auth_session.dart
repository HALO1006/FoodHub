import '../enums/user_role.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.roles,
    this.avatarUrl,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: json['id'] as String,
    email: json['email'] as String,
    fullName: json['fullName'] as String,
    phone: json['phone'] as String?,
    avatarUrl: json['avatarUrl'] as String?,
    roles: [for (final code in json['roles'] as List) ?UserRole.fromCode(code)],
  );

  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final String? avatarUrl;
  final List<UserRole> roles;

  /// Vai trò quyết định giao diện được mở; null khi máy chủ trả vai trò app chưa biết.
  UserRole? get primaryRole {
    for (final role in UserRole.priority) {
      if (roles.contains(role)) return role;
    }
    return null;
  }

  bool hasRole(UserRole role) => roles.contains(role);

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'fullName': fullName,
    'phone': phone,
    'avatarUrl': avatarUrl,
    'roles': [for (final role in roles) role.code],
  };
}

/// Kết quả của đăng nhập, đăng ký và làm mới token.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
    user: AuthUser.fromJson(json['user'] as Map<String, dynamic>),
  );

  final String accessToken;
  final String refreshToken;
  final AuthUser user;

  AuthSession withUser(AuthUser user) => AuthSession(
    accessToken: accessToken,
    refreshToken: refreshToken,
    user: user,
  );

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'user': user.toJson(),
  };
}
