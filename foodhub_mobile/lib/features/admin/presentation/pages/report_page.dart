import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/report_series.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/report_parts.dart';
import '../../../../shared/widgets/stat_tile.dart';
import '../../data/models/admin_report.dart';
import '../../data/repositories/admin_repository.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  DateTimeRange _range = lastDays(7);

  late final DataLoader<AdminReport> _loader = DataLoader(
    () => widget.repository.report(
      from: _range.start,
      to: _range.end,
      group: ReportGroup.forDays(_range.duration.inDays),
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

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: _loader.load,
      children: [
        DateRangeFilter(
          initial: '7 ngày',
          presets: {
            '7 ngày': () => lastDays(7),
            '30 ngày': () => lastDays(30),
            '12 tháng': () => lastMonths(12),
          },
          onChanged: (range) {
            setState(() => _range = range!);
            _loader.load();
          },
        ),
        LoadView<AdminReport>(
          loader: _loader,
          builder: (_, report) => report.orders == 0
              ? const SizedBox(
                  width: double.infinity,
                  child: StateMessage(
                    icon: Icons.query_stats_outlined,
                    message: 'Không có đơn hàng trong khoảng thời gian này',
                  ),
                )
              : _ReportBody(report),
        ),
      ],
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody(this.report);

  final AdminReport report;

  static Widget _ranking(String title, List<RankedPartner> partners) =>
      RankingCard(
        title: title,
        rows: [
          for (final partner in partners)
            (
              partner.name,
              '${partner.orders} đơn · ${Formatters.compact(partner.revenue)}',
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final average = report.delivered == 0
        ? 0
        : report.revenue / report.delivered;
    final cancelRate = (report.cancelled * 100 / report.orders)
        .toStringAsFixed(1)
        .replaceAll('.', ',');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatGrid(
          children: [
            StatTile(
              label: 'Doanh thu',
              value: Formatters.compact(report.revenue),
              icon: Icons.payments_outlined,
              note: 'TB ${Formatters.compact(average)}/đơn',
            ),
            StatTile(
              label: 'Đơn đã giao',
              value: Formatters.number(report.delivered),
              icon: Icons.task_alt,
              note: 'Trên ${Formatters.number(report.orders)} đơn',
            ),
            StatTile(
              label: 'Tỷ lệ hủy',
              value: '$cancelRate%',
              icon: Icons.cancel_outlined,
              note: '${Formatters.number(report.cancelled)} đơn',
            ),
            StatTile(
              label: 'Khách hàng mới',
              value: Formatters.number(report.newCustomers),
              icon: Icons.person_add_outlined,
            ),
            StatTile(
              label: 'Nhà hàng có đơn',
              value: Formatters.number(report.activeRestaurants),
              icon: Icons.storefront_outlined,
            ),
          ],
        ),
        const SizedBox(height: 12),
        ReportCharts(report: report),
        const SizedBox(height: 12),
        // Báo cáo mới thì bảng quay về trang đầu.
        ReportTable(report, key: ObjectKey(report)),
        const SizedBox(height: 12),
        ResponsiveGrid(
          minItemWidth: 420,
          maxColumns: 2,
          children: [
            _ranking('Nhà hàng doanh thu cao', report.topRestaurants),
            _ranking('Shipper giao nhiều', report.topShippers),
          ],
        ),
      ],
    );
  }
}
