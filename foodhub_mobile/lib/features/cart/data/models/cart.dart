class Cart {
  const Cart({
    required this.restaurantId,
    required this.itemCount,
    required this.subtotal,
  });

  factory Cart.fromJson(Map<String, dynamic> json) => Cart(
    restaurantId: json['restaurantId'] as String?,
    itemCount: json['itemCount'] as int,
    subtotal: json['subtotal'] as num,
  );

  /// Null khi giỏ trống.
  final String? restaurantId;
  final int itemCount;
  final num subtotal;
}
