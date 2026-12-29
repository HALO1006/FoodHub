import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../data/models/delivery.dart';

/// Các bước giao hàng, tô màu đến bước hiện tại.
class DeliverySteps extends StatelessWidget {
  const DeliverySteps({super.key, required this.status});

  final DeliveryStatus status;

  static const _labels = ['Đến nhà hàng lấy món', 'Giao đến khách', 'Đã giao'];

  @override
  Widget build(BuildContext context) {
    final current = switch (status) {
      DeliveryStatus.inTransit => 1,
      DeliveryStatus.delivered => 3,
      _ => 0,
    };
    return Column(
      children: [
        for (final (i, label) in _labels.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: i < current
                      ? AppColors.success
                      : i == current
                      ? AppColors.primary
                      : AppColors.mutedDark,
                  child: i < current
                      ? const Icon(
                          Icons.check,
                          size: 17,
                          color: AppColors.onSuccess,
                        )
                      : Text(
                          '${i + 1}',
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: i == current
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: i == current ? 16 : 14,
                      fontWeight: i == current
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: i > current
                          ? AppColors.textSecondary
                          : AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
