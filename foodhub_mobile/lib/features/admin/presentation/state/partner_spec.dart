import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../data/models/admin_restaurant.dart';
import '../../data/models/admin_user.dart';
import '../../../../shared/models/page_result.dart';
import '../../data/repositories/admin_repository.dart';
import '../widgets/status_badge.dart';

/// Những điểm khác nhau giữa nhà hàng và shipper; màn danh sách, duyệt hồ sơ và
/// chi tiết dùng chung cho cả hai. [T] là đối tác, [S] là kiểu trạng thái.
abstract class PartnerSpec<T extends Object, S> {
  const PartnerSpec(this.repository);

  final AdminRepository repository;

  /// Tên gọi giữa câu, ví dụ "nhà hàng".
  String get noun;
  String get detailTitle;
  String get searchHint;
  IconData get icon;
  S get pendingStatus;
  Map<S?, String> get statusFilters;

  Future<PageResult<T>> fetch(String keyword, S? status, int page);

  String nameOf(T item);
  bool isPending(T item);
  bool isActive(T item);

  /// Đã bị từ chối hoặc bị khóa, có thể mở lại.
  bool isLocked(T item);
  String? reasonOf(T item);
  Widget badgeOf(T item);

  Future<T> approve(T item);
  Future<T> reject(T item, String reason);
  Future<T> lock(T item, String reason);
  Future<T> unlock(T item);

  /// Các dòng tóm tắt trên thẻ danh sách.
  List<(IconData, String)> summaryOf(T item);

  /// Các khối của màn chi tiết: tiêu đề và các dòng thông tin.
  Map<String, Map<String, String?>> sectionsOf(T item);
}

String _rating(double average, String count) => average == 0
    ? 'Chưa có đánh giá'
    : '${average.toStringAsFixed(1).replaceAll('.', ',')} ★ · $count';

class RestaurantSpec extends PartnerSpec<AdminRestaurant, RestaurantStatus> {
  const RestaurantSpec(super.repository);

  @override
  String get noun => 'nhà hàng';
  @override
  String get detailTitle => 'Chi tiết nhà hàng';
  @override
  String get searchHint => 'Tìm tên quán, chủ sở hữu, địa chỉ';
  @override
  IconData get icon => Icons.storefront_outlined;
  @override
  RestaurantStatus get pendingStatus => RestaurantStatus.pending;
  @override
  Map<RestaurantStatus?, String> get statusFilters => {
    null: 'Tất cả',
    for (final status in RestaurantStatus.values)
      status: restaurantStatusLabel(status),
  };

  @override
  Future<PageResult<AdminRestaurant>> fetch(
    String keyword,
    RestaurantStatus? status,
    int page,
  ) => repository.restaurants(keyword: keyword, status: status, page: page);

  @override
  String nameOf(AdminRestaurant item) => item.name;
  @override
  bool isPending(AdminRestaurant item) => item.isPending;
  @override
  bool isActive(AdminRestaurant item) =>
      item.status == RestaurantStatus.approved;
  @override
  bool isLocked(AdminRestaurant item) =>
      item.status == RestaurantStatus.suspended;
  @override
  String? reasonOf(AdminRestaurant item) => item.statusReason;
  @override
  Widget badgeOf(AdminRestaurant item) => StatusBadge.restaurant(item.status);

  @override
  Future<AdminRestaurant> approve(AdminRestaurant item) =>
      repository.approveRestaurant(item.id);
  @override
  Future<AdminRestaurant> reject(AdminRestaurant item, String reason) =>
      repository.rejectRestaurant(item.id, reason);
  @override
  Future<AdminRestaurant> lock(AdminRestaurant item, String reason) =>
      repository.lockRestaurant(item.id, reason);
  @override
  Future<AdminRestaurant> unlock(AdminRestaurant item) =>
      repository.unlockRestaurant(item.id);

