import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/order_status.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/order_lines.dart';
import '../../../../shared/widgets/phone_call.dart';
import '../../../../shared/widgets/progress_steps.dart';
import '../../../../shared/widgets/route_map.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../customer/presentation/widgets/cart_actions.dart';
import '../../../delivery/data/models/order_tracking.dart';
import '../../data/models/customer_order.dart';
import '../widgets/customer_order_actions.dart';

typedef _OrderData = ({CustomerOrder order, OrderTracking? tracking});

/// Chi tiết đơn, tiến trình giao hàng và vị trí shipper.
class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.store, required this.id});

  final CustomerStore store;
  final String id;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage>
    with ActionRunner, CartActions, CustomerOrderActions {
  late final _data = DataLoader<_OrderData>(_fetch)..load();

  @override
  CustomerStore get store => widget.store;

  @override
  Future<void> reloadOrders() => _data.load();

  @override
  void dispose() {
    _data.dispose();
    super.dispose();
  }

  Future<_OrderData> _fetch() async => (
    order: await store.repository.order(widget.id),
    tracking: await store.repository.tracking(widget.id),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _data,
      builder: (context, _) {
        final order = _data.data?.order;
        return DetailScaffold(
          title: order == null ? 'Chi tiết đơn' : 'Đơn ${order.code}',
          body: PageBody(
            onRefresh: _data.load,
            children: [
              LoadView<_OrderData>(loader: _data, builder: _buildContent),
            ],
          ),
          // Chờ tải xong để không bấm nhầm theo trạng thái cũ.
          actions: order == null || _data.isLoading || _data.error != null
              ? const []
              : orderButtons(order),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, _OrderData data) {
    final (:order, :tracking) = data;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: DetailScaffold.maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            AppCard(
              child: CardHeading(
                icon: Icons.storefront,
                title: order.restaurantName,
                badge: orderBadge(order.status),
              ),
            ),
            if (order.cancelReason != null)
              ErrorMessage('Lý do: ${order.cancelReason}'),
            if (tracking?.route case final route?)
              SectionCard(
                title: 'Shipper còn khoảng ${route.duration.inMinutes} phút',
                child: SizedBox(
                  height: 220,
                  child: RouteMap(route: route, shipperLabel: 'Shipper'),
                ),
              ),
            if (!order.status.isClosedUnfulfilled)
              SectionCard(
                title: 'Tiến trình',
                child: ProgressSteps(
                  labels: const [
                    'Chờ nhà hàng xác nhận',
                    'Nhà hàng đã xác nhận',
                    'Đang chuẩn bị món',
                    'Chờ shipper lấy món',
                    'Đang giao đến bạn',
                    'Đã giao',
                  ],
                  current: switch (order.status) {
                    OrderStatus.confirmed => 1,
                    OrderStatus.preparing => 2,
                    OrderStatus.readyForPickup => 3,
                    OrderStatus.pickedUp || OrderStatus.delivering => 4,
                    OrderStatus.delivered => 6,
                    _ => 0,
                  },
                ),
              ),
            if (tracking != null)
              SectionCard(
                title: 'Shipper',
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${tracking.shipperName}\n${tracking.shipperPhone}',
                      ),
                    ),
                    if (!order.isFinished)
                      IconButton.filledTonal(
                        tooltip: 'Gọi shipper',
                        icon: const Icon(Icons.phone),
                        onPressed: () =>
                            callPhone(context, tracking.shipperPhone),
                      ),
                  ],
                ),
              ),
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
              title: 'Giao hàng và thanh toán',
              child: InfoRows({
                'Người nhận': order.recipientName,
                'Điện thoại': order.recipientPhone,
                'Địa chỉ': order.deliveryAddress,
                'Ghi chú': order.customerNote,
                'Đặt lúc': Formatters.dateTime(order.placedAt),
                'Phương thức': order.paymentMethod.label,
                'Thanh toán': order.paymentStatus.label,
              }),
            ),
          ],
        ),
      ),
    );
  }
}
