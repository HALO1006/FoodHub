import '../../../../shared/models/photo.dart';

class CartItem {
  const CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    this.options = const [],
    this.note,
    this.photo,
    this.isAvailable = true,
  });

  final String id;
  final String productId;
  final String name;

  /// Đã gồm giá phụ thu của size và topping.
  final int unitPrice;
  final int quantity;
  final List<String> options;
  final String? note;
  final Photo? photo;

  /// False khi món vừa hết; phải xóa khỏi giỏ mới đặt hàng được.
  final bool isAvailable;

  int get lineTotal => unitPrice * quantity;
}

/// Giỏ hàng chỉ chứa món của một nhà hàng.
class Cart {
  const Cart({this.restaurantId, this.restaurantName, this.items = const []});

  final String? restaurantId;
  final String? restaurantName;
  final List<CartItem> items;

  bool get isEmpty => items.isEmpty;
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  int get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);
}

class CartItemRequest {
  const CartItemRequest({
    required this.productId,
    required this.quantity,
    this.optionIds = const {},
    this.note,
  });

  final String productId;
  final int quantity;
  final Set<String> optionIds;
  final String? note;
}
