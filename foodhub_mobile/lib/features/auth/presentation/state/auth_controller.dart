import 'package:flutter/foundation.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/session_store.dart';
import '../../../../core/utils/validators.dart';
import '../../data/github_auth.dart';
import '../../data/google_auth.dart';
import '../../data/models/password_reset.dart';
import '../../data/models/register_request.dart';
import '../../data/repositories/auth_repository.dart';

/// Trạng thái đăng nhập của toàn ứng dụng.
class AuthController extends ChangeNotifier {
  AuthController({
    required this._store,
    required this._repository,
    GoogleAuth? googleAuth,
    GithubAuth? githubAuth,
  }) : _google = googleAuth ?? GoogleSignInAuth(),
       _github = githubAuth ?? GithubOAuth() {
    _store.addListener(_onSessionChanged);
    _hadSession = _store.current != null;
  }

  final SessionStore _store;
  final AuthRepository _repository;
  final GoogleAuth _google;
  final GithubAuth _github;

  bool _hadSession = false;
  bool _endingOnPurpose = false;
  bool _sessionExpired = false;
  bool _restored = false;

  AuthUser? get user => _store.current?.user;

  /// Gọi máy chủ dưới danh nghĩa người đang đăng nhập.
  ApiClient get api => _repository.api;

  /// Chỉ dành cho kết nối không đi qua [api], như WebSocket.
  String? get accessToken => _store.current?.accessToken;

  /// Đã đọc xong phiên lưu trên máy (màn hình mở app đã chạy xong [restore]).
  bool get isRestored => _restored;

  bool get isLoggedIn => user != null;

  /// Đúng một lần sau khi máy chủ từ chối phiên (hết hạn, bị khóa, đổi mật khẩu nơi khác).
  bool takeSessionExpired() {
    final expired = _sessionExpired;
    _sessionExpired = false;
    return expired;
  }

  void _onSessionChanged() {
    final hasSession = _store.current != null;
    if (_hadSession && !hasSession && !_endingOnPurpose) _sessionExpired = true;
    _hadSession = hasSession;
    notifyListeners();
  }

  /// Khôi phục phiên đã lưu khi mở app. Mất mạng thì vẫn giữ phiên cũ.
  Future<void> restore() async {
    await _store.load();
    if (_store.current != null) {
      try {
        final user = await _repository.currentUser();
        final session = _store.current;
        if (session != null) await _store.save(session.withUser(user));
      } on ApiException catch (e) {
        if (e.isUnauthorized) await _endSession();
      }
    }
    // Màn hình mở app tự chuyển đến trang phù hợp, không cần báo hết phiên.
    _sessionExpired = false;
    _restored = true;
  }

  Future<void> login(String identifier, String password) async {
    await _store.save(
      await _repository.login(
        Validators.normalizeIdentifier(identifier),
        password,
      ),
    );
  }

  /// Trả về false khi người dùng đóng hộp chọn tài khoản Google.
  /// Ném [GoogleAuthException] hoặc [ApiException] khi thất bại.
  Future<bool> loginWithGoogle() async {
    final idToken = await _google.requestIdToken();
    if (idToken == null) return false;
    try {
      await _store.save(await _repository.loginWithGoogle(idToken));
      return true;
    } catch (_) {
      // Lần sau người dùng được chọn lại tài khoản khác.
      await _google.signOut();
      rethrow;
    }
  }

  /// Trả về false khi người dùng đóng trang GitHub hoặc không cho phép.
  /// Ném [GithubAuthException] hoặc [ApiException] khi thất bại.
  Future<bool> loginWithGithub() async {
    final authorization = await _github.requestCode();
    if (authorization == null) return false;
    await _store.save(await _repository.loginWithGithub(authorization));
    return true;
  }

  /// Tạo tài khoản. Không tự đăng nhập: người dùng đăng nhập lại ở bước sau.
  Future<void> register(RegisterRequest request) async {
    await _repository.register(request);
  }

  Future<ResetCodeRequest> requestResetCode(String identifier) =>
      _repository.forgotPassword(Validators.normalizeIdentifier(identifier));

  Future<String> verifyResetCode(String identifier, String code) => _repository
      .verifyResetCode(Validators.normalizeIdentifier(identifier), code);

  Future<void> resetPassword(String token, String newPassword) =>
      _repository.resetPassword(token, newPassword);

  /// Luôn đăng xuất trên máy, kể cả khi không gọi được máy chủ.
  Future<void> logout() async {
    final session = _store.current;
    if (session == null) return;
    _endingOnPurpose = true;
    try {
      try {
        await _repository.logout(session.refreshToken);
      } on ApiException {
        // Refresh token sẽ tự hết hạn.
      }
      await _google.signOut();
      await _store.clear();
    } finally {
      _endingOnPurpose = false;
    }
  }

  Future<void> _endSession() async {
    _endingOnPurpose = true;
    try {
      await _store.clear();
    } finally {
      _endingOnPurpose = false;
    }
  }

  @override
  void dispose() {
    _store.removeListener(_onSessionChanged);
    super.dispose();
  }
}
