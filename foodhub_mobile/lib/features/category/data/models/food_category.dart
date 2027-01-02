class FoodCategory {
  const FoodCategory({
    this.id,
    required this.name,
    this.description = '',
    this.imageUrl,
    this.displayOrder = 0,
    this.isActive = true,
  });

  /// Null khi danh mục chưa được lưu.
  final String? id;
  final String name;
  final String description;
  final String? imageUrl;
  final int displayOrder;
  final bool isActive;

  FoodCategory withId(String id) => FoodCategory(
    id: id,
    name: name,
    description: description,
    imageUrl: imageUrl,
    displayOrder: displayOrder,
    isActive: isActive,
  );
}
