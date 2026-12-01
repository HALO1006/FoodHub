import 'package:flutter/foundation.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/storage/session_store.dart';
import '../../data/models/register_request.dart';
import '../../data/repositories/auth_repository.dart';

/// Trạng thái đăng nhập của toàn ứng dụng.
class AuthController extends ChangeNotifier {
  AuthController({required this._store, required this._repository}) {
    _store.addListener(notifyListeners);
  }

  final SessionStore _store;
  final AuthRepository _repository;

  AuthUser? get user => _store.current?.user;

  bool get isLoggedIn => user != null;

  /// Khôi phục phiên đã lưu khi mở app. Mất mạng thì vẫn giữ phiên cũ.
  Future<void> restore() async {
    await _store.load();
    if (_store.current == null) return;
    try {
      final user = await _repository.currentUser();
      final session = _store.current;
      if (session != null) await _store.save(session.withUser(user));
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _store.clear();
    }
  }

  Future<void> login(String email, String password) async {
    await _store.save(await _repository.login(email.trim(), password));
  }

  Future<void> register(RegisterRequest request) async {
    await _store.save(await _repository.register(request));
  }

  /// Luôn đăng xuất trên máy, kể cả khi không gọi được máy chủ.
  Future<void> logout() async {
    final session = _store.current;
    if (session == null) return;
    try {
      await _repository.logout(session.refreshToken);
    } on ApiException {
      // Refresh token sẽ tự hết hạn.
    }
    await _store.clear();
  }

  @override
  void dispose() {
    _store.removeListener(notifyListeners);
    super.dispose();
  }
}
