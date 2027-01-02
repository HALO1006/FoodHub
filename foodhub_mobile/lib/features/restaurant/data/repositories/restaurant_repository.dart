import '../../../../shared/models/page_result.dart';
import '../../../category/data/models/food_category.dart';
import '../models/restaurant.dart';

abstract interface class RestaurantRepository {
  Future<List<FoodCategory>> categories();

  /// Tìm theo tên nhà hàng hoặc tên món.
  Future<PageResult<Restaurant>> restaurants({
    String keyword = '',
    String? categoryId,
    double? minRating,
    double? maxDistanceKm,
    int page = 0,
  });
  Future<RestaurantDetail> restaurant(String id);
}
