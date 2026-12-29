import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/admin_report.dart';
import '../../data/repositories/admin_repository.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../widgets/report_chart.dart';
import '../../../../shared/widgets/stat_tile.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  DateTimeRange _range = lastDays(7);

  /// Khoảng càng dài thì mỗi cột gộp càng nhiều ngày để biểu đồ vẫn đọc được.
  ReportGroup get _group => switch (_range.duration.inDays) {
    <= 62 => ReportGroup.day,
    <= 1100 => ReportGroup.month,
    _ => ReportGroup.year,
  };

  late final DataLoader<AdminReport> _loader = DataLoader(
    () => widget.repository.report(
      from: _range.start,
      to: _range.end,
      group: _group,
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
        _ReportTable(report, key: ObjectKey(report)),
        const SizedBox(height: 12),
        ResponsiveGrid(
          minItemWidth: 420,
          maxColumns: 2,
          children: [
            _Ranking('Nhà hàng doanh thu cao', report.topRestaurants),
            _Ranking('Shipper giao nhiều', report.topShippers),
          ],
        ),
      ],
    );
  }
}

class _ReportTable extends StatefulWidget {
  const _ReportTable(this.report, {super.key});

  final AdminReport report;

  @override
  State<_ReportTable> createState() => _ReportTableState();
}

class _ReportTableState extends State<_ReportTable> {
  static const int _pageSize = 10;

  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final rows = report.points.reversed.toList();
    const numeric = TextAlign.right;
    TableRow row(List<String> cells, {bool isHeader = false}) => TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      children: [
        for (final (i, cell) in cells.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
            child: Text(
              cell,
              textAlign: i == 0 ? TextAlign.left : numeric,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isHeader ? FontWeight.w600 : FontWeight.w400,
                color: isHeader ? AppColors.textSecondary : AppColors.text,
              ),
            ),
          ),
      ],
    );
    return SectionCard(
      title: 'Bảng số liệu',
      child: Column(
        children: [
          Table(
            columnWidths: const {
              0: FlexColumnWidth(2.4),
              4: FlexColumnWidth(2.2),
            },
            defaultColumnWidth: const FlexColumnWidth(1.1),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              row(const [
                'Thời gian',
                'Đơn',
                'Giao',
                'Hủy',
                'Doanh thu',
              ], isHeader: true),
              for (final point in rows.skip(_page * _pageSize).take(_pageSize))
                row([
                  reportPeriodLabel(report.group, point.start),
                  Formatters.number(point.orders),
                  Formatters.number(point.delivered),
                  Formatters.number(point.cancelled),
                  Formatters.money(point.revenue),
                ]),
            ],
          ),
          if (rows.length > _pageSize)
            PageControls(
              page: _page,
              size: _pageSize,
              total: rows.length,
              onChanged: (page) => setState(() => _page = page),
            ),
        ],
      ),
    );
  }
}

class _Ranking extends StatelessWidget {
  const _Ranking(this.title, this.partners);

  final String title;
  final List<RankedPartner> partners;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: title,
      child: partners.isEmpty
          ? const Text(
              'Chưa có dữ liệu',
              style: TextStyle(color: AppColors.textSecondary),
            )
          : Column(
              children: [
                for (final (i, partner) in partners.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 26,
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            partner.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${partner.orders} đơn · ${Formatters.compact(partner.revenue)}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
