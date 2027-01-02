import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../../category/presentation/widgets/food_icon.dart';
import '../../data/models/cart.dart';
import 'quantity_stepper.dart';

class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.item,
    required this.isBusy,
    required this.onQuantityChanged,
    required this.onEditNote,
    required this.onRemove,
  });

  final CartItem item;
  final bool isBusy;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onEditNote;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    const secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox.square(
                dimension: 64,
                child: PhotoView(photo: item.photo, icon: foodIcon(item.name)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (item.options.isNotEmpty)
                      Text(item.options.join(', '), style: secondary),
                    if (item.note != null)
                      Text('Ghi chú: ${item.note}', style: secondary),
                    const SizedBox(height: 4),
                    Text(
                      Formatters.money(item.lineTotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    if (!item.isAvailable)
                      const AppBadge('Hết món, hãy xóa', BadgeTone.bad),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              QuantityStepper(
                value: item.quantity,
                onChanged: isBusy ? null : onQuantityChanged,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Sửa ghi chú ${item.name}',
                    icon: const Icon(Icons.edit_note),
                    onPressed: isBusy ? null : onEditNote,
                  ),
                  IconButton(
                    tooltip: 'Xóa ${item.name}',
                    icon: const Icon(Icons.delete_outline),
                    color: AppColors.error,
                    onPressed: isBusy ? null : onRemove,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
