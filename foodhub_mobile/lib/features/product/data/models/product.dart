import '../../../../shared/models/photo.dart';

/// Một lựa chọn trong nhóm, ví dụ "Size L" hoặc "Trân châu".
class ProductOption {
  const ProductOption({
    this.id,
    required this.name,
    this.extraPrice = 0,
    this.isAvailable = true,
  });

  /// Null khi chưa được lưu. Giữ nguyên khi sửa để giỏ hàng của khách không mất tùy chọn.
  final String? id;
  final String name;
  final int extraPrice;
  final bool isAvailable;
}

/// Nhóm tùy chọn của món, ví dụ "Size" hoặc "Topping".
class OptionGroup {
  const OptionGroup({
    this.id,
    required this.name,
    this.isRequired = false,
    this.minSelect = 0,
    this.maxSelect = 1,
    required this.options,
  });

  final String? id;
  final String name;
  final bool isRequired;
  final int minSelect;
  final int maxSelect;
  final List<ProductOption> options;

  /// Quy tắc chọn, ví dụ "Bắt buộc · chọn 1".
  String get rule {
    final range = minSelect == maxSelect
        ? 'chọn $maxSelect'
        : minSelect == 0
        ? 'chọn tối đa $maxSelect'
        : 'chọn $minSelect–$maxSelect';
    return '${isRequired ? 'Bắt buộc' : 'Không bắt buộc'} · $range';
  }
}

class Product {
  const Product({
    this.id,
    this.restaurantId,
    this.restaurantName,
    required this.name,
    this.description = '',
    this.categoryId,
    this.categoryName,
    required this.basePrice,
    this.salePrice,
    this.isAvailable = true,
    this.isFeatured = false,
    this.preparationMinutes = 15,
    this.soldCount = 0,
    this.photo,
    this.optionGroups = const [],
  });

  /// Null khi món chưa được lưu.
  final String? id;

  /// Có khi khách xem món từ nhiều nhà hàng.
  final String? restaurantId;
  final String? restaurantName;
  final String name;
  final String description;
  final String? categoryId;
  final String? categoryName;
  final int basePrice;

  /// Giá đang bán khi có ưu đãi, không lớn hơn [basePrice].
  final int? salePrice;
  final bool isAvailable;
  final bool isFeatured;
  final int preparationMinutes;
  final int soldCount;
  final Photo? photo;

  /// Danh sách món có thể không kèm phần này; lấy đầy đủ khi mở chi tiết.
  final List<OptionGroup> optionGroups;

  int get price => salePrice ?? basePrice;

  Product copyWith({String? id, String? categoryName, bool? isAvailable}) =>
      Product(
        id: id ?? this.id,
        restaurantId: restaurantId,
        restaurantName: restaurantName,
        name: name,
        description: description,
        categoryId: categoryId,
        categoryName: categoryName ?? this.categoryName,
        basePrice: basePrice,
        salePrice: salePrice,
        isAvailable: isAvailable ?? this.isAvailable,
        isFeatured: isFeatured,
        preparationMinutes: preparationMinutes,
        soldCount: soldCount,
        photo: photo,
        optionGroups: optionGroups,
      );
}
