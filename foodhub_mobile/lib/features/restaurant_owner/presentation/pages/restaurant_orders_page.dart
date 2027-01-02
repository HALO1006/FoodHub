import 'package:material_ui/material_ui.dart';

import '../../../../shared/enums/order_status.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/restaurant_order.dart';
import '../../data/repositories/restaurant_owner_repository.dart';
import '../widgets/order_actions.dart';
import '../widgets/restaurant_order_card.dart';
import 'restaurant_order_detail_page.dart';

/// Tab "Đơn hàng", mở sẵn ở các đơn chờ xác nhận.
class RestaurantOrdersPage extends StatefulWidget {
  const RestaurantOrdersPage({super.key, required this.repository});

  final RestaurantOwnerRepository repository;

  @override
  State<RestaurantOrdersPage> createState() => _RestaurantOrdersPageState();
}

class _RestaurantOrdersPageState extends State<RestaurantOrdersPage>
    with ActionRunner, OrderActions {
  String _keyword = '';
  OrderStatus? _status = OrderStatus.pending;
  DateTimeRange? _range;
  late final _orders = PageLoader<RestaurantOrder>(
    (page) => widget.repository.orders(
      keyword: _keyword,
      status: _status,
      from: _range?.start,
      to: _range?.end,
      page: page,
    ),
  )..load();

  @override
  RestaurantOwnerRepository get orderRepository => widget.repository;

  @override
  Future<void> reloadOrders() => _orders.load();

  @override
  void dispose() {
    _orders.dispose();
    super.dispose();
  }

  void _filter(VoidCallback change) {
    setState(change);
    _orders.loadFirst();
  }

  Future<void> _open(RestaurantOrder order) async {
    await openRestaurantOrder(context, widget.repository, order);
    if (mounted) await _orders.load();
  }

  @override
  Widget build(BuildContext context) {
    return PagedListView<RestaurantOrder>(
      loader: _orders,
      emptyMessage: 'Không có đơn nào phù hợp',
      filters: [
        FilterChips<OrderStatus?>(
          isScrollable: true,
          options: {
            for (final status in OrderStatus.values) status: status.label,
            null: 'Tất cả',
          },
          selected: _status,
          onSelected: (status) => _filter(() => _status = status),
        ),
        SearchField(
          hint: 'Tìm mã đơn hoặc tên khách',
          onChanged: (value) => _filter(() => _keyword = value),
        ),
        DateRangeFilter(
          initial: 'Mọi lúc',
          presets: {
            'Mọi lúc': () => null,
            'Hôm nay': () => lastDays(1),
            '7 ngày': () => lastDays(7),
          },
          onChanged: (range) => _filter(() => _range = range),
        ),
      ],
      itemBuilder: (order) => RestaurantOrderCard(
        key: ValueKey(order.id),
        order: order,
        onTap: () => _open(order),
        actions: orderButtons(order),
      ),
    );
  }
}
