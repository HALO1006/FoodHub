import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/order_lines.dart';
import '../../data/models/admin_order.dart';
import '../../data/repositories/admin_repository.dart';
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
                orderBadge(order.status),
                if (order.needsRefund) const StatusBadge.needsRefund(),
              ],
            ),
          ),
        ),
        if (detail.cancelReason != null)
          ErrorMessage('Lý do: ${detail.cancelReason}'),
        SectionCard(
          title: 'Món đã đặt',
          child: OrderLines(
            items: detail.items,
            subtotalAmount: detail.subtotalAmount,
            deliveryFee: detail.deliveryFee,
            discountAmount: detail.discountAmount,
            totalAmount: order.totalAmount,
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
