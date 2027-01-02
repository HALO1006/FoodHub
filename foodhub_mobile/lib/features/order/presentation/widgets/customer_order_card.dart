import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../data/models/customer_order.dart';

class CustomerOrderCard extends StatelessWidget {
  const CustomerOrderCard({
    super.key,
    required this.order,
    required this.onTap,
    required this.actions,
  });

  final CustomerOrder order;
  final VoidCallback onTap;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            order.restaurantName,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: orderBadge(order.status),
          ),
          IconLine(
            Icons.receipt_long_outlined,
            '${order.code} · ${Formatters.dateTime(order.placedAt)}',
          ),
          const SizedBox(height: 8),
          for (final item in order.items)
            Text('${item.quantity}x ${item.name}'),
          const SizedBox(height: 6),
          Text(
            Formatters.money(order.totalAmount),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            ActionRow(children: actions),
          ],
        ],
      ),
    );
  }
}
