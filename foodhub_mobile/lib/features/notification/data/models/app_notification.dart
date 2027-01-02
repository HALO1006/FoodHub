class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.orderId,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;

  /// Có khi thông báo nói về một đơn hàng.
  final String? orderId;

  AppNotification asRead() => AppNotification(
    id: id,
    title: title,
    body: body,
    createdAt: createdAt,
    isRead: true,
    orderId: orderId,
  );
}
