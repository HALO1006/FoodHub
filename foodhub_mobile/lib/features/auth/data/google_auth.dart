import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/app_config.dart';

/// Lỗi khi lấy tài khoản Google (không phải khi người dùng tự hủy).
class GoogleAuthException implements Exception {
  const GoogleAuthException(this.message);

  final String message;

  @override
  String toString() => 'GoogleAuthException($message)';
}

/// Mở hộp chọn tài khoản Google và trả về ID token để gửi cho máy chủ FoodHub.
abstract interface class GoogleAuth {
  /// Null khi người dùng hủy.
  Future<String?> requestIdToken();

  /// Quên tài khoản đã chọn, để lần sau được chọn lại.
  Future<void> signOut();
}

class GoogleSignInAuth implements GoogleAuth {
  GoogleSignInAuth();

  final GoogleSignIn _signIn = GoogleSignIn.instance;
  Future<void>? _initialized;

  static bool get _supportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<void> _initialize() => _initialized ??= _signIn.initialize(
    clientId: AppConfig.googleIosClientId.isEmpty
        ? null
        : AppConfig.googleIosClientId,
    serverClientId: AppConfig.googleServerClientId.isEmpty
        ? null
        : AppConfig.googleServerClientId,
  );

  @override
  Future<String?> requestIdToken() async {
    if (!_supportedPlatform) {
      throw const GoogleAuthException(
        'Đăng nhập Google hiện chỉ hỗ trợ trên Android và iOS.',
      );
    }
    if (AppConfig.googleServerClientId.isEmpty) {
      throw const GoogleAuthException(
        'Ứng dụng chưa được cấu hình đăng nhập Google (thiếu GOOGLE_SERVER_CLIENT_ID).',
      );
    }
    try {
      await _initialize();
      if (!_signIn.supportsAuthenticate()) {
        throw const GoogleAuthException(
          'Thiết bị này không hỗ trợ đăng nhập Google.',
        );
      }
      final account = await _signIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const GoogleAuthException(
          'Google không trả về thông tin xác thực, vui lòng thử lại.',
        );
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      switch (e.code) {
        case GoogleSignInExceptionCode.canceled:
          return null;
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          debugPrint('Google Sign-In configuration error: ${e.description}');
          throw const GoogleAuthException(
            'Cấu hình đăng nhập Google chưa đúng. Vui lòng liên hệ quản trị viên.',
          );
        default:
          debugPrint('Google Sign-In failed: ${e.code} ${e.description}');
          throw const GoogleAuthException(
            'Không đăng nhập được bằng Google, vui lòng thử lại.',
          );
      }
    }
  }

  @override
  Future<void> signOut() async {
    if (_initialized == null) return;
    try {
      await _signIn.signOut();
    } catch (e) {
      debugPrint('Google sign out failed: ${e.runtimeType}');
    }
  }
}
