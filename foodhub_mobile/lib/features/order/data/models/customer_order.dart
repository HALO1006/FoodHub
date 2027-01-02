import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/order_item.dart';

class CustomerOrder {
  const CustomerOrder({
    required this.id,
    required this.code,
    required this.status,
    required this.restaurantId,
    required this.restaurantName,
    required this.items,
    required this.deliveryFee,
    required this.discountAmount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.recipientName,
    required this.recipientPhone,
    required this.deliveryAddress,
    required this.placedAt,
    this.customerNote,
    this.cancelReason,
    this.isReviewed = false,
  });

  final String id;
  final String code;
  final OrderStatus status;
  final String restaurantId;
  final String restaurantName;
  final List<OrderItem> items;
  final int deliveryFee;
  final int discountAmount;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final String recipientName;
  final String recipientPhone;
  final String deliveryAddress;
  final DateTime placedAt;
  final String? customerNote;
  final String? cancelReason;
  final bool isReviewed;

  int get subtotalAmount => items.fold(0, (sum, item) => sum + item.lineTotal);
  int get totalAmount => subtotalAmount + deliveryFee - discountAmount;

  bool get isFinished =>
      status == OrderStatus.delivered || status.isClosedUnfulfilled;

  /// Chỉ hủy được trước khi nhà hàng bắt đầu chuẩn bị món.
  bool get canCancel =>
      status == OrderStatus.pending || status == OrderStatus.confirmed;

  bool get canReview => status == OrderStatus.delivered && !isReviewed;

  /// Đơn trả trước nhưng chưa nhận được tiền.
  bool get needsPayment =>
      !isFinished &&
      paymentMethod != PaymentMethod.cod &&
      paymentStatus != PaymentStatus.paid;

  /// Shipper đang trên đường đến khách.
  bool get isOnTheWay =>
      status == OrderStatus.pickedUp || status == OrderStatus.delivering;

  CustomerOrder copyWith({
    OrderStatus? status,
    PaymentStatus? paymentStatus,
    String? cancelReason,
    bool? isReviewed,
  }) => CustomerOrder(
    id: id,
    code: code,
    status: status ?? this.status,
    restaurantId: restaurantId,
    restaurantName: restaurantName,
    items: items,
    deliveryFee: deliveryFee,
    discountAmount: discountAmount,
    paymentMethod: paymentMethod,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    recipientName: recipientName,
    recipientPhone: recipientPhone,
    deliveryAddress: deliveryAddress,
    placedAt: placedAt,
    customerNote: customerNote,
    cancelReason: cancelReason ?? this.cancelReason,
    isReviewed: isReviewed ?? this.isReviewed,
  );
}
