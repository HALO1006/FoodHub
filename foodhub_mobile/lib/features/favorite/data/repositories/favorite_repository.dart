import '../../../../shared/models/page_result.dart';
import '../../../restaurant/data/models/restaurant.dart';

abstract interface class FavoriteRepository {
  Future<PageResult<Restaurant>> favorites({int page = 0});
  Future<void> setFavorite(String restaurantId, {required bool isFavorite});
}
