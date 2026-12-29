import '../../../../core/network/api_client.dart';
import '../../../../shared/models/auth_session.dart';
import '../github_auth.dart';
import '../models/password_reset.dart';
import '../models/register_request.dart';

class AuthRepository {
  const AuthRepository(this._api);

  final ApiClient _api;

  /// Đã gắn phiên đăng nhập; các tính năng khác dùng chung để gọi máy chủ.
  ApiClient get api => _api;

  /// [identifier]: email hoặc số điện thoại.
  Future<AuthSession> login(String identifier, String password) async =>
      AuthSession.fromJson(
        await _api.post(
          '/auth/login',
          body: {'identifier': identifier, 'password': password},
        ),
      );

  Future<AuthSession> loginWithGoogle(String idToken) async =>
      AuthSession.fromJson(
        await _api.post('/auth/google', body: {'idToken': idToken}),
      );

  Future<AuthSession> loginWithGithub(
    GithubAuthorization authorization,
  ) async => AuthSession.fromJson(
    await _api.post(
      '/auth/github',
      body: {
        'code': authorization.code,
        'codeVerifier': authorization.codeVerifier,
      },
    ),
  );

  Future<AuthSession> register(RegisterRequest request) async =>
      AuthSession.fromJson(
        await _api.post('/auth/register', body: request.toJson()),
      );

  Future<AuthUser> currentUser() async =>
      AuthUser.fromJson(await _api.get('/users/me'));

  Future<void> logout(String refreshToken) =>
      _api.post('/auth/logout', body: {'refreshToken': refreshToken});

  Future<ResetCodeRequest> forgotPassword(String identifier) async =>
      ResetCodeRequest.fromJson(
        await _api.post(
          '/auth/forgot-password',
          body: {'identifier': identifier},
        ),
      );

  /// Trả về token dùng cho [resetPassword].
  Future<String> verifyResetCode(String identifier, String code) async {
    final data = await _api.post(
      '/auth/verify-reset-code',
      body: {'identifier': identifier, 'code': code},
    );
    return data['resetToken'] as String;
  }

  Future<void> resetPassword(String token, String newPassword) => _api.post(
    '/auth/reset-password',
    body: {'token': token, 'newPassword': newPassword},
  );
}
