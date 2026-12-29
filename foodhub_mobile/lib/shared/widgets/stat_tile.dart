import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'app_parts.dart';

/// Thẻ một con số, kèm dòng chú thích nhỏ.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.note = '',
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final String note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Icon(icon, size: 20, color: AppColors.primaryDark),
            ],
          ),
          const SizedBox(height: 6),
          // Thu nhỏ thay vì cắt bớt, để không đọc nhầm số.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Lưới thẻ số liệu: 2 cột trên điện thoại, nhiều hơn trên màn hình rộng.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      ResponsiveGrid(minItemWidth: 150, maxColumns: 5, children: children);
}
