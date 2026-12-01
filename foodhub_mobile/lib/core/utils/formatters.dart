/// 65000 -> "65.000đ"
String formatMoney(num amount) {
  final digits = amount.round().abs().toString();
  final buffer = StringBuffer(amount < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '$buffer'
      'đ';
}

String _two(int n) => n.toString().padLeft(2, '0');

String formatTime(DateTime time) => '${_two(time.hour)}:${_two(time.minute)}';

String formatDate(DateTime time) =>
    '${_two(time.day)}/${_two(time.month)}/${time.year}';

/// "Hôm nay", "Hôm qua" hoặc ngày cụ thể.
String formatDay(DateTime time, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(time.year, time.month, time.day)).inDays;
  return switch (days) {
    0 => 'Hôm nay',
    1 => 'Hôm qua',
    _ => formatDate(time),
  };
}
