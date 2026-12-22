/// Kiểm tra dữ liệu nhập; trả về null khi hợp lệ.
class Validators {
  const Validators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phone = RegExp(r'^0\d{9}$');
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digit = RegExp(r'\d');

  static String? required(String? value, String message) =>
      value == null || value.trim().isEmpty ? message : null;

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Vui lòng nhập email';
    return _email.hasMatch(text) ? null : 'Email không đúng định dạng';
  }

  /// Đưa số di động về dạng 0xxxxxxxxx, nhận cả "+84 901..." và "901...".
  static String normalizePhone(String value) {
    final text = value.replaceAll(RegExp(r'[\s.\-()]'), '');
    if (text.startsWith('+84')) return '0${text.substring(3)}';
    return text.startsWith('0') ? text : '0$text';
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập số điện thoại';
    }
    return _phone.hasMatch(normalizePhone(value))
        ? null
        : 'Số điện thoại không hợp lệ';
  }

  /// Email hoặc số điện thoại, dùng khi đăng nhập và quên mật khẩu.
  static String? identifier(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Vui lòng nhập email hoặc số điện thoại';
    if (text.contains('@')) return email(text);
    return _phone.hasMatch(normalizePhone(text))
        ? null
        : 'Email hoặc số điện thoại không hợp lệ';
  }

  /// Dạng gửi lên máy chủ: email viết thường, số điện thoại dạng 0xxxxxxxxx.
  static String normalizeIdentifier(String value) {
    final text = value.trim();
    return text.contains('@') ? text.toLowerCase() : normalizePhone(text);
  }

  /// Cùng quy tắc với máy chủ: 8–100 ký tự, có cả chữ và số.
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu';
    if (value.length < 8) return 'Mật khẩu phải có ít nhất 8 ký tự';
    if (value.length > 100) return 'Mật khẩu tối đa 100 ký tự';
    if (!_letter.hasMatch(value) || !_digit.hasMatch(value)) {
      return 'Mật khẩu phải có cả chữ và số';
    }
    return null;
  }
}

/// Các tiêu chí độ mạnh mật khẩu hiển thị dưới ô nhập.
class PasswordStrength {
  PasswordStrength(String value)
    : hasLength = value.length >= 8,
      hasLetter = RegExp(r'\p{L}', unicode: true).hasMatch(value),
      hasDigit = RegExp(r'\d').hasMatch(value),
      hasUpperOrSymbol =
          RegExp(r'[A-Z]').hasMatch(value) ||
          RegExp(r'[^\p{L}\d\s]', unicode: true).hasMatch(value),
      isLong = value.length >= 12;

  final bool hasLength;
  final bool hasLetter;
  final bool hasDigit;
  final bool hasUpperOrSymbol;
  final bool isLong;

  /// Từ 0 (trống) đến 4 (rất mạnh). Chưa đủ 3 tiêu chí bắt buộc thì tối đa là 1.
  int get level {
    final required = hasLength && hasLetter && hasDigit;
    if (!required) {
      return (hasLength || hasLetter || hasDigit) ? 1 : 0;
    }
    return 2 +
        (hasUpperOrSymbol ? 1 : 0) +
        (isLong && hasUpperOrSymbol ? 1 : 0);
  }

  String get label =>
      const ['', 'Yếu', 'Trung bình', 'Mạnh', 'Rất mạnh'][level];
}
