import 'dart:typed_data';

enum ApplicationStatus {
  /// Chưa gửi hồ sơ.
  none,
  pending,
  approved,
  rejected;

  static ApplicationStatus fromCode(Object? code) => switch (code) {
    'PENDING' => pending,
    'APPROVED' => approved,
    'REJECTED' => rejected,
    _ => none,
  };
}

enum VehicleType {
  motorbike('MOTORBIKE', 'Xe máy'),
  electric('ELECTRIC', 'Xe máy điện');

  const VehicleType(this.code, this.label);

  final String code;
  final String label;

  static VehicleType fromCode(Object? code) =>
      code == electric.code ? electric : motorbike;
}

/// Phần shipper tự điền: khi đăng ký và khi sửa hồ sơ.
class ShipperInfo {
  const ShipperInfo({
    required this.fullName,
    required this.phone,
    required this.identityNumber,
    required this.area,
    required this.vehicleType,
    required this.vehicleName,
    required this.vehicleColor,
    required this.licensePlate,
    required this.licenseNumber,
    this.avatarUrl,
    this.avatarBytes,
  });

  final String fullName;
  final String phone;
  final String identityNumber;
  final String area;
  final VehicleType vehicleType;
  final String vehicleName;
  final String vehicleColor;
  final String licensePlate;
  final String licenseNumber;
  final String? avatarUrl;

  /// Ảnh vừa chọn từ máy, chưa có [avatarUrl].
  final Uint8List? avatarBytes;
}

class ShipperProfile {
  const ShipperProfile({
    required this.status,
    this.info,
    this.rejectReason,
    this.deliveryCount = 0,
    this.ratingAvg = 0,
  });

  final ApplicationStatus status;

  /// Null khi chưa gửi hồ sơ.
  final ShipperInfo? info;
  final String? rejectReason;
  final int deliveryCount;

  /// 0 khi chưa có đánh giá.
  final double ratingAvg;
}
