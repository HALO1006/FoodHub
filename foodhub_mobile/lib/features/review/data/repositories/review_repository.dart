import '../../../../shared/models/page_result.dart';
import '../models/review.dart';

abstract interface class ReviewRepository {
  Future<PageResult<Review>> reviews(String restaurantId, {int page = 0});
  Future<Review> submitReview(
    String orderId, {
    required int rating,
    required String comment,
  });
}
