import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/order_item.dart';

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
  final List<OrderItem> items;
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
