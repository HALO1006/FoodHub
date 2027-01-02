import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';

/// Điểm trung bình và số đánh giá trên một dòng.
class RatingLine extends StatelessWidget {
  const RatingLine({super.key, required this.average, required this.count});

  final double average;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star, size: 18, color: AppColors.onAmber),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            count == 0
                ? 'Chưa có đánh giá'
                : '${Formatters.decimal(average)} (${Formatters.number(count)})',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Năm ngôi sao, tô đầy đến [rating].
class Stars extends StatelessWidget {
  const Stars({super.key, required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$rating trên 5 sao',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= rating ? Icons.star : Icons.star_border,
              size: 18,
              color: AppColors.onAmber,
            ),
        ],
      ),
    );
  }
}
