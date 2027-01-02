import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../enums/order_status.dart';

enum BadgeTone {
  good(AppColors.success, AppColors.onSuccess),
  waiting(AppColors.amberSoft, AppColors.onAmber),
  bad(AppColors.errorSoft, AppColors.error),
  neutral(AppColors.mutedDark, AppColors.textSecondary);

  const BadgeTone(this.background, this.foreground);

  final Color background;
  final Color foreground;
}

/// Nhãn trạng thái có nền màu.
class AppBadge extends StatelessWidget {
  const AppBadge(this.label, this.tone, {super.key});

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tone.foreground,
        ),
      ),
    );
  }
}

AppBadge orderBadge(OrderStatus status) =>
    AppBadge(status.label, switch (status) {
      OrderStatus.delivered => BadgeTone.good,
      OrderStatus.rejected || OrderStatus.cancelled => BadgeTone.bad,
      _ => BadgeTone.waiting,
    });
