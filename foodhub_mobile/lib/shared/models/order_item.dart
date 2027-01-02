class OrderItem {
  const OrderItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.options = const [],
    this.note,
  });

  final String name;
  final int quantity;

  /// Đã gồm giá phụ thu của các tùy chọn.
  final int unitPrice;
  final List<String> options;

  /// Lời dặn của khách cho riêng món này.
  final String? note;

  int get lineTotal => quantity * unitPrice;
}
