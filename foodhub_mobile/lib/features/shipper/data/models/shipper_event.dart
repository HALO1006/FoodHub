/// Thay đổi đến từ bên ngoài trong lúc shipper đang mở app.
sealed class ShipperEvent {
  const ShipperEvent();
}

/// Có đơn mới chờ nhận; chỉ đến khi đang bật nhận đơn.
class TaskAdded extends ShipperEvent {
  const TaskAdded(this.restaurantName);

  final String restaurantName;
}

/// Một đơn đang chờ đã có người nhận hoặc đã bị hủy.
class TaskRemoved extends ShipperEvent {
  const TaskRemoved();
}

/// Nhà hàng hoặc khách vừa đổi trạng thái đơn mà shipper đang giữ.
class DeliveryChanged extends ShipperEvent {
  const DeliveryChanged({
    required this.orderCode,
    required this.isReady,
    required this.isCancelled,
  });

  final String orderCode;
  final bool isReady;
  final bool isCancelled;
}

/// Shipper vừa di chuyển.
class Moved extends ShipperEvent {
  const Moved();
}

/// Vừa có mạng trở lại, dữ liệu đang hiện có thể đã cũ.
class Reconnected extends ShipperEvent {
  const Reconnected();
}
