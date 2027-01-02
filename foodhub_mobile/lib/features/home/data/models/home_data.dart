import '../../../category/data/models/food_category.dart';
import '../../../product/data/models/product.dart';
import '../../../restaurant/data/models/restaurant.dart';
import '../../../voucher/data/models/voucher.dart';

class HomeData {
  const HomeData({
    required this.promotions,
    required this.categories,
    required this.featured,
    required this.suggested,
  });

  /// Các voucher đang chạy, hiện ở banner.
  final List<Voucher> promotions;
  final List<FoodCategory> categories;
  final List<Restaurant> featured;
  final List<Product> suggested;
}
