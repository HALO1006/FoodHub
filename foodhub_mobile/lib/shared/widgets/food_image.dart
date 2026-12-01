import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Ảnh món từ mạng; hiện biểu tượng khi chưa có ảnh hoặc tải lỗi.
class FoodImage extends StatelessWidget {
  const FoodImage(this.url, {super.key, this.width, this.height});

  final String? url;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      child: const Icon(Icons.ramen_dining, size: 34, color: AppColors.primary),
    );
    if (url == null || url!.isEmpty) return placeholder;
    return Image.network(
      url!,
      width: width,
      height: height,
      fit: BoxFit.cover,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
