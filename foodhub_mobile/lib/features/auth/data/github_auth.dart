import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

import '../../../core/config/app_config.dart';

/// Lỗi khi xin quyền đăng nhập GitHub (không phải khi người dùng tự hủy).
class GithubAuthException implements Exception {
  const GithubAuthException(this.message);

  final String message;

  @override
  String toString() => 'GithubAuthException($message)';
}

/// Mã GitHub cấp cho app và bí mật PKCE đi kèm; máy chủ FoodHub đổi chúng lấy tài khoản.
typedef GithubAuthorization = ({String code, String codeVerifier});

/// Mở trang đăng nhập GitHub và trả về mã để gửi cho máy chủ FoodHub.
abstract interface class GithubAuth {
  /// Null khi người dùng hủy.
  Future<GithubAuthorization?> requestCode();
}

/// Mở [url] trong trình duyệt, trả về địa chỉ mà trang chuyển hướng về app.
typedef AuthBrowser = Future<String> Function(String url, String scheme);

class GithubOAuth implements GithubAuth {
  GithubOAuth({String? clientId, AuthBrowser? browser})
    : _clientId = clientId ?? AppConfig.githubClientId,
      _browser = browser ?? _openBrowser;

  /// Phải trùng với Authorization callback URL của OAuth App và với máy chủ.
  /// Scheme được khai báo trong AndroidManifest.xml.
  static const String redirectUri = 'foodhub://oauth/github';
  static const String _scheme = 'foodhub';

  final String _clientId;
  final AuthBrowser _browser;

  static Future<String> _openBrowser(String url, String scheme) =>
      FlutterWebAuth2.authenticate(url: url, callbackUrlScheme: scheme);

  static bool get _supportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  /// 32 byte ngẫu nhiên, viết thành 43 ký tự an toàn trong URL.
  static String _randomToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  @override
  Future<GithubAuthorization?> requestCode() async {
    if (!_supportedPlatform) {
      throw const GithubAuthException(
        'Đăng nhập GitHub hiện chỉ hỗ trợ trên Android và iOS.',
      );
    }
    if (_clientId.isEmpty) {
      throw const GithubAuthException(
        'Ứng dụng chưa được cấu hình đăng nhập GitHub (thiếu GITHUB_CLIENT_ID).',
      );
    }

    final state = _randomToken();
    final codeVerifier = _randomToken();
    final url = Uri.https('github.com', '/login/oauth/authorize', {
      'client_id': _clientId,
      'redirect_uri': redirectUri,
      'scope': 'read:user user:email',
      'state': state,
      'code_challenge': base64Url
          .encode(sha256.convert(ascii.encode(codeVerifier)).bytes)
          .replaceAll('=', ''),
      'code_challenge_method': 'S256',
    });

    final Map<String, String> answer;
    try {
      answer = Uri.parse(
        await _browser(url.toString(), _scheme),
      ).queryParameters;
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') return null;
      debugPrint('GitHub sign-in failed: ${e.code} ${e.message}');
      throw const GithubAuthException(
        'Không mở được trang đăng nhập GitHub, vui lòng thử lại.',
      );
    }

    final error = answer['error'];
    if (error == 'access_denied') return null;
    if (error != null) {
      debugPrint('GitHub sign-in refused: $error');
      throw const GithubAuthException(
        'Cấu hình đăng nhập GitHub chưa đúng. Vui lòng liên hệ quản trị viên.',
      );
    }
    final code = answer['code'];
    // state khác nghĩa là câu trả lời không thuộc về lần đăng nhập này.
    if (answer['state'] != state || code == null || code.isEmpty) {
      throw const GithubAuthException(
        'Phiên đăng nhập GitHub không hợp lệ, vui lòng thử lại.',
      );
    }
    return (code: code, codeVerifier: codeVerifier);
  }
}
