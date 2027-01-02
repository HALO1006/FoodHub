import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Một dòng chọn được: chọn một trong nhóm, hoặc nhiều khi [isMultiple].
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.title,
    required this.isSelected,
    required this.onTap,
    this.trailing,
    this.isMultiple = false,
  });

  final String title;
  final String? trailing;
  final bool isSelected;
  final bool isMultiple;

  /// Null khi không chọn được.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? AppColors.hint : AppColors.text;
    return Semantics(
      checked: isSelected,
      inMutuallyExclusiveGroup: !isMultiple,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Icon(
                switch ((isMultiple, isSelected)) {
                  (true, true) => Icons.check_box,
                  (true, false) => Icons.check_box_outline_blank,
                  (false, true) => Icons.radio_button_checked,
                  (false, false) => Icons.radio_button_unchecked,
                },
                color: onTap == null
                    ? AppColors.hint
                    : isSelected
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title, style: TextStyle(color: color)),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Text(trailing!, style: TextStyle(color: color)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
