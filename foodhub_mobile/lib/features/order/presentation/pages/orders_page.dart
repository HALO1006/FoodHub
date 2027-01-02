import 'package:material_ui/material_ui.dart';

import '../../../../shared/enums/order_status.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../customer/presentation/widgets/cart_actions.dart';
import '../../data/models/customer_order.dart';
import '../widgets/customer_order_actions.dart';
import '../widgets/customer_order_card.dart';
import 'order_detail_page.dart';

/// Tab "Đơn hàng" của khách.
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, required this.store});

  final CustomerStore store;

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage>
    with ActionRunner, CartActions, CustomerOrderActions {
  String _keyword = '';
  OrderStatus? _status;
  DateTimeRange? _range;
  late final _orders = PageLoader<CustomerOrder>(
    (page) => store.repository.orders(
      keyword: _keyword,
      status: _status,
      from: _range?.start,
      to: _range?.end,
      page: page,
    ),
  )..load();

  @override
  CustomerStore get store => widget.store;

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

  Future<void> _open(CustomerOrder order) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(store: store, id: order.id),
      ),
    );
    if (mounted) await _orders.load();
  }

  @override
  Widget build(BuildContext context) {
    return PagedListView<CustomerOrder>(
      loader: _orders,
      emptyMessage: 'Không có đơn nào phù hợp',
      filters: [
        FilterChips<OrderStatus?>(
          isScrollable: true,
          options: {
            null: 'Tất cả',
            for (final status in OrderStatus.values) status: status.label,
          },
          selected: _status,
          onSelected: (status) => _filter(() => _status = status),
        ),
        SearchField(
          hint: 'Tìm mã đơn hoặc nhà hàng',
          onChanged: (value) => _filter(() => _keyword = value),
        ),
        DateRangeFilter(
          initial: 'Mọi lúc',
          presets: {
            'Mọi lúc': () => null,
            '7 ngày': () => lastDays(7),
            '30 ngày': () => lastDays(30),
          },
          onChanged: (range) => _filter(() => _range = range),
        ),
      ],
      itemBuilder: (order) => CustomerOrderCard(
        key: ValueKey(order.id),
        order: order,
        onTap: () => _open(order),
        actions: orderButtons(order),
      ),
    );
  }
}
