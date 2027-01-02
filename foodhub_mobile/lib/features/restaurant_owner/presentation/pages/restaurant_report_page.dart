import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/report_series.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/report_parts.dart';
import '../../../../shared/widgets/stat_tile.dart';
import '../../data/models/restaurant_stats.dart';
import '../../data/repositories/restaurant_owner_repository.dart';

/// Tab "Báo cáo". Doanh thu không gồm phí giao hàng.
class RestaurantReportPage extends StatefulWidget {
  const RestaurantReportPage({super.key, required this.repository});

  final RestaurantOwnerRepository repository;

  @override
  State<RestaurantReportPage> createState() => _RestaurantReportPageState();
}

class _RestaurantReportPageState extends State<RestaurantReportPage> {
  DateTimeRange _range = lastDays(7);
  late final _report = DataLoader<RestaurantReport>(
    () => widget.repository.report(
      from: _range.start,
      to: _range.end,
      group: ReportGroup.forDays(_range.duration.inDays),
    ),
  )..load();

  @override
  void dispose() {
    _report.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: _report.load,
      children: [
        DateRangeFilter(
          initial: '7 ngày',
          presets: {
            'Hôm nay': () => lastDays(1),
            '7 ngày': () => lastDays(7),
            '30 ngày': () => lastDays(30),
            '12 tháng': () => lastMonths(12),
          },
          onChanged: (range) {
            setState(() => _range = range!);
            _report.load();
          },
        ),
        LoadView<RestaurantReport>(
          loader: _report,
          builder: (context, report) => report.orders == 0
              ? const SizedBox(
                  width: double.infinity,
                  child: StateMessage(
                    icon: Icons.query_stats_outlined,
                    message: 'Không có đơn hàng trong khoảng thời gian này',
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    ResponsiveGrid(
                      minItemWidth: 145,
                      children: [
                        StatTile(
                          label: 'Doanh thu',
                          value: Formatters.compact(report.revenue),
                          icon: Icons.payments_outlined,
                          note: 'không gồm phí giao',
                        ),
                        StatTile(
                          label: 'Đơn đã giao',
                          value: Formatters.number(report.delivered),
                          icon: Icons.task_alt,
                          note: 'trên ${Formatters.number(report.orders)} đơn',
                        ),
                        StatTile(
                          label: 'Hủy, từ chối',
                          value: Formatters.number(report.cancelled),
                          icon: Icons.cancel_outlined,
                          note: 'đơn',
                        ),
                      ],
                    ),
                    ReportCharts(report: report),
                    RankingCard(
                      title: 'Món bán chạy',
                      rows: [
                        for (final product in report.topProducts)
                          (
                            product.name,
                            '${Formatters.number(product.quantity)} phần · ${Formatters.compact(product.revenue)}',
                          ),
                      ],
                    ),
                    // Báo cáo mới thì bảng quay về trang đầu.
                    ReportTable(report, key: ObjectKey(report)),
                  ],
                ),
        ),
      ],
    );
  }
}
