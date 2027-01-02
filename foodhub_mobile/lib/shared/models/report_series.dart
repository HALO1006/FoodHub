/// Mỗi cột của biểu đồ là một ngày, một tháng hay một năm.
enum ReportGroup {
  day('Ngày'),
  month('Tháng'),
  year('Năm');

  const ReportGroup(this.label);

  /// Khoảng càng dài thì mỗi cột gộp càng nhiều ngày để biểu đồ vẫn đọc được.
  factory ReportGroup.forDays(int days) => switch (days) {
    <= 62 => day,
    <= 1100 => month,
    _ => year,
  };

  final String label;

  DateTime startOf(DateTime date) => switch (this) {
    day => DateTime(date.year, date.month, date.day),
    month => DateTime(date.year, date.month),
    year => DateTime(date.year),
  };

  DateTime next(DateTime start) => switch (this) {
    day => DateTime(start.year, start.month, start.day + 1),
    month => DateTime(start.year, start.month + 1),
    year => DateTime(start.year + 1),
  };
}

class ReportPoint {
  const ReportPoint({
    required this.start,
    required this.orders,
    required this.delivered,
    required this.cancelled,
    required this.revenue,
  });

  final DateTime start;
  final int orders;
  final int delivered;

  /// Gồm cả đơn bị nhà hàng từ chối.
  final int cancelled;

  /// Tổng tiền của các đơn đã giao.
  final int revenue;
}

/// Số đơn và doanh thu theo từng khoảng thời gian.
class ReportSeries {
  const ReportSeries({required this.group, required this.points});

  final ReportGroup group;
  final List<ReportPoint> points;

  int _sum(int Function(ReportPoint) of) =>
      points.fold(0, (total, point) => total + of(point));

  int get orders => _sum((p) => p.orders);
  int get delivered => _sum((p) => p.delivered);
  int get cancelled => _sum((p) => p.cancelled);
  int get revenue => _sum((p) => p.revenue);
}
