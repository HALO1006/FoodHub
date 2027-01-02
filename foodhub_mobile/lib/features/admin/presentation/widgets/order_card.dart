import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../data/models/admin_order.dart';
import 'status_badge.dart';

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.onTap});

  final AdminOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.code,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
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
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              orderBadge(order.status),
              if (order.needsRefund) const StatusBadge.needsRefund(),
            ],
          ),
          const SizedBox(height: 4),
          IconLine(Icons.storefront_outlined, order.restaurantName),
          IconLine(Icons.person_outline, order.customerName),
          IconLine(
            Icons.schedule,
            '${Formatters.dateTime(order.placedAt)} · ${order.paymentMethod.label}',
          ),
        ],
      ),
    );
  }
}
