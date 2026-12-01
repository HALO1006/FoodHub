import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../data/models/restaurant.dart';

/// Thông tin nhanh của quán, dùng đến khi có trang chi tiết nhà hàng.
Future<void> showRestaurantSheet(BuildContext context, Restaurant restaurant) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              restaurant.name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            _Line(
              restaurant.acceptingOrders
                  ? Icons.check_circle_outline
                  : Icons.do_not_disturb_on_outlined,
              restaurant.acceptingOrders ? 'Đang nhận đơn' : 'Đang đóng cửa',
            ),
            if (restaurant.ratingCount > 0)
              _Line(
                Icons.star,
                '${restaurant.rating.toStringAsFixed(1)} (${restaurant.ratingCount} đánh giá)',
              ),
            if (restaurant.hours != null)
              _Line(Icons.schedule, restaurant.hours!),
            _Line(Icons.place_outlined, restaurant.address),
            if (restaurant.description?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text(restaurant.description!),
            ],
          ],
        ),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
