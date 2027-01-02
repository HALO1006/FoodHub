import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../../category/presentation/widgets/food_icon.dart';
import '../../data/models/product.dart';

/// Giá đang bán, kèm giá gốc gạch ngang khi có ưu đãi.
class ProductPrice extends StatelessWidget {
  const ProductPrice({super.key, required this.product, this.fontSize = 16});

  final Product product;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          Formatters.money(product.price),
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
        if (product.salePrice != null)
          Text(
            Formatters.money(product.basePrice),
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              decoration: TextDecoration.lineThrough,
            ),
          ),
      ],
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.showRestaurant = false,
  });

  final Product product;
  final VoidCallback onTap;

  /// Hiện tên nhà hàng thay cho mô tả, dùng ngoài trang nhà hàng.
  final bool showRestaurant;

  @override
  Widget build(BuildContext context) {
    final detail = showRestaurant
        ? product.restaurantName ?? ''
        : product.description;
    return AppCard(
      onTap: product.isAvailable ? onTap : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: 84,
            child: PhotoView(
              photo: product.photo,
              icon: foodIcon(product.name),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 4),
                ProductPrice(product: product),
                if (!product.isAvailable) ...[
                  const SizedBox(height: 4),
                  const AppBadge('Hết món', BadgeTone.neutral),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
