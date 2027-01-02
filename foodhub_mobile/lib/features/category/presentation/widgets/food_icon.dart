import 'package:material_ui/material_ui.dart';

/// Biểu tượng thay cho ảnh, đoán theo tên món hoặc danh mục.
IconData foodIcon(String name) {
  final text = name.toLowerCase();
  bool has(List<String> words) => words.any(text.contains);
  if (has(['burger'])) return Icons.lunch_dining;
  if (has(['bánh mì'])) return Icons.bakery_dining;
  if (has(['cơm'])) return Icons.rice_bowl;
  if (has(['trà', 'cà phê', 'uống'])) return Icons.local_cafe;
  if (has(['khoai', 'nem', 'ăn vặt', 'bánh tráng'])) return Icons.fastfood;
  if (has(['phở', 'bún', 'lẩu', 'món nước'])) return Icons.ramen_dining;
  return Icons.restaurant;
}
