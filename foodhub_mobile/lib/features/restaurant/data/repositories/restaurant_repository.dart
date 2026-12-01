import '../../../../core/network/api_client.dart';
import '../models/restaurant.dart';

class RestaurantRepository {
  const RestaurantRepository(this._api);

  final ApiClient _api;

  Future<Restaurant> find(String id) async =>
      Restaurant.fromJson(await _api.get('/restaurants/$id'));
}
