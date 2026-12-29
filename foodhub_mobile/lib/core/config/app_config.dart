import 'package:flutter/foundation.dart';

class AppConfig {
  const AppConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  /// Đổi bằng `--dart-define=API_BASE_URL=...`. Máy ảo Android gọi máy tính qua 10.0.2.2.
  static String get apiBaseUrl {
    if (_override.isNotEmpty) return _override;
    final androidEmulator =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return 'http://${androidEmulator ? '10.0.2.2' : 'localhost'}:8080/api/v1';
  }

  /// Kênh nhận thông báo tức thời, cùng máy chủ với API.
  static Uri get realtimeUrl {
    final api = Uri.parse(apiBaseUrl);
    return api.replace(
      scheme: api.scheme == 'https' ? 'wss' : 'ws',
      path: '${api.path}/ws',
    );
  }

  /// OAuth client ID loại "Web application" trên Google Cloud; máy chủ chấp nhận token cấp cho ID này.
  /// Mặc định dùng ID của nhóm nên `flutter run` là đủ; đổi bằng `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
  static const String googleServerClientId = _googleServerOverride == ''
      ? '883971670920-fdfng9escqb99g5v3i5j8dn1o6pqv3t5.apps.googleusercontent.com'
      : _googleServerOverride;
  static const String _googleServerOverride = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// OAuth client ID loại "iOS", chỉ cần khi chạy trên iPhone: `--dart-define=GOOGLE_IOS_CLIENT_ID=...`.
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  /// Khóa Google Maps, đặt bằng `--dart-define=GOOGLE_MAPS_API_KEY=...`. Hiện chỉ cấu hình cho Android;
  /// thiếu khóa hoặc chạy trên nền tảng khác thì app vẽ bản đồ minh họa.
  static const String _googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
  );
  static bool get hasGoogleMaps =>
      _googleMapsApiKey.isNotEmpty &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  /// Client ID của GitHub OAuth App, cùng giá trị với máy chủ; đổi bằng `--dart-define=GITHUB_CLIENT_ID=...`.
  /// Client ID là thông tin công khai. Client secret chỉ nằm ở máy chủ, không bao giờ đưa vào app.
  static const String githubClientId = _githubOverride == ''
      ? 'Ov23ctPtcWUfI87T1Gkx'
      : _githubOverride;
  static const String _githubOverride = String.fromEnvironment(
    'GITHUB_CLIENT_ID',
  );
}
