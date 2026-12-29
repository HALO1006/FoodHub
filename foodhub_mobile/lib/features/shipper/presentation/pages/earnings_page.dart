import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/time_bar_chart.dart';
import '../../data/models/delivery.dart';
import '../../data/models/shipper_stats.dart';
import '../../data/repositories/shipper_repository.dart';
import '../widgets/delivery_card.dart';
import 'delivery_detail_page.dart';

/// Tab "Thu nhập": tổng hợp theo kỳ và lịch sử giao hàng.
class EarningsPage extends StatefulWidget {
  const EarningsPage({super.key, required this.repository});

  final ShipperRepository repository;

  @override
  State<EarningsPage> createState() => _EarningsPageState();
}

class _EarningsPageState extends State<EarningsPage> {
  bool _showHistory = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SegmentedButton<bool>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Tổng hợp')),
              ButtonSegment(value: true, label: Text('Lịch sử')),
            ],
            selected: {_showHistory},
            onSelectionChanged: (value) =>
                setState(() => _showHistory = value.first),
          ),
        ),
        Expanded(
          child: _showHistory
              ? _HistoryView(repository: widget.repository)
              : _SummaryView(repository: widget.repository),
        ),
      ],
    );
  }
}

String _periodTitle(EarningsPeriod period, DateTime start) => switch (period) {
  EarningsPeriod.day => Formatters.date(start),
  EarningsPeriod.week =>
    'Tuần ${Formatters.dayMonth(start)} – ${Formatters.dayMonth(DateTime(start.year, start.month, start.day + 6))}',
  EarningsPeriod.month => 'Tháng ${Formatters.monthYear(start)}',
};

class _SummaryView extends StatefulWidget {
  const _SummaryView({required this.repository});

  final ShipperRepository repository;

  @override
  State<_SummaryView> createState() => _SummaryViewState();
}

class _SummaryViewState extends State<_SummaryView> {
  EarningsPeriod _period = EarningsPeriod.day;
  late final _report = DataLoader<EarningsReport>(
    () => widget.repository.earnings(_period),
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
        FilterChips<EarningsPeriod>(
          options: {
            for (final period in EarningsPeriod.values) period: period.label,
          },
          selected: _period,
          onSelected: (period) {
            setState(() => _period = period);
            _report.load();
          },
        ),
        LoadView<EarningsReport>(
          loader: _report,
          builder: (context, report) => report.isEmpty
              ? const SizedBox(
                  width: double.infinity,
                  child: StateMessage(
                    icon: Icons.account_balance_wallet_outlined,
                    message: 'Chưa có thu nhập trong thời gian này',
                  ),
                )
              : _Report(report: report),
        ),
      ],
    );
  }
}

class _Report extends StatelessWidget {
  const _Report({required this.report});

  final EarningsReport report;

  String _axisLabel(DateTime start) => report.period == EarningsPeriod.month
      ? 'T${start.month}'
      : Formatters.dayMonth(start);

  @override
  Widget build(BuildContext context) {
    final current = report.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.primaryDark,
            borderRadius: BorderRadius.circular(16),
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(report.period.currentLabel),
                Text(
                  Formatters.money(current.amount),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text('${current.deliveries} đơn đã giao'),
              ],
            ),
          ),
        ),
        SectionCard(
          title: 'Thu nhập theo ${report.period.label.toLowerCase()}',
          child: TimeBarChart(
            color: AppColors.primary,
            formatValue: Formatters.money,
            bars: [
              for (final point in report.points)
                ChartBar(
                  axisLabel: _axisLabel(point.start),
                  title: _periodTitle(report.period, point.start),
                  value: point.amount,
                ),
            ],
          ),
        ),
        SectionCard(
          title: 'Chi tiết',
          child: Column(
            children: [
              for (final point in report.points.reversed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_periodTitle(report.period, point.start)),
                            Text(
                              '${point.deliveries} đơn',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Formatters.money(point.amount),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HistoryView extends StatefulWidget {
  const _HistoryView({required this.repository});

  final ShipperRepository repository;

  @override
  State<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<_HistoryView> {
  DeliveryStatus? _status;
  DateTimeRange? _range = lastDays(7);
  late final _history = PageLoader<Delivery>(
    (page) => widget.repository.history(
      status: _status,
      from: _range?.start,
      to: _range?.end,
      page: page,
    ),
  )..load();

  @override
  void dispose() {
    _history.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PagedListView<Delivery>(
      loader: _history,
      emptyMessage: 'Không có đơn nào phù hợp',
      filters: [
        DateRangeFilter(
          presets: {
            'Hôm nay': () => lastDays(1),
            '7 ngày': () => lastDays(7),
            '30 ngày': () => lastDays(30),
            'Tất cả': () => null,
          },
          initial: '7 ngày',
          onChanged: (range) {
            _range = range;
            _history.loadFirst();
          },
        ),
        FilterChips<DeliveryStatus?>(
          options: {
            null: 'Mọi trạng thái',
            for (final status in const [
              DeliveryStatus.delivered,
              DeliveryStatus.cancelled,
            ])
              status: status.label,
          },
          selected: _status,
          onSelected: (status) {
            setState(() => _status = status);
            _history.loadFirst();
          },
        ),
      ],
      itemBuilder: (delivery) => DeliveryCard(
        key: ValueKey(delivery.id),
        delivery: delivery,
        onTap: () => openDelivery(context, widget.repository, delivery.id),
      ),
    );
  }
}
