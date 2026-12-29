enum UserStatus {
  active('ACTIVE'),
  inactive('INACTIVE'),
  banned('BANNED');

  const UserStatus(this.code);

  final String code;

  static UserStatus fromCode(Object? code) => values.firstWhere(
    (value) => value.code == code,
    orElse: () => inactive,
  );
}

class Customer {
  const Customer({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.status,
    required this.createdAt,
    required this.orderCount,
    required this.totalSpent,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final UserStatus status;
  final DateTime createdAt;
  final int orderCount;
  final int totalSpent;

  Customer copyWith({UserStatus? status}) => Customer(
    id: id,
    fullName: fullName,
    email: email,
    phone: phone,
    status: status ?? this.status,
    createdAt: createdAt,
    orderCount: orderCount,
    totalSpent: totalSpent,
  );
}

/// Shipper chờ duyệt có trạng thái [UserStatus.inactive].
class Shipper {
  const Shipper({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.status,
    required this.createdAt,
    required this.area,
    required this.identityNumber,
    required this.licenseNumber,
    required this.vehicleName,
    required this.vehicleColor,
    required this.licensePlate,
    required this.deliveryCount,
    required this.ratingAvg,
    this.statusReason,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final UserStatus status;
  final DateTime createdAt;
  final String area;
  final String identityNumber;
  final String licenseNumber;
  final String vehicleName;
  final String vehicleColor;
  final String licensePlate;
  final int deliveryCount;
  final double ratingAvg;

  /// Lý do bị từ chối hoặc bị khóa.
  final String? statusReason;

  bool get isPending => status == UserStatus.inactive;

  Shipper withStatus(UserStatus status, [String? reason]) => Shipper(
    id: id,
    fullName: fullName,
    email: email,
    phone: phone,
    status: status,
    createdAt: createdAt,
    area: area,
    identityNumber: identityNumber,
    licenseNumber: licenseNumber,
    vehicleName: vehicleName,
    vehicleColor: vehicleColor,
    licensePlate: licensePlate,
    deliveryCount: deliveryCount,
    ratingAvg: ratingAvg,
    statusReason: reason,
  );
}
