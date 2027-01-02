import '../../../../shared/models/report_series.dart';
import 'restaurant_order.dart';

class RestaurantDashboard {
  const RestaurantDashboard({
    required this.isOpen,
    required this.pending,
    required this.preparing,
    required this.completedToday,
    required this.revenueToday,
    required this.newOrders,
  });

  final bool isOpen;
  final int pending;

  /// Gồm đơn đã xác nhận và đơn đang chuẩn bị.
  final int preparing;
  final int completedToday;
  final int revenueToday;

  /// Các đơn chờ xác nhận, đơn đặt trước ở trên.
  final List<RestaurantOrder> newOrders;
}

class TopProduct {
  const TopProduct({
    required this.name,
    required this.quantity,
    required this.revenue,
  });

  final String name;
  final int quantity;
  final int revenue;
}

class RestaurantReport extends ReportSeries {
  const RestaurantReport({
    required super.group,
    required super.points,
    required this.topProducts,
  });

  final List<TopProduct> topProducts;
}
