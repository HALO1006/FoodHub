import '../../../../shared/models/photo.dart';
import '../../../product/data/models/product.dart';

/// Nhà hàng dưới góc nhìn của khách.
class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.address,
    required this.openTime,
    required this.closeTime,
    required this.isOpen,
    required this.ratingAvg,
    required this.ratingCount,
    this.description = '',
    this.phone,
    this.cover,
    this.distanceKm,
    this.isFavorite = false,
  });

  final String id;
  final String name;
  final String description;
  final String address;
  final String? phone;
  final Photo? cover;

  /// Dạng "HH:mm".
  final String openTime;
  final String closeTime;

  /// Đang nhận đơn hay không.
  final bool isOpen;
  final double ratingAvg;
  final int ratingCount;

  /// Null khi chưa biết vị trí của khách.
  final double? distanceKm;
  final bool isFavorite;

  Restaurant copyWith({bool? isFavorite}) => Restaurant(
    id: id,
    name: name,
    description: description,
    address: address,
    phone: phone,
    cover: cover,
    openTime: openTime,
    closeTime: closeTime,
    isOpen: isOpen,
    ratingAvg: ratingAvg,
    ratingCount: ratingCount,
    distanceKm: distanceKm,
    isFavorite: isFavorite ?? this.isFavorite,
  );
}

class RestaurantDetail {
  const RestaurantDetail({required this.restaurant, required this.menu});

  final Restaurant restaurant;
  final List<Product> menu;
}
