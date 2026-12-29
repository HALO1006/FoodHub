import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/stat_tile.dart';
import '../../data/models/shipper_event.dart';
import '../../data/models/shipper_stats.dart';
import '../../data/repositories/shipper_repository.dart';
import '../widgets/delivery_card.dart';
import 'delivery_detail_page.dart';

/// Tab "Hoạt động": trạng thái nhận đơn, số liệu hôm nay và các đơn đang giao.
class ShipperDashboardPage extends StatefulWidget {
  const ShipperDashboardPage({
    super.key,
    required this.repository,
    required this.onFindTasks,
  });

  final ShipperRepository repository;
  final VoidCallback onFindTasks;

  @override
  State<ShipperDashboardPage> createState() => _ShipperDashboardPageState();
}

class _ShipperDashboardPageState extends State<ShipperDashboardPage>
    with ActionRunner {
  late final _dashboard = DataLoader<ShipperDashboard>(
    widget.repository.dashboard,
  )..load();
  late final StreamSubscription<ShipperEvent> _events;

  @override
  void initState() {
    super.initState();
    _events = widget.repository.events.listen((event) {
      if (event is DeliveryChanged || event is Reconnected) _dashboard.load();
    });
  }

  @override
  void dispose() {
    _events.cancel();
    _dashboard.dispose();
    super.dispose();
  }

  Future<void> _setAccepting(bool isAccepting) async {
    final saved = await perform(
      () => widget.repository.setAccepting(isAccepting: isAccepting),
      success: isAccepting ? 'Đã bật nhận đơn' : 'Đã tắt nhận đơn',
    );
    if (saved != null && mounted) await _dashboard.load();
  }

  Future<void> _openDelivery(String id) async {
    await openDelivery(context, widget.repository, id);
    if (mounted) await _dashboard.load();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: _dashboard.load,
      children: [
        LoadView<ShipperDashboard>(
          loader: _dashboard,
          builder: (context, data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AvailabilityCard(
                dashboard: data,
                onChanged: isBusy ? null : _setAccepting,
              ),
              const SizedBox(height: 12),
              StatTile(
                label: 'Thu nhập',
                value: Formatters.money(data.earnedToday),
                icon: Icons.payments_outlined,
                note: 'hôm nay',
              ),
              const SizedBox(height: 12),
              ResponsiveGrid(
                minItemWidth: 145,
                maxColumns: 2,
                children: [
                  StatTile(
                    label: 'Đang giao',
                    value: '${data.active.length}',
                    icon: Icons.two_wheeler,
                    note: 'đơn',
                  ),
                  StatTile(
                    label: 'Đã xong',
                    value: '${data.completedToday}',
                    icon: Icons.task_alt,
                    note: 'đơn hôm nay',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Đơn đang giao',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (data.active.isEmpty)
                StateMessage(
                  icon: Icons.inbox_outlined,
                  message: 'Bạn chưa có đơn nào đang giao',
                  actionLabel: 'Xem đơn có thể nhận',
                  isProminent: true,
                  onRetry: widget.onFindTasks,
                )
              else
                ResponsiveGrid(
                  children: [
                    for (final delivery in data.active)
                      DeliveryCard(
                        delivery: delivery,
                        onTap: () => _openDelivery(delivery.id),
                        action: AppButton(
                          label: 'Tiếp tục giao',
                          isPrimary: true,
                          isLarge: true,
                          onPressed: () => _openDelivery(delivery.id),
                        ),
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

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({required this.dashboard, required this.onChanged});

  final ShipperDashboard dashboard;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final availability = dashboard.availability;
    final isAccepting = dashboard.isAccepting;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Trạng thái',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              AppBadge(availability.label, switch (availability) {
                Availability.ready => BadgeTone.good,
                Availability.resting => BadgeTone.neutral,
                Availability.delivering => BadgeTone.waiting,
              }),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Sẵn sàng nhận đơn',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              isAccepting
                  ? 'Bạn đang nhận đơn mới'
                  : 'Bật để xem và nhận đơn mới',
            ),
            value: isAccepting,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
