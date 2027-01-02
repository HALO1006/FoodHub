import '../../../../shared/enums/order_status.dart';

/// Chi phí của giỏ hàng hiện tại, do máy chủ tính.
class CheckoutQuote {
  const CheckoutQuote({
    required this.subtotalAmount,
    required this.deliveryFee,
    required this.discountAmount,
  });

  final int subtotalAmount;
  final int deliveryFee;
  final int discountAmount;

  int get totalAmount => subtotalAmount + deliveryFee - discountAmount;
}

class CheckoutRequest {
  const CheckoutRequest({
    required this.addressId,
    required this.paymentMethod,
    this.voucherCode,
    this.customerNote,
  });

  final String addressId;
  final PaymentMethod paymentMethod;
  final String? voucherCode;
  final String? customerNote;
}
