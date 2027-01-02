import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/formatters.dart';
import '../models/report_series.dart';
import 'app_parts.dart';
import 'load_view.dart';
import 'time_bar_chart.dart';

String reportPeriodLabel(ReportGroup group, DateTime start) => switch (group) {
  ReportGroup.day => Formatters.date(start),
  ReportGroup.month => 'Tháng ${Formatters.monthYear(start)}',
  ReportGroup.year => 'Năm ${start.year}',
};

/// Doanh thu và số đơn, mỗi số liệu một biểu đồ vì khác đơn vị.
class ReportCharts extends StatelessWidget {
  const ReportCharts({super.key, required this.report});

  final ReportSeries report;

  String _axisLabel(DateTime start) => switch (report.group) {
    ReportGroup.day => Formatters.dayMonth(start),
    ReportGroup.month => 'T${start.month}',
    ReportGroup.year => '${start.year}',
  };

  List<ChartBar> _barsOf(int Function(ReportPoint point) valueOf) => [
    for (final point in report.points)
      ChartBar(
        axisLabel: _axisLabel(point.start),
        title: reportPeriodLabel(report.group, point.start),
        value: valueOf(point),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return ResponsiveGrid(
      minItemWidth: 420,
      maxColumns: 2,
      children: [
        SectionCard(
          title: 'Doanh thu',
          trailing: _Total(Formatters.money(report.revenue)),
          child: TimeBarChart(
            color: AppColors.primary,
            formatValue: Formatters.money,
            bars: _barsOf((point) => point.revenue),
          ),
        ),
        SectionCard(
          title: 'Số đơn',
          trailing: _Total('${Formatters.number(report.orders)} đơn'),
          child: TimeBarChart(
            color: AppColors.primaryDark,
            formatValue: (value) => '${Formatters.number(value)} đơn',
            bars: _barsOf((point) => point.orders),
          ),
        ),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    ),
  );
}

/// Bảng số liệu của [ReportCharts], mới nhất ở trên.
class ReportTable extends StatefulWidget {
  const ReportTable(this.report, {super.key});

  final ReportSeries report;

  @override
  State<ReportTable> createState() => _ReportTableState();
}

class _ReportTableState extends State<ReportTable> {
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

/// Bảng xếp hạng.
class RankingCard extends StatelessWidget {
  const RankingCard({super.key, required this.title, required this.rows});

  final String title;

  /// Tên và số liệu, từ cao xuống thấp.
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: title,
      child: rows.isEmpty
          ? const Text(
              'Chưa có dữ liệu',
              style: TextStyle(color: AppColors.textSecondary),
            )
          : Column(
              children: [
                for (final (i, (name, value)) in rows.indexed)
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
                          child: Wrap(
                            spacing: 8,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(name),
                              Text(
                                value,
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
                  ),
              ],
            ),
    );
  }
}
