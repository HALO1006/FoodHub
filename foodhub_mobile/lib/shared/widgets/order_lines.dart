import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/formatters.dart';
import '../models/order_item.dart';

/// Các món của một đơn và phần tính tiền.
class OrderLines extends StatelessWidget {
  const OrderLines({
    super.key,
    required this.items,
    required this.subtotalAmount,
    required this.deliveryFee,
    required this.discountAmount,
    required this.totalAmount,
  });

  final List<OrderItem> items;
  final int subtotalAmount;
  final int deliveryFee;
  final int discountAmount;
  final int totalAmount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final item in items) _ItemRow(item),
        const Divider(color: AppColors.divider),
        AmountRows(
          subtotalAmount: subtotalAmount,
          deliveryFee: deliveryFee,
          discountAmount: discountAmount,
          totalAmount: totalAmount,
        ),
      ],
    );
  }
}

/// Tạm tính, phí giao, giảm giá và tổng cộng.
class AmountRows extends StatelessWidget {
  const AmountRows({
    super.key,
    required this.subtotalAmount,
    required this.deliveryFee,
    required this.discountAmount,
    required this.totalAmount,
  });

  final int subtotalAmount;
  final int deliveryFee;
  final int discountAmount;
  final int totalAmount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _AmountRow('Tạm tính', subtotalAmount),
        _AmountRow('Phí giao hàng', deliveryFee),
        if (discountAmount > 0) _AmountRow('Giảm giá', -discountAmount),
        _AmountRow('Tổng cộng', totalAmount, isTotal: true),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow(this.item);

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${item.quantity}x',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name),
                if (item.options.isNotEmpty)
                  Text(
                    item.options.join(', '),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (item.note != null)
                  Text(
                    'Ghi chú: ${item.note}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onAmber,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(Formatters.money(item.lineTotal)),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow(this.label, this.amount, {this.isTotal = false});

  final String label;
  final int amount;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: isTotal ? 16 : 14,
      fontWeight: isTotal ? FontWeight.w700 : FontWeight.w400,
      color: isTotal ? AppColors.text : AppColors.textSecondary,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 8),
          Text(Formatters.money(amount), style: style),
        ],
      ),
    );
  }
}
