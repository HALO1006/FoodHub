enum RestaurantStatus {
  pending('PENDING'),
  approved('APPROVED'),

  /// Bị từ chối khi duyệt hoặc bị khóa sau đó.
  suspended('SUSPENDED'),
  closed('CLOSED');

  const RestaurantStatus(this.code);

  final String code;
}

class AdminRestaurant {
  const AdminRestaurant({
    required this.id,
    required this.name,
    required this.description,
    required this.phone,
    required this.address,
    required this.openTime,
    required this.closeTime,
    required this.ownerName,
    required this.ownerEmail,
    required this.ownerPhone,
    required this.status,
    required this.ratingAvg,
    required this.ratingCount,
    required this.createdAt,
    this.statusReason,
  });

  final String id;
  final String name;
  final String description;
  final String phone;
  final String address;
  final String openTime;
  final String closeTime;
  final String ownerName;
  final String ownerEmail;
  final String ownerPhone;
  final RestaurantStatus status;
  final double ratingAvg;
  final int ratingCount;
  final DateTime createdAt;

  /// Lý do bị từ chối hoặc bị khóa.
  final String? statusReason;

  bool get isPending => status == RestaurantStatus.pending;

  AdminRestaurant withStatus(RestaurantStatus status, [String? reason]) =>
      AdminRestaurant(
        id: id,
        name: name,
        description: description,
        phone: phone,
        address: address,
        openTime: openTime,
        closeTime: closeTime,
        ownerName: ownerName,
        ownerEmail: ownerEmail,
        ownerPhone: ownerPhone,
        status: status,
        ratingAvg: ratingAvg,
        ratingCount: ratingCount,
        createdAt: createdAt,
        statusReason: reason,
      );
}
