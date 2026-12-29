import 'delivery.dart';

enum Availability {
  ready('Sẵn sàng'),
  resting('Tạm nghỉ'),
  delivering('Đang giao');

  const Availability(this.label);

  final String label;
}

class ShipperDashboard {
  const ShipperDashboard({
    required this.isAccepting,
    required this.active,
    required this.completedToday,
    required this.earnedToday,
  });

  /// Nút sẵn sàng nhận đơn đang bật.
  final bool isAccepting;
  final List<Delivery> active;
  final int completedToday;
  final int earnedToday;

  Availability get availability {
    if (active.isNotEmpty) return Availability.delivering;
    return isAccepting ? Availability.ready : Availability.resting;
  }
}

enum EarningsPeriod {
  day('Ngày', 'Hôm nay'),
  week('Tuần', 'Tuần này'),
  month('Tháng', 'Tháng này');

  const EarningsPeriod(this.label, this.currentLabel);

  final String label;
  final String currentLabel;

  /// Tuần bắt đầu từ thứ Hai.
  DateTime startOf(DateTime date) => switch (this) {
    day => DateTime(date.year, date.month, date.day),
    week => DateTime(date.year, date.month, date.day - date.weekday + 1),
    month => DateTime(date.year, date.month),
  };

  /// Kỳ cách [start] một số kỳ về trước.
  DateTime before(DateTime start, int count) => switch (this) {
    day => DateTime(start.year, start.month, start.day - count),
    week => DateTime(start.year, start.month, start.day - 7 * count),
    month => DateTime(start.year, start.month - count),
  };
}

class EarningsPoint {
  const EarningsPoint({
    required this.start,
    required this.deliveries,
    required this.amount,
  });

  final DateTime start;
  final int deliveries;
  final int amount;
}

class EarningsReport {
  const EarningsReport({required this.period, required this.points});

  final EarningsPeriod period;

  /// Từ cũ đến mới; phần tử cuối là kỳ hiện tại.
  final List<EarningsPoint> points;

  EarningsPoint get current => points.last;
  bool get isEmpty => points.every((point) => point.deliveries == 0);
}
