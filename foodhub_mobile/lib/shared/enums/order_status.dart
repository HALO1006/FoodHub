enum OrderStatus {
  pending('PENDING', 'Chờ xác nhận'),
  confirmed('CONFIRMED', 'Đã xác nhận'),
  preparing('PREPARING', 'Đang chuẩn bị'),
  readyForPickup('READY_FOR_PICKUP', 'Chờ lấy món'),
  pickedUp('PICKED_UP', 'Đã lấy món'),
  delivering('DELIVERING', 'Đang giao'),
  delivered('DELIVERED', 'Đã giao'),
  rejected('REJECTED', 'Nhà hàng từ chối'),
  cancelled('CANCELLED', 'Đã hủy');

  const OrderStatus(this.code, this.label);

  final String code;
  final String label;

  bool get isClosedUnfulfilled => this == rejected || this == cancelled;
}

enum PaymentMethod {
  cod('COD', 'Tiền mặt (COD)'),
  vnpay('VNPAY', 'VNPAY'),
  momo('MOMO', 'MoMo');

  const PaymentMethod(this.code, this.label);

  final String code;
  final String label;
}

enum PaymentStatus {
  unpaid('UNPAID', 'Chưa thanh toán'),
  pending('PENDING', 'Đang xử lý'),
  paid('PAID', 'Đã thanh toán'),
  failed('FAILED', 'Thất bại'),
  refunded('REFUNDED', 'Đã hoàn tiền');

  const PaymentStatus(this.code, this.label);

  final String code;
  final String label;
}
