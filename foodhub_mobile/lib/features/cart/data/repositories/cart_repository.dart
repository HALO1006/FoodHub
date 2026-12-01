import '../../../../core/network/api_client.dart';
import '../models/cart.dart';

class CartRepository {
  const CartRepository(this._api);

  /// Mã lỗi khi giỏ đang có món của nhà hàng khác.
  static const String restaurantConflict = 'CART_RESTAURANT_CONFLICT';

  final ApiClient _api;

  Future<Cart> load() async => Cart.fromJson(await _api.get('/cart'));

  Future<Cart> addItem(
    String productId, {
    Set<String> optionIds = const {},
    bool replaceCart = false,
  }) async => Cart.fromJson(
    await _api.post(
      '/cart/items',
      body: {
        'productId': productId,
        'quantity': 1,
        'optionIds': optionIds.toList(),
        'replaceCart': replaceCart,
      },
    ),
  );
}
