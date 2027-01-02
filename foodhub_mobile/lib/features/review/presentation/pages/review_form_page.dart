import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../order/data/models/customer_order.dart';
import '../../data/repositories/review_repository.dart';

/// Gửi đánh giá cho một đơn đã giao.
class ReviewFormPage extends StatefulWidget {
  const ReviewFormPage({
    super.key,
    required this.repository,
    required this.order,
  });

  final ReviewRepository repository;
  final CustomerOrder order;

  @override
  State<ReviewFormPage> createState() => _ReviewFormPageState();
}

class _ReviewFormPageState extends State<ReviewFormPage> with ActionRunner {
  /// Giới hạn của máy chủ (`CreateReviewRequest`).
  static const int _maxComment = 2000;
  static const _labels = ['Rất tệ', 'Chưa tốt', 'Tạm được', 'Ngon', 'Rất ngon'];

  final _comment = TextEditingController();
  int _rating = 0;
  bool _showError = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      setState(() => _showError = true);
      return;
    }
    final review = await perform(
      () => widget.repository.submitReview(
        widget.order.id,
        rating: _rating,
        comment: _comment.text.trim(),
      ),
      success: 'Cảm ơn bạn đã đánh giá',
    );
    if (review != null && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Đánh giá đơn hàng',
      body: DetailBody(
        children: [
          SectionCard(
            title: widget.order.restaurantName,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Đơn ${widget.order.code}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Flexible(
                        child: IconButton(
                          tooltip: '$i sao',
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            i <= _rating ? Icons.star : Icons.star_border,
                            size: 40,
                            color: AppColors.onAmber,
                          ),
                          onPressed: () => setState(() {
                            _rating = i;
                            _showError = false;
                          }),
                        ),
                      ),
                  ],
                ),
                Text(
                  _showError
                      ? 'Vui lòng chọn số sao'
                      : _rating == 0
                      ? 'Bấm để chọn số sao'
                      : _labels[_rating - 1],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _showError ? AppColors.error : AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          SectionCard(
            title: 'Nhận xét',
            child: AppTextField(
              label: 'Cảm nhận của bạn (không bắt buộc)',
              hint: 'Món ăn, đóng gói, thời gian giao',
              controller: _comment,
              maxLines: 4,
              inputFormatters: [LengthLimitingTextInputFormatter(_maxComment)],
              textInputAction: TextInputAction.newline,
              keyboardType: TextInputType.multiline,
            ),
          ),
        ],
      ),
      actions: [
        AppButton(
          label: 'Gửi đánh giá',
          isPrimary: true,
          isLarge: true,
          onPressed: isBusy ? null : _submit,
        ),
      ],
    );
  }
}
