class ProductOption {
  const ProductOption({
    required this.id,
    required this.name,
    required this.extraPrice,
    required this.available,
  });

  factory ProductOption.fromJson(Map<String, dynamic> json) => ProductOption(
    id: json['id'] as String,
    name: json['name'] as String,
    extraPrice: json['extraPrice'] as num,
    available: json['isAvailable'] as bool,
  );

  final String id;
  final String name;
  final num extraPrice;
  final bool available;
}

class ProductOptionGroup {
  const ProductOptionGroup({
    required this.name,
    required this.required,
    required this.minSelect,
    required this.maxSelect,
    required this.options,
  });

  factory ProductOptionGroup.fromJson(Map<String, dynamic> json) =>
      ProductOptionGroup(
        name: json['name'] as String,
        required: json['isRequired'] as bool,
        minSelect: json['minSelect'] as int,
        maxSelect: json['maxSelect'] as int,
        options: [
          for (final item in json['options'] as List)
            ProductOption.fromJson(item as Map<String, dynamic>),
        ],
      );

  final String name;
  final bool required;
  final int minSelect;
  final int maxSelect;
  final List<ProductOption> options;

  /// Cùng quy tắc với máy chủ: nhóm không bắt buộc có thể bỏ qua hoàn toàn.
  bool accepts(int count) {
    if (count == 0 && !required) return true;
    final least = required && minSelect < 1 ? 1 : minSelect;
    return count >= least && count <= maxSelect;
  }

  String get rule {
    if (required) {
      return maxSelect == 1
          ? 'Bắt buộc, chọn 1'
          : 'Bắt buộc, tối đa $maxSelect';
    }
    return 'Tùy chọn, tối đa $maxSelect';
  }
}
