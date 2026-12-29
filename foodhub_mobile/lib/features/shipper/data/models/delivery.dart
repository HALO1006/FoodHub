import 'delivery_route.dart';

enum DeliveryStatus {
  waitingShipper('WAITING_SHIPPER', 'Chờ nhận'),
  assigned('ASSIGNED', 'Đang đến lấy món'),
  inTransit('IN_TRANSIT', 'Đang giao'),
  delivered('DELIVERED', 'Đã giao'),
  cancelled('CANCELLED', 'Giao thất bại');

  const DeliveryStatus(this.code, this.label);

  final String code;
  final String label;

  bool get isActive => this == assigned || this == inTransit;

  static DeliveryStatus fromCode(Object? code) => values.firstWhere(
    (status) => status.code == code,
    // PICKING_UP: máy chủ có khai báo nhưng chưa dùng.
    orElse: () => assigned,
  );
}

class DeliveryItem {
  const DeliveryItem(this.name, this.quantity);

  final String name;
  final int quantity;
}

class Delivery {
  const Delivery({
    required this.id,
    required this.orderCode,
    required this.status,
    required this.restaurantName,
    required this.restaurantPhone,
    required this.pickupAddress,
    required this.dropoffAddress,
    required this.distanceKm,
    required this.deliveryFee,
    required this.cashToCollect,
    required this.items,
    required this.createdAt,
    this.recipientName,
    this.recipientPhone,
    this.customerNote,
    this.finishedAt,
    this.failReason,
    this.pickup,
    this.dropoff,
  });

  /// Mã lỗi khi shipper khác đã nhận đơn trước.
  static const String takenCode = 'DELIVERY_NOT_AVAILABLE';

  final String id;
  final String orderCode;
  final DeliveryStatus status;
  final String restaurantName;
  final String restaurantPhone;
  final String pickupAddress;
  final String dropoffAddress;

  /// Đường thẳng từ nhà hàng đến khách; null khi địa chỉ chưa có tọa độ.
  final double? distanceKm;
  final int deliveryFee;

  /// 0 khi khách đã thanh toán trực tuyến.
  final int cashToCollect;
  final List<DeliveryItem> items;
  final DateTime createdAt;

  /// Thông tin người nhận chỉ có sau khi shipper đã nhận đơn.
  final String? recipientName;
  final String? recipientPhone;
  final String? customerNote;

  /// Lúc giao xong hoặc báo thất bại.
  final DateTime? finishedAt;
  final String? failReason;

  /// Tọa độ nhà hàng và khách; tọa độ khách chỉ có sau khi đã nhận đơn.
  final GeoPoint? pickup;
  final GeoPoint? dropoff;

  Delivery copyWith({
    DeliveryStatus? status,
    String? recipientName,
    String? recipientPhone,
    DateTime? finishedAt,
    String? failReason,
  }) => Delivery(
    id: id,
    orderCode: orderCode,
    status: status ?? this.status,
    restaurantName: restaurantName,
    restaurantPhone: restaurantPhone,
    pickupAddress: pickupAddress,
    dropoffAddress: dropoffAddress,
    distanceKm: distanceKm,
    deliveryFee: deliveryFee,
    cashToCollect: cashToCollect,
    items: items,
    createdAt: createdAt,
    recipientName: recipientName ?? this.recipientName,
    recipientPhone: recipientPhone ?? this.recipientPhone,
    customerNote: customerNote,
    finishedAt: finishedAt ?? this.finishedAt,
    failReason: failReason ?? this.failReason,
    pickup: pickup,
    dropoff: dropoff,
  );
}
