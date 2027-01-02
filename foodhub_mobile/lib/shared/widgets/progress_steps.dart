import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Các bước theo chiều dọc: bước trước [current] đã xong, bước [current] đang làm.
class ProgressSteps extends StatelessWidget {
  const ProgressSteps({super.key, required this.labels, required this.current});

  final List<String> labels;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, label) in labels.indexed)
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
