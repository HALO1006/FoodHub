import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/order_lines.dart';
import '../../data/models/restaurant_order.dart';
import '../../data/repositories/restaurant_owner_repository.dart';
import '../widgets/order_actions.dart';

Future<void> openRestaurantOrder(
  BuildContext context,
  RestaurantOwnerRepository repository,
  RestaurantOrder order,
) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) =>
        RestaurantOrderDetailPage(repository: repository, order: order),
  ),
);

class RestaurantOrderDetailPage extends StatefulWidget {
  const RestaurantOrderDetailPage({
    super.key,
    required this.repository,
    required this.order,
  });

  final RestaurantOwnerRepository repository;
  final RestaurantOrder order;

  @override
  State<RestaurantOrderDetailPage> createState() =>
      _RestaurantOrderDetailPageState();
}

class _RestaurantOrderDetailPageState extends State<RestaurantOrderDetailPage>
    with ActionRunner, OrderActions {
  late final _order = DataLoader<RestaurantOrder>(
    () => widget.repository.order(widget.order.id),
  )..load();

  @override
  RestaurantOwnerRepository get orderRepository => widget.repository;

  @override
  Future<void> reloadOrders() => _order.load();

  @override
  void dispose() {
    _order.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _order,
      builder: (context, _) {
        final order = _order.data;
        return DetailScaffold(
          title: 'Đơn ${widget.order.code}',
          body: PageBody(
            onRefresh: _order.load,
            children: [
              LoadView<RestaurantOrder>(loader: _order, builder: _buildContent),
            ],
          ),
          // Chờ tải xong để không bấm nhầm theo trạng thái cũ.
          actions: order == null || _order.isLoading || _order.error != null
              ? const []
              : orderButtons(order),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, RestaurantOrder order) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: DetailScaffold.maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            AppCard(
              child: CardHeading(
                icon: Icons.receipt_long_outlined,
                title: Formatters.dateTime(order.placedAt),
                badge: orderBadge(order.status),
              ),
            ),
            if (order.cancelReason != null)
              ErrorMessage('Lý do: ${order.cancelReason}'),
            SectionCard(
              title: 'Món đã đặt',
              child: OrderLines(
                items: order.items,
                subtotalAmount: order.subtotalAmount,
                deliveryFee: order.deliveryFee,
                discountAmount: order.discountAmount,
                totalAmount: order.totalAmount,
              ),
            ),
            SectionCard(
              title: 'Khách hàng',
              child: InfoRows({
                'Tên': order.customerName,
                'Điện thoại': order.customerPhone,
                'Giao đến': order.deliveryAddress,
                'Ghi chú': order.customerNote,
              }),
            ),
            SectionCard(
              title: 'Thanh toán',
              child: InfoRows({
                'Phương thức': order.paymentMethod.label,
                'Trạng thái': order.paymentStatus.label,
              }),
            ),
          ],
        ),
      ),
    );
  }
}
