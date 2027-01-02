import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/enums/order_status.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/admin_order.dart';
import '../../data/repositories/admin_repository.dart';
import '../widgets/order_card.dart';
import 'order_detail_page.dart';

class OrderListPage extends StatefulWidget {
  const OrderListPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {
  bool _refundOnly = false;
  String _keyword = '';
  OrderStatus? _status;
  DateTimeRange? _range;

  late final PageLoader<AdminOrder> _loader = PageLoader(
    (page) => widget.repository.orders(
      keyword: _keyword,
      status: _refundOnly ? null : _status,
      from: _range?.start,
      to: _range?.end,
      needsRefund: _refundOnly,
      page: page,
    ),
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

  void _filter(VoidCallback change) {
    setState(change);
    _loader.loadFirst();
  }

  Future<void> _open(AdminOrder order) async {
    await openOrder(context, widget.repository, order);
    if (mounted) await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return PagedListView<AdminOrder>(
      loader: _loader,
      emptyMessage: _refundOnly
          ? 'Không có đơn nào cần hoàn tiền'
          : 'Không tìm thấy đơn hàng phù hợp',
      filters: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Tất cả đơn')),
            ButtonSegment(value: true, label: Text('Cần hoàn tiền')),
          ],
          selected: {_refundOnly},
          onSelectionChanged: (value) =>
              _filter(() => _refundOnly = value.first),
        ),
        SearchField(
          hint: 'Tìm theo mã đơn, ví dụ FH-11200',
          onChanged: (value) => _filter(() => _keyword = value),
        ),
        if (!_refundOnly)
          DropdownButtonFormField<OrderStatus?>(
            isExpanded: true,
            initialValue: _status,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.filter_list, size: 21),
            ),
            style: const TextStyle(
              fontFamily: 'BeVietnamPro',
              fontSize: 15,
              color: AppColors.text,
            ),
            items: [
              const DropdownMenuItem(child: Text('Mọi trạng thái')),
              for (final status in OrderStatus.values)
                DropdownMenuItem(value: status, child: Text(status.label)),
            ],
            onChanged: (value) => _filter(() => _status = value),
          ),
        DateRangeFilter(
          initial: 'Mọi lúc',
          presets: {
            'Mọi lúc': () => null,
            'Hôm nay': () => lastDays(1),
            '7 ngày': () => lastDays(7),
            '30 ngày': () => lastDays(30),
          },
          onChanged: (range) => _filter(() => _range = range),
        ),
      ],
      itemBuilder: (order) =>
          OrderCard(order: order, onTap: () => _open(order)),
    );
  }
}
