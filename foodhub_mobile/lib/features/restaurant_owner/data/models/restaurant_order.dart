import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/order_item.dart';

class RestaurantOrder {
  const RestaurantOrder({
    required this.id,
    required this.code,
    required this.status,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.items,
    required this.deliveryFee,
    required this.discountAmount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.placedAt,
    this.customerNote,
    this.cancelReason,
  });

  final String id;
  final String code;
  final OrderStatus status;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final List<OrderItem> items;
  final int deliveryFee;
  final int discountAmount;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final DateTime placedAt;
  final String? customerNote;

  /// Lý do nhà hàng từ chối hoặc đơn bị hủy.
  final String? cancelReason;

  int get subtotalAmount => items.fold(0, (sum, item) => sum + item.lineTotal);
  int get totalAmount => subtotalAmount + deliveryFee - discountAmount;

  /// Phần của nhà hàng, không gồm phí giao hàng.
  int get revenue => subtotalAmount - discountAmount;

  RestaurantOrder withStatus(OrderStatus status, [String? cancelReason]) =>
      RestaurantOrder(
        id: id,
        code: code,
        status: status,
        customerName: customerName,
        customerPhone: customerPhone,
        deliveryAddress: deliveryAddress,
        items: items,
        deliveryFee: deliveryFee,
        discountAmount: discountAmount,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus,
        placedAt: placedAt,
        customerNote: customerNote,
        cancelReason: cancelReason ?? this.cancelReason,
      );
}
