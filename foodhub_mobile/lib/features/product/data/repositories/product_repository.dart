import '../models/product.dart';

abstract interface class ProductRepository {
  /// Món kèm các nhóm size, topping.
  Future<Product> product(String id);
}
