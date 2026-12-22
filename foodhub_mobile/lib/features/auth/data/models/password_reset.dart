/// Kết quả yêu cầu gửi mã đặt lại mật khẩu.
class ResetCodeRequest {
  const ResetCodeRequest({
    required this.message,
    required this.codeValidSeconds,
    required this.resendAfterSeconds,
    this.devCode,
  });

  factory ResetCodeRequest.fromJson(Map<String, dynamic> json) =>
      ResetCodeRequest(
        message: json['message'] as String? ?? '',
        codeValidSeconds: (json['codeValidSeconds'] as num?)?.toInt() ?? 600,
        resendAfterSeconds: (json['resendAfterSeconds'] as num?)?.toInt() ?? 60,
        devCode: json['devCode'] as String?,
      );

  final String message;
  final int codeValidSeconds;
  final int resendAfterSeconds;

  /// Chỉ có khi máy chủ chạy chế độ phát triển (chưa cấu hình gửi email).
  final String? devCode;
}

/// Tham số của màn hình nhập mã.
class VerifyCodeArgs {
  const VerifyCodeArgs({required this.identifier, required this.request});

  final String identifier;
  final ResetCodeRequest request;
}

/// Tham số của màn hình đặt mật khẩu mới.
class ResetPasswordArgs {
  const ResetPasswordArgs({required this.identifier, required this.token});

  final String identifier;
  final String token;
}

/// Tham số của màn hình đăng nhập: điền sẵn tài khoản và báo kết quả bước trước.
class LoginArgs {
  const LoginArgs({this.identifier, this.message});

  final String? identifier;
  final String? message;
}
