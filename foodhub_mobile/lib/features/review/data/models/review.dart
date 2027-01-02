class Review {
  const Review({
    required this.id,
    required this.customerName,
    required this.rating,
    required this.createdAt,
    this.comment = '',
    this.reply,
  });

  final String id;
  final String customerName;

  /// Từ 1 đến 5.
  final int rating;
  final String comment;

  /// Phản hồi của nhà hàng.
  final String? reply;
  final DateTime createdAt;
}
