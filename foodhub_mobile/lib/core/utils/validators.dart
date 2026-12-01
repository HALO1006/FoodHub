/// Kiểm tra dữ liệu nhập; trả về null khi hợp lệ.
class Validators {
  const Validators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phone = RegExp(r'^0\d{9}$');

  static String? required(String? value, String message) =>
      value == null || value.trim().isEmpty ? message : null;

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Vui lòng nhập email';
    return _email.hasMatch(text) ? null : 'Email không đúng định dạng';
  }

  /// Đưa số di động về dạng 0xxxxxxxxx, nhận cả "+84 901..." và "901...".
  static String normalizePhone(String value) {
    final text = value.replaceAll(RegExp(r'[\s.-]'), '');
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

  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu';
    return value.length < 8 ? 'Mật khẩu phải có ít nhất 8 ký tự' : null;
  }
}
