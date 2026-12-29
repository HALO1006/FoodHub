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

  static OrderStatus fromCode(Object? code) => values.firstWhere(
    (value) => value.code == code,
    orElse: () => pending,
  );

  bool get isClosedUnfulfilled => this == rejected || this == cancelled;
}

enum PaymentMethod {
  cod('COD', 'Tiền mặt (COD)'),
  vnpay('VNPAY', 'VNPAY'),
  momo('MOMO', 'MoMo');

  const PaymentMethod(this.code, this.label);

  final String code;
  final String label;

  static PaymentMethod fromCode(Object? code) => values.firstWhere(
    (value) => value.code == code,
    orElse: () => cod,
  );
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

  static PaymentStatus fromCode(Object? code) => values.firstWhere(
    (value) => value.code == code,
    orElse: () => unpaid,
  );
}

class AdminOrder {
  const AdminOrder({
    required this.id,
    required this.code,
    required this.restaurantName,
    required this.customerName,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.totalAmount,
    required this.placedAt,
  });

  final String id;
  final String code;
  final String restaurantName;
  final String customerName;
  final OrderStatus status;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final int totalAmount;
  final DateTime placedAt;

  /// Khách đã trả tiền nhưng đơn không hoàn thành.
  bool get needsRefund =>
      status.isClosedUnfulfilled && paymentStatus == PaymentStatus.paid;

  AdminOrder copyWith({PaymentStatus? paymentStatus}) => AdminOrder(
    id: id,
    code: code,
    restaurantName: restaurantName,
    customerName: customerName,
    status: status,
    paymentMethod: paymentMethod,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    totalAmount: totalAmount,
    placedAt: placedAt,
  );
}

class AdminOrderItem {
  const AdminOrderItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.options = const [],
  });

  final String name;
  final int quantity;
  final int unitPrice;
  final List<String> options;

  int get lineTotal => quantity * unitPrice;
}

class OrderHistoryEntry {
  const OrderHistoryEntry({
    required this.status,
    required this.changedAt,
    this.note,
  });

  final OrderStatus status;
  final DateTime changedAt;
  final String? note;
}

class AdminOrderDetail {
  const AdminOrderDetail({
    required this.summary,
    required this.items,
    required this.subtotalAmount,
    required this.deliveryFee,
    required this.discountAmount,
    required this.recipientName,
    required this.recipientPhone,
    required this.deliveryAddress,
    required this.history,
    this.shipperName,
    this.customerNote,
    this.cancelReason,
  });

  final AdminOrder summary;
  final List<AdminOrderItem> items;
  final int subtotalAmount;
  final int deliveryFee;
  final int discountAmount;
  final String recipientName;
  final String recipientPhone;
  final String deliveryAddress;
  final String? shipperName;
  final String? customerNote;
  final String? cancelReason;

  /// Từ cũ đến mới.
  final List<OrderHistoryEntry> history;

  AdminOrderDetail withSummary(AdminOrder summary) => AdminOrderDetail(
    summary: summary,
    items: items,
    subtotalAmount: subtotalAmount,
    deliveryFee: deliveryFee,
    discountAmount: discountAmount,
    recipientName: recipientName,
    recipientPhone: recipientPhone,
    deliveryAddress: deliveryAddress,
    history: history,
    shipperName: shipperName,
    customerNote: customerNote,
    cancelReason: cancelReason,
  );
}
