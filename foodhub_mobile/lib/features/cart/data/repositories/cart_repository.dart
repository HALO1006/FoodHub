import '../models/cart.dart';

abstract interface class CartRepository {
  /// Mã lỗi khi giỏ đang có món của nhà hàng khác.
  static const String conflictCode = 'CART_RESTAURANT_CONFLICT';

  Future<Cart> cart();

  /// [replaceCart] là true khi khách đồng ý bỏ giỏ của nhà hàng cũ.
  Future<Cart> addToCart(CartItemRequest request, {bool replaceCart = false});

  /// Bỏ [quantity] hoặc [note] để giữ nguyên; ghi chú trống là xóa ghi chú.
  Future<Cart> updateCartItem(String id, {int? quantity, String? note});
  Future<Cart> removeCartItem(String id);
}
