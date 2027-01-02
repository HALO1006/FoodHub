/// Định dạng số tiền và thời gian theo kiểu Việt Nam.
class Formatters {
  const Formatters._();

  static final RegExp _thousands = RegExp(r'\B(?=(\d{3})+$)');

  static String number(num value) =>
      value.round().toString().replaceAllMapped(_thousands, (_) => '.');

  /// Một chữ số thập phân, ví dụ 4,8.
  static String decimal(num value) =>
      value.toStringAsFixed(1).replaceAll('.', ',');

  static String money(num value) => '${number(value)}đ';

  /// Dạng ngắn cho thẻ số liệu và trục biểu đồ, ví dụ 1,2 Tr.
  static String compact(num value) {
    String short(double scaled, String unit) {
      final text = scaled.toStringAsFixed(scaled >= 100 ? 0 : 1);
      final trimmed = text.endsWith('.0')
          ? text.substring(0, text.length - 2)
          : text;
      return '${trimmed.replaceAll('.', ',')} $unit';
    }

    if (value >= 1e9) return short(value / 1e9, 'Tỷ');
    if (value >= 1e6) return short(value / 1e6, 'Tr');
    if (value >= 1e4) return short(value / 1e3, 'N');
    return number(value);
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  static String dayMonth(DateTime date) =>
      '${_two(date.day)}/${_two(date.month)}';

  static String monthYear(DateTime date) => '${_two(date.month)}/${date.year}';

  static String date(DateTime date) => '${dayMonth(date)}/${date.year}';

  static String dateTime(DateTime date) =>
      '${_two(date.hour)}:${_two(date.minute)} ${Formatters.date(date)}';
}
