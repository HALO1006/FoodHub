import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../shared/models/auth_session.dart';

export '../../shared/models/auth_session.dart';

/// Nơi lưu chuỗi bí mật; tách riêng để test không cần thiết bị thật.
abstract interface class SecretStorage {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

class SecureSecretStorage implements SecretStorage {
  const SecureSecretStorage();

  static const String _key = 'foodhub.session';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);

  @override
  Future<void> delete() => _storage.delete(key: _key);
}

/// Phiên đăng nhập hiện tại; báo cho giao diện mỗi khi thay đổi.
class SessionStore extends ChangeNotifier {
  SessionStore(this._storage);

  final SecretStorage _storage;
  AuthSession? _current;

  AuthSession? get current => _current;

  Future<void> load() async {
    try {
      final raw = await _storage.read();
      _current = raw == null ? null : AuthSession.fromJson(jsonDecode(raw));
    } catch (_) {
      // Dữ liệu hỏng hoặc không giải mã được: coi như chưa đăng nhập.
      _current = null;
      await _ignoreErrors(_storage.delete());
    }
    notifyListeners();
  }

  Future<void> save(AuthSession session) async {
    _current = session;
    notifyListeners();
    await _ignoreErrors(_storage.write(jsonEncode(session.toJson())));
  }

  Future<void> clear() async {
    _current = null;
    notifyListeners();
    await _ignoreErrors(_storage.delete());
  }

  /// Không lưu được xuống máy thì phiên vẫn dùng được đến khi tắt app.
  static Future<void> _ignoreErrors(Future<void> action) async {
    try {
      await action;
    } catch (e) {
      debugPrint('Session storage error: ${e.runtimeType}');
    }
  }
}
