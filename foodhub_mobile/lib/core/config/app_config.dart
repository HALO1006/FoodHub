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

  /// OAuth client ID loại "Web application" trên Google Cloud; máy chủ chấp nhận token cấp cho ID này.
  /// Truyền bằng `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// OAuth client ID loại "iOS", chỉ cần khi chạy trên iPhone: `--dart-define=GOOGLE_IOS_CLIENT_ID=...`.
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
}
