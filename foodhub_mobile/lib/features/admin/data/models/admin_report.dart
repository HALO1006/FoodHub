import '../../../../shared/models/report_series.dart';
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

class AdminReport extends ReportSeries {
  const AdminReport({
    required super.group,
    required super.points,
    required this.newCustomers,
    required this.activeRestaurants,
    required this.topRestaurants,
    required this.topShippers,
  });

  final int newCustomers;

  /// Số nhà hàng có đơn trong khoảng thời gian.
  final int activeRestaurants;
  final List<RankedPartner> topRestaurants;
  final List<RankedPartner> topShippers;
}
