import '../../../../shared/models/delivery_route.dart';

/// Shipper của đơn và vị trí hiện tại.
class OrderTracking {
  const OrderTracking({
    required this.shipperName,
    required this.shipperPhone,
    this.route,
  });

  final String shipperName;
  final String shipperPhone;

  /// Null khi shipper chưa gửi vị trí.
  final DeliveryRoute? route;
}
