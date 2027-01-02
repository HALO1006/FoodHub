import '../../../../shared/enums/application_status.dart';
import '../../../../shared/models/photo.dart';

/// Phần chủ quán tự điền: khi đăng ký và khi sửa thông tin nhà hàng.
class RestaurantInfo {
  const RestaurantInfo({
    required this.name,
    required this.description,
    required this.phone,
    required this.addressLine,
    required this.ward,
    required this.district,
    required this.city,
    required this.openTime,
    required this.closeTime,
    this.logo,
    this.cover,
  });

  final String name;
  final String description;
  final String phone;
  final String addressLine;
  final String ward;
  final String district;
  final String city;

  /// Dạng "HH:mm".
  final String openTime;
  final String closeTime;
  final Photo? logo;
  final Photo? cover;

  String get fullAddress => [
    addressLine,
    ward,
    district,
    city,
  ].where((part) => part.isNotEmpty).join(', ');
}

class RestaurantProfile {
  const RestaurantProfile({
    required this.status,
    this.info,
    this.rejectReason,
    this.ratingAvg = 0,
    this.ratingCount = 0,
  });

  final ApplicationStatus status;

  /// Null khi chưa gửi hồ sơ.
  final RestaurantInfo? info;
  final String? rejectReason;
  final double ratingAvg;
  final int ratingCount;
}
