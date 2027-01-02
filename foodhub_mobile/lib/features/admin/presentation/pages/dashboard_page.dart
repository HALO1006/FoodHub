import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/report_series.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/report_parts.dart';
import '../../../../shared/widgets/stat_tile.dart';
import '../../data/models/admin_order.dart';
import '../../data/models/admin_report.dart';
import '../../data/models/admin_restaurant.dart';
import '../../data/repositories/admin_repository.dart';
import '../state/admin_section.dart';
import '../state/partner_spec.dart';
import '../widgets/status_badge.dart';
import 'order_detail_page.dart';
import 'partner_detail_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.repository,
    required this.onOpenSection,
  });

  final AdminRepository repository;

  /// `pending` mở thẳng danh sách hồ sơ chờ duyệt.
  final void Function(AdminSection section, {bool pending}) onOpenSection;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  ReportGroup _group = ReportGroup.day;

  late final DataLoader<DashboardSummary> _summary = DataLoader(
    widget.repository.dashboard,
  );
  late final DataLoader<AdminReport> _report = DataLoader(() {
    final range = switch (_group) {
      ReportGroup.day => lastDays(7),
      ReportGroup.month => lastMonths(12),
      ReportGroup.year => lastMonths(DateTime.now().month + 48),
    };
    return widget.repository.report(
      from: range.start,
      to: range.end,
      group: _group,
    );
  });

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => Future.wait([_summary.load(), _report.load()]);

  @override
  void dispose() {
    _summary.dispose();
    _report.dispose();
    super.dispose();
  }

  Future<void> _openOrder(AdminOrder order) async {
    await openOrder(context, widget.repository, order);
    if (mounted) await _summary.load();
  }

  Future<void> _openRestaurant(AdminRestaurant restaurant) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartnerDetailPage<AdminRestaurant>(
          spec: RestaurantSpec(widget.repository),
          item: restaurant,
        ),
      ),
    );
    if (mounted) await _summary.load();
  }

  Widget _buildSummary(BuildContext context, DashboardSummary data) {
    void open(AdminSection section) => widget.onOpenSection(section);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.pendingRestaurants + data.pendingShippers > 0) ...[
          _PendingCard(data: data, onOpenSection: widget.onOpenSection),
          const SizedBox(height: 12),
        ],
        StatGrid(
          children: [
            StatTile(
              label: 'Doanh thu',
              value: Formatters.compact(data.revenue),
              icon: Icons.payments_outlined,
              note: 'Hôm nay ${Formatters.compact(data.revenueToday)}',
              onTap: () => open(AdminSection.reports),
            ),
            StatTile(
              label: 'Đơn hàng',
              value: Formatters.number(data.orders),
              icon: Icons.receipt_long_outlined,
              note: 'Hôm nay ${Formatters.number(data.ordersToday)}',
              onTap: () => open(AdminSection.orders),
            ),
            StatTile(
              label: 'Khách hàng',
              value: Formatters.number(data.customers),
              icon: Icons.people_outline,
              note: 'Tài khoản đã đăng ký',
              onTap: () => open(AdminSection.customers),
            ),
            StatTile(
              label: 'Nhà hàng',
              value: Formatters.number(data.restaurants),
              icon: Icons.storefront_outlined,
              note: '${data.pendingRestaurants} chờ duyệt',
              onTap: () => open(AdminSection.restaurants),
            ),
            StatTile(
              label: 'Shipper',
              value: Formatters.number(data.shippers),
              icon: Icons.two_wheeler_outlined,
              note: '${data.pendingShippers} chờ duyệt',
              onTap: () => open(AdminSection.shippers),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ResponsiveGrid(
          minItemWidth: 420,
          maxColumns: 2,
          children: [
            SectionCard(
              title: 'Đơn hàng gần đây',
              trailing: TextButton(
                onPressed: () => open(AdminSection.orders),
                child: const Text('Xem tất cả'),
              ),
              child: data.recentOrders.isEmpty
                  ? const _NoRows('Chưa có đơn hàng nào')
                  : Column(
                      children: [
                        for (final order in data.recentOrders)
                          _SummaryRow(
                            title: order.code,
                            subtitle:
                                '${order.restaurantName} · ${Formatters.money(order.totalAmount)}',
                            badge: orderBadge(order.status),
                            onTap: () => _openOrder(order),
                          ),
                      ],
                    ),
            ),
            SectionCard(
              title: 'Nhà hàng mới đăng ký',
              trailing: TextButton(
                onPressed: () => open(AdminSection.restaurants),
                child: const Text('Xem tất cả'),
              ),
              child: data.newRestaurants.isEmpty
                  ? const _NoRows('Chưa có nhà hàng nào')
                  : Column(
                      children: [
                        for (final restaurant in data.newRestaurants)
                          _SummaryRow(
                            title: restaurant.name,
                            subtitle: Formatters.dateTime(restaurant.createdAt),
                            badge: StatusBadge.restaurant(restaurant.status),
                            onTap: () => _openRestaurant(restaurant),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: _load,
      children: [
        LoadView<DashboardSummary>(loader: _summary, builder: _buildSummary),
        SegmentedButton<ReportGroup>(
          showSelectedIcon: false,
          segments: [
            for (final group in ReportGroup.values)
              ButtonSegment(value: group, label: Text(group.label)),
          ],
          selected: {_group},
          onSelectionChanged: (value) {
            setState(() => _group = value.first);
            _report.load();
          },
        ),
        LoadView<AdminReport>(
          loader: _report,
          builder: (_, report) => ReportCharts(report: report),
        ),
      ],
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.data, required this.onOpenSection});

  final DashboardSummary data;
  final void Function(AdminSection section, {bool pending}) onOpenSection;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Hồ sơ chờ duyệt',
      trailing: const Icon(
        Icons.pending_actions_outlined,
        color: AppColors.primaryDark,
      ),
      child: ActionRow(
        children: [
          AppButton(
            label: '${data.pendingRestaurants} nhà hàng',
            onPressed: () =>
                onOpenSection(AdminSection.restaurants, pending: true),
          ),
          AppButton(
            label: '${data.pendingShippers} shipper',
            onPressed: () =>
                onOpenSection(AdminSection.shippers, pending: true),
          ),
        ],
      ),
    );
  }
}

class _NoRows extends StatelessWidget {
  const _NoRows(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Text(
      message,
      style: const TextStyle(color: AppColors.textSecondary),
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Widget badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            badge,
          ],
        ),
      ),
    );
  }
}
