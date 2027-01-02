import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/page_result.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/review.dart';
import '../../data/repositories/review_repository.dart';
import 'rating_parts.dart';

/// Các đánh giá của một nhà hàng, có phân trang.
class ReviewList extends StatefulWidget {
  const ReviewList({
    super.key,
    required this.repository,
    required this.restaurantId,
  });

  final ReviewRepository repository;
  final String restaurantId;

  @override
  State<ReviewList> createState() => _ReviewListState();
}

class _ReviewListState extends State<ReviewList> {
  late final _reviews = PageLoader<Review>(
    (page) => widget.repository.reviews(widget.restaurantId, page: page),
  )..load();

  @override
  void dispose() {
    _reviews.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LoadView<PageResult<Review>>(
      loader: _reviews,
      builder: (context, result) => result.content.isEmpty
          ? const SizedBox(
              width: double.infinity,
              child: StateMessage(
                icon: Icons.rate_review_outlined,
                message: 'Chưa có đánh giá nào',
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final review in result.content) _ReviewCard(review),
                PageControls(
                  page: result.page,
                  size: result.size,
                  total: result.totalElements,
                  onChanged: _reviews.goTo,
                ),
              ],
            ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(this.review);

  final Review review;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            review.customerName,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Stars(rating: review.rating),
              Text(
                Formatters.date(review.createdAt),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(review.comment),
          ],
          if (review.reply != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Text('Nhà hàng trả lời: ${review.reply}'),
            ),
          ],
        ],
      ),
    );
  }
}
