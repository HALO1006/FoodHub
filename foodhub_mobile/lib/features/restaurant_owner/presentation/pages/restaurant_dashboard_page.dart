import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/stat_tile.dart';
import '../../data/models/restaurant_order.dart';
import '../../data/models/restaurant_stats.dart';
import '../../data/repositories/restaurant_owner_repository.dart';
import '../widgets/order_actions.dart';
import '../widgets/restaurant_order_card.dart';
import 'restaurant_order_detail_page.dart';

/// Tab "Tổng quan": nút mở cửa, số liệu hôm nay và các đơn chờ xác nhận.
class RestaurantDashboardPage extends StatefulWidget {
  const RestaurantDashboardPage({
    super.key,
    required this.repository,
    required this.onOpenOrders,
    required this.onOpenReport,
  });

  final RestaurantOwnerRepository repository;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenReport;

  @override
  State<RestaurantDashboardPage> createState() =>
      _RestaurantDashboardPageState();
}

class _RestaurantDashboardPageState extends State<RestaurantDashboardPage>
    with ActionRunner, OrderActions {
  late final _dashboard = DataLoader<RestaurantDashboard>(
    widget.repository.dashboard,
  )..load();

  @override
  RestaurantOwnerRepository get orderRepository => widget.repository;

  @override
  Future<void> reloadOrders() => _dashboard.load();

  @override
  void dispose() {
    _dashboard.dispose();
    super.dispose();
  }

  Future<void> _setOpen(bool isOpen) async {
    final saved = await perform(
      () => widget.repository.setOpen(isOpen: isOpen),
      success: isOpen ? 'Nhà hàng đã mở cửa' : 'Nhà hàng đã tạm đóng cửa',
    );
    if (saved != null && mounted) await _dashboard.load();
  }

  Future<void> _openOrder(RestaurantOrder order) async {
    await openRestaurantOrder(context, widget.repository, order);
    if (mounted) await _dashboard.load();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: _dashboard.load,
      children: [
        LoadView<RestaurantDashboard>(
          loader: _dashboard,
          builder: (context, data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    data.isOpen
                        ? const AppBadge('Đang mở cửa', BadgeTone.good)
                        : const AppBadge('Tạm đóng cửa', BadgeTone.neutral),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Mở cửa nhận đơn',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        data.isOpen
                            ? 'Khách đang đặt món được'
                            : 'Bật để khách đặt món được',
                      ),
                      value: data.isOpen,
                      onChanged: isBusy ? null : _setOpen,
                    ),
                  ],
                ),
              ),
              ResponsiveGrid(
                minItemWidth: 145,
                maxColumns: 4,
                children: [
                  StatTile(
                    label: 'Chờ xác nhận',
                    value: '${data.pending}',
                    icon: Icons.notifications_active_outlined,
                    note: 'đơn',
                    onTap: widget.onOpenOrders,
                  ),
                  StatTile(
                    label: 'Đang làm',
                    value: '${data.preparing}',
                    icon: Icons.soup_kitchen_outlined,
                    note: 'đơn đang chuẩn bị',
                    onTap: widget.onOpenOrders,
                  ),
                  StatTile(
                    label: 'Hoàn thành',
                    value: '${data.completedToday}',
                    icon: Icons.task_alt,
                    note: 'đơn hôm nay',
                    onTap: widget.onOpenReport,
                  ),
                  StatTile(
                    label: 'Doanh thu',
                    value: Formatters.money(data.revenueToday),
                    icon: Icons.payments_outlined,
                    note: 'hôm nay',
                    onTap: widget.onOpenReport,
                  ),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Đơn mới',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  TextButton(
                    onPressed: widget.onOpenOrders,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                    ),
                    child: const Text('Xem tất cả'),
                  ),
                ],
              ),
              if (data.newOrders.isEmpty)
                const StateMessage(
                  icon: Icons.inbox_outlined,
                  message: 'Không có đơn nào chờ xác nhận',
                )
              else
                ResponsiveGrid(
                  children: [
                    for (final order in data.newOrders)
                      RestaurantOrderCard(
                        key: ValueKey(order.id),
                        order: order,
                        onTap: () => _openOrder(order),
                        actions: orderButtons(order),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
