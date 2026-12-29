import 'admin_order.dart';
import 'admin_restaurant.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.customers,
    required this.restaurants,
    required this.pendingRestaurants,
    required this.shippers,
    required this.pendingShippers,
    required this.orders,
    required this.ordersToday,
    required this.revenue,
    required this.revenueToday,
    required this.recentOrders,
    required this.newRestaurants,
  });

  final int customers;
  final int restaurants;
  final int pendingRestaurants;
  final int shippers;
  final int pendingShippers;
  final int orders;
  final int ordersToday;
  final int revenue;
  final int revenueToday;
  final List<AdminOrder> recentOrders;
  final List<AdminRestaurant> newRestaurants;
}

/// Mỗi cột của biểu đồ là một ngày, một tháng hay một năm.
enum ReportGroup {
  day('Ngày'),
  month('Tháng'),
  year('Năm');

  const ReportGroup(this.label);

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

class RankedPartner {
  const RankedPartner({
    required this.name,
    required this.orders,
    required this.revenue,
  });

  final String name;
  final int orders;
  final int revenue;
}

class AdminReport {
  const AdminReport({
    required this.group,
    required this.points,
    required this.newCustomers,
    required this.activeRestaurants,
    required this.topRestaurants,
    required this.topShippers,
  });

  final ReportGroup group;
  final List<ReportPoint> points;
  final int newCustomers;

  /// Số nhà hàng có đơn trong khoảng thời gian.
  final int activeRestaurants;
  final List<RankedPartner> topRestaurants;
  final List<RankedPartner> topShippers;

  int _sum(int Function(ReportPoint) of) =>
      points.fold(0, (total, point) => total + of(point));

  int get orders => _sum((p) => p.orders);
  int get delivered => _sum((p) => p.delivered);
  int get cancelled => _sum((p) => p.cancelled);
  int get revenue => _sum((p) => p.revenue);
}
