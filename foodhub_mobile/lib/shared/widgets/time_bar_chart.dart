import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/formatters.dart';

class ChartBar {
  const ChartBar({
    required this.axisLabel,
    required this.title,
    required this.value,
  });

  final String axisLabel;

  /// Dòng đầu của chú thích khi chạm vào cột.
  final String title;
  final int value;
}

/// Biểu đồ cột theo thời gian cho một số liệu.
class TimeBarChart extends StatelessWidget {
  const TimeBarChart({
    super.key,
    required this.bars,
    required this.color,
    required this.formatValue,
  });

  final List<ChartBar> bars;
  final Color color;
  final String Function(num value) formatValue;

  static const double _axisWidth = 52;
  static const double _labelWidth = 46;
  static const _axisStyle = TextStyle(
    fontFamily: 'BeVietnamPro',
    fontSize: 11,
    color: AppColors.textSecondary,
  );

  /// Bước chia tròn (1, 2, 5 × 10ⁿ) để trục có khoảng 4 vạch.
  static double _stepFor(int max) {
    var scale = 1.0;
    while (max / (scale * 10) >= 4) {
      scale *= 10;
    }
    for (final factor in const [1, 2, 5]) {
      if (max / (scale * factor) <= 4) return scale * factor;
    }
    return scale * 10;
  }

  @override
  Widget build(BuildContext context) {
    final max = bars.fold(0, (m, bar) => bar.value > m ? bar.value : m);
    final step = _stepFor(max);
    final maxY = max == 0 ? step : (max / step).ceil() * step;
    // Vùng trục có kích thước cố định nên chỉ phóng chữ ở mức vừa đủ.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SizedBox(
        height: 200,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final plotWidth = constraints.maxWidth - _axisWidth;
            final slot = plotWidth / bars.length;
            final labelEvery = (_labelWidth / slot).ceil();
            return BarChart(
              BarChartData(
                maxY: maxY,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: step,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.mutedDark, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: _axisWidth,
                      interval: step,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text(
                          Formatters.compact(value),
                          style: _axisStyle,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        // Đếm từ cột mới nhất để cột cuối luôn có nhãn.
                        if ((bars.length - 1 - index) % labelEvery != 0) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(bars[index].axisLabel, style: _axisStyle),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipColor: (_) => AppColors.text,
                    getTooltipItem: (_, index, rod, _) => BarTooltipItem(
                      '${bars[index].title}\n'
                      '${formatValue(rod.toY)}',
                      const TextStyle(
                        fontFamily: 'BeVietnamPro',
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                barGroups: [
                  for (final (i, bar) in bars.indexed)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: bar.value.toDouble(),
                          width: (slot * 0.6).clamp(2, 24),
                          color: color,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
