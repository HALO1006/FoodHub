import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/user_role.dart';
import '../../data/models/assistant_models.dart';
import 'product_card.dart';
import 'voucher_card.dart';

/// Biểu tượng tròn của FoodBot.
class BotAvatar extends StatelessWidget {
  const BotAvatar({super.key, this.radius = 16});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      child: Icon(
        Icons.smart_toy_outlined,
        size: radius * 1.15,
        color: Colors.white,
      ),
    );
  }
}

/// Thẻ giới thiệu ở đầu cuộc trò chuyện.
class AssistantIntro extends StatelessWidget {
  const AssistantIntro({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primarySoft, AppColors.mutedDark],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FoodBot AI',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 4),
                Text(
                  'Trợ lý ẩm thực của bạn. Hỏi món ngon, tìm quán, săn voucher và giải đáp thắc mắc 24/7!',
                  style: TextStyle(
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hàng câu hỏi gợi ý cuộn ngang.
class SuggestionRow extends StatelessWidget {
  const SuggestionRow({super.key, required this.questions, this.onAsk});

  final List<String> questions;
  final ValueChanged<String>? onAsk;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final question in questions)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                label: Text(question),
                backgroundColor: AppColors.muted,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                onPressed: onAsk == null ? null : () => onAsk!(question),
              ),
            ),
        ],
      ),
    );
  }
}

class DayLabel extends StatelessWidget {
  const DayLabel(this.time, {super.key});

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.muted,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '${formatDay(time)}, ${formatTime(time)}',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class UserBubble extends StatelessWidget {
  const UserBubble(this.message, {super.key});

  final AssistantMessage message;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.only(left: 64, bottom: 14),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        decoration: const BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SelectableText(
              message.content,
              style: const TextStyle(
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              formatTime(message.time),
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

/// Câu trả lời của FoodBot kèm thẻ món và thẻ voucher.
class BotAnswer extends StatelessWidget {
  const BotAnswer(this.message, {super.key, required this.isCustomer});

  final AssistantMessage message;
  final bool isCustomer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BotAvatar(),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                    ),
                  ),
                  child: SelectableText(
                    message.content,
                    style: const TextStyle(fontSize: 15, height: 1.5),
                  ),
                ),
                for (final (i, product) in message.products.indexed)
                  ProductCard(product, canBuy: isCustomer, compact: i > 0),
                for (final voucher in message.vouchers)
                  VoucherCard(voucher, canUse: isCustomer),
                const SizedBox(height: 6),
                Text(
                  'FoodBot • ${formatTime(message.time)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TypingIndicator extends StatelessWidget {
  const TypingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          BotAvatar(),
          SizedBox(width: 12),
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Text(
            'FoodBot đang trả lời...',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class SendFailure extends StatelessWidget {
  const SendFailure({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            message,
            style: const TextStyle(fontSize: 13, color: AppColors.error),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ),
    );
  }
}

/// Câu hỏi gợi ý theo vai trò.
List<String> starterQuestions(List<UserRole> roles) => [
  for (final role in roles)
    ...switch (role) {
      UserRole.customer => const [
        'Hôm nay ăn gì dưới 50k?',
        'Đơn hàng của tôi đến đâu rồi?',
        'Có mã giảm giá nào không?',
      ],
      UserRole.restaurant => const [
        'Quán tôi có đơn nào chờ xác nhận?',
        'Nhà hàng của tôi đã được duyệt chưa?',
        'Làm sao để báo hết món?',
      ],
      UserRole.shipper => const [
        'Có đơn nào đang chờ nhận?',
        'Tôi cần thu bao nhiêu tiền mặt?',
        'Không liên lạc được khách thì làm sao?',
      ],
      UserRole.admin => const [
        'Hôm nay có bao nhiêu đơn?',
        'Có nhà hàng nào chờ duyệt không?',
      ],
    },
];

/// Câu hỏi nối tiếp theo câu trả lời gần nhất.
List<String> followUpQuestions(
  List<UserRole> roles,
  List<AssistantMessage> messages,
) {
  if (messages.isNotEmpty && messages.last.products.isNotEmpty) {
    return const [
      'Gợi ý món khác',
      'Có món nào rẻ hơn không?',
      'Có mã giảm giá nào không?',
    ];
  }
  return starterQuestions(roles);
}
