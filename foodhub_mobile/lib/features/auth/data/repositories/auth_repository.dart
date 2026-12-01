import '../../../../core/network/api_client.dart';
import '../../../../shared/models/auth_session.dart';
import '../models/register_request.dart';

class AuthRepository {
  const AuthRepository(this._api);

  final ApiClient _api;

  Future<AuthSession> login(String email, String password) async =>
      AuthSession.fromJson(
        await _api.post(
          '/auth/login',
          body: {'email': email, 'password': password},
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
}
