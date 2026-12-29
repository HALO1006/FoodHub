import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../data/models/admin_order.dart';
import '../../data/repositories/admin_repository.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../widgets/status_badge.dart';

Future<void> openOrder(
  BuildContext context,
  AdminRepository repository,
  AdminOrder order,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => OrderDetailPage(repository: repository, order: order),
  ),
);

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({
    super.key,
    required this.repository,
    required this.order,
  });

  final AdminRepository repository;
  final AdminOrder order;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> with ActionRunner {
  late final DataLoader<AdminOrderDetail> _loader = DataLoader(
    () => widget.repository.order(widget.order.id),
  );

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _markRefunded(AdminOrder order) async {
    final confirmed = await confirmAction(
      context,
      title: 'Đánh dấu đã hoàn tiền?',
      message:
          'Chỉ xác nhận khi bạn đã chuyển trả ${Formatters.money(order.totalAmount)} '
          'cho ${order.customerName} qua ${order.paymentMethod.label}.',
      confirmLabel: 'Đã hoàn tiền',
    );
    if (!confirmed) return;
    final updated = await perform(
      () => widget.repository.markRefunded(order.id),
      success: 'Đã cập nhật đơn ${order.code}',
    );
    if (updated != null) await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _loader,
      builder: (context, _) {
        final order = _loader.data?.summary;
        return DetailScaffold(
          title: 'Đơn ${widget.order.code}',
          body: LoadView<AdminOrderDetail>(
            loader: _loader,
            builder: (_, detail) => _OrderSections(detail),
          ),
          actions: [
            if (order != null && order.needsRefund)
              AppButton(
                label: 'Đánh dấu đã hoàn tiền',
                isPrimary: true,
                onPressed: isBusy ? null : () => _markRefunded(order),
              ),
          ],
        );
      },
    );
  }
}

class _OrderSections extends StatelessWidget {
  const _OrderSections(this.detail);

  final AdminOrderDetail detail;

  @override
  Widget build(BuildContext context) {
    final order = detail.summary;
    return DetailBody(
      children: [
        AppCard(
          child: CardHeading(
            icon: Icons.receipt_long_outlined,
            title: order.restaurantName,
            badge: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                StatusBadge.order(order.status),
                if (order.needsRefund) const StatusBadge.needsRefund(),
              ],
            ),
          ),
        ),
        if (detail.cancelReason != null)
          ErrorMessage('Lý do: ${detail.cancelReason}'),
        SectionCard(
          title: 'Món đã đặt',
          child: Column(
            children: [
              for (final item in detail.items) _ItemRow(item),
              const Divider(color: AppColors.divider),
              _AmountRow('Tạm tính', detail.subtotalAmount),
              _AmountRow('Phí giao hàng', detail.deliveryFee),
              if (detail.discountAmount > 0)
                _AmountRow('Giảm giá', -detail.discountAmount),
              _AmountRow('Tổng cộng', order.totalAmount, isTotal: true),
            ],
          ),
        ),
        SectionCard(
          title: 'Thanh toán',
          child: InfoRows({
            'Phương thức': order.paymentMethod.label,
            'Trạng thái': order.paymentStatus.label,
          }),
        ),
        SectionCard(
          title: 'Giao đến',
          child: InfoRows({
            'Người nhận': detail.recipientName,
            'Điện thoại': detail.recipientPhone,
            'Địa chỉ': detail.deliveryAddress,
            'Ghi chú': detail.customerNote,
            'Shipper': detail.shipperName ?? 'Chưa có shipper',
          }),
        ),
        SectionCard(
          title: 'Lịch sử xử lý',
          child: Column(
            children: [
              for (final (i, entry) in detail.history.indexed)
                _HistoryRow(entry, isLatest: i == detail.history.length - 1),
            ],
          ),
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow(this.item);

  final AdminOrderItem item;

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
              ],
            ),
          ),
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
          Text(Formatters.money(amount), style: style),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow(this.entry, {required this.isLatest});

  final OrderHistoryEntry entry;
  final bool isLatest;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            isLatest ? Icons.radio_button_checked : Icons.check_circle,
            size: 18,
            color: isLatest ? AppColors.primary : AppColors.hint,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.status.label,
              style: TextStyle(
                fontWeight: isLatest ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            Formatters.dateTime(entry.changedAt),
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
