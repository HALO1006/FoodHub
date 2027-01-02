import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/page_result.dart';
import '../../../cart/data/models/cart.dart';
import '../../../delivery/data/models/order_tracking.dart';
import '../models/checkout.dart';
import '../models/customer_order.dart';

abstract interface class OrderRepository {
  /// Mọi mã lỗi của voucher bắt đầu bằng tiền tố này.
  static const String voucherErrorPrefix = 'VOUCHER_';

  /// Tính tiền cho giỏ hàng; voucher không dùng được thì báo lỗi.
  Future<CheckoutQuote> quote({String? addressId, String? voucherCode});

  /// Tạo đơn từ giỏ hàng rồi làm trống giỏ.
  Future<CustomerOrder> placeOrder(CheckoutRequest request);

  /// Hỏi lại kết quả thanh toán của đơn đang chờ.
  Future<CustomerOrder> checkPayment(String orderId);
  Future<CustomerOrder> retryPayment(String orderId);

  /// Tìm theo mã đơn hoặc tên nhà hàng, các đơn đặt từ [from] đến trước [to].
  Future<PageResult<CustomerOrder>> orders({
    String keyword = '',
    OrderStatus? status,
    DateTime? from,
    DateTime? to,
    int page = 0,
  });
  Future<CustomerOrder> order(String id);

  /// Null khi chưa có shipper nhận đơn.
  Future<OrderTracking?> tracking(String orderId);
  Future<CustomerOrder> cancelOrder(String id, String reason);

  /// Đưa các món của đơn cũ vào giỏ; xung đột nhà hàng như `addToCart`.
  Future<Cart> reorder(String id, {bool replaceCart = false});
}
