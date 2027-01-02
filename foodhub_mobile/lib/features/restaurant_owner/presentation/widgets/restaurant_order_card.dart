import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../data/models/restaurant_order.dart';

class RestaurantOrderCard extends StatelessWidget {
  const RestaurantOrderCard({
    super.key,
    required this.order,
    required this.onTap,
    required this.actions,
  });

  final RestaurantOrder order;
  final VoidCallback onTap;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                order.code,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
              orderBadge(order.status),
            ],
          ),
          const SizedBox(height: 4),
          IconLine(Icons.person_outline, order.customerName),
          IconLine(Icons.schedule, Formatters.dateTime(order.placedAt)),
          const SizedBox(height: 10),
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text('${item.quantity}x ${item.name}'),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                order.paymentMethod.label,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              Text(
                Formatters.money(order.totalAmount),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            ActionRow(children: actions),
          ],
        ],
      ),
    );
  }
}
