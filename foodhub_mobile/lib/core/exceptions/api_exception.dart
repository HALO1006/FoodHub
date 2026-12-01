/// Lỗi trả về từ máy chủ, hoặc lỗi kết nối khi [statusCode] là null.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
  });

  static const String networkCode = 'NETWORK_ERROR';

  final String code;
  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => statusCode == 401;

  /// Phiên đăng nhập bị máy chủ từ chối (khác với mất mạng hoặc lỗi máy chủ).
  bool get isSessionRejected => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'ApiException($statusCode, $code, $message)';
}