  @override
  List<(IconData, String)> summaryOf(AdminRestaurant item) => [
    (Icons.person_outline, 'Chủ quán: ${item.ownerName}'),
    (Icons.place_outlined, item.address),
    item.isPending
        ? (Icons.schedule, 'Đăng ký ${Formatters.dateTime(item.createdAt)}')
        : (
            Icons.star_outline,
            _rating(item.ratingAvg, '${item.ratingCount} lượt'),
          ),
  ];

  @override
  Map<String, Map<String, String?>> sectionsOf(AdminRestaurant item) => {
    'Thông tin nhà hàng': {
      'Giới thiệu': item.description,
      'Điện thoại': item.phone,
      'Địa chỉ': item.address,
      'Giờ mở cửa': item.openTime == item.closeTime
          ? 'Cả ngày'
          : '${item.openTime} – ${item.closeTime}',
      'Đánh giá': _rating(item.ratingAvg, '${item.ratingCount} lượt'),
      'Ngày đăng ký': Formatters.dateTime(item.createdAt),
    },
    'Chủ sở hữu': {
      'Họ tên': item.ownerName,
      'Email': item.ownerEmail,
      'Điện thoại': item.ownerPhone,
    },
  };
}

class ShipperSpec extends PartnerSpec<Shipper, UserStatus> {
  const ShipperSpec(super.repository);

  @override
  String get noun => 'shipper';
  @override
  String get detailTitle => 'Hồ sơ shipper';
  @override
  String get searchHint => 'Tìm tên, số điện thoại, biển số xe';
  @override
  IconData get icon => Icons.two_wheeler_outlined;
  @override
  UserStatus get pendingStatus => UserStatus.inactive;
  @override
  Map<UserStatus?, String> get statusFilters => {
    null: 'Tất cả',
    for (final status in UserStatus.values) status: shipperStatusLabel(status),
  };

  @override
  Future<PageResult<Shipper>> fetch(
    String keyword,
    UserStatus? status,
    int page,
  ) => repository.shippers(keyword: keyword, status: status, page: page);

  @override
  String nameOf(Shipper item) => item.fullName;
  @override
  bool isPending(Shipper item) => item.isPending;
  @override
  bool isActive(Shipper item) => item.status == UserStatus.active;
  @override
  bool isLocked(Shipper item) => item.status == UserStatus.banned;
  @override
  String? reasonOf(Shipper item) => item.statusReason;
  @override
  Widget badgeOf(Shipper item) => StatusBadge.shipper(item.status);

  @override
  Future<Shipper> approve(Shipper item) => repository.approveShipper(item.id);
  @override
  Future<Shipper> reject(Shipper item, String reason) =>
      repository.rejectShipper(item.id, reason);
  @override
  Future<Shipper> lock(Shipper item, String reason) =>
      repository.lockShipper(item.id, reason);
  @override
  Future<Shipper> unlock(Shipper item) => repository.unlockShipper(item.id);

  @override
  List<(IconData, String)> summaryOf(Shipper item) => [
    (Icons.phone_outlined, item.phone),
    (Icons.two_wheeler_outlined, '${item.vehicleName} · ${item.licensePlate}'),
    item.isPending
        ? (Icons.schedule, 'Đăng ký ${Formatters.dateTime(item.createdAt)}')
        : (
            Icons.star_outline,
            _rating(item.ratingAvg, '${item.deliveryCount} đơn đã giao'),
          ),
  ];

  @override
  Map<String, Map<String, String?>> sectionsOf(Shipper item) => {
    'Hồ sơ cá nhân': {
      'Email': item.email,
      'Điện thoại': item.phone,
      'Số CCCD': item.identityNumber,
      'Khu vực': item.area,
      'Ngày đăng ký': Formatters.dateTime(item.createdAt),
    },
    'Thông tin xe': {
      'Loại xe': item.vehicleName,
      'Màu xe': item.vehicleColor,
      'Biển số': item.licensePlate,
      'Giấy phép lái xe': item.licenseNumber,
    },
    'Hoạt động': {
      'Đơn đã giao': Formatters.number(item.deliveryCount),
      'Đánh giá': _rating(item.ratingAvg, '${item.deliveryCount} đơn'),
    },
  };
}
