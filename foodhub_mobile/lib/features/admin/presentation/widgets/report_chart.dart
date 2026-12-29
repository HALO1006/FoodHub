import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/time_bar_chart.dart';
import '../../data/models/admin_report.dart';
import '../../../../shared/widgets/app_parts.dart';

String reportPeriodLabel(ReportGroup group, DateTime start) => switch (group) {
  ReportGroup.day => Formatters.date(start),
  ReportGroup.month => 'Tháng ${Formatters.monthYear(start)}',
  ReportGroup.year => 'Năm ${start.year}',
};

/// Doanh thu và số đơn, mỗi số liệu một biểu đồ vì khác đơn vị.
class ReportCharts extends StatelessWidget {
  const ReportCharts({super.key, required this.report});

  final AdminReport report;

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
