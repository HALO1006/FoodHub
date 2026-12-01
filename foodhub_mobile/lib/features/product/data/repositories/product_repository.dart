import '../../../../core/network/api_client.dart';
import '../models/product_options.dart';

class ProductRepository {
  const ProductRepository(this._api);

  final ApiClient _api;

  Future<List<ProductOptionGroup>> optionGroups(String productId) async {
    final data = await _api.get('/products/$productId');
    return [
      for (final item in data['optionGroups'] as List)
        ProductOptionGroup.fromJson(item as Map<String, dynamic>),
    ];
  }
}
