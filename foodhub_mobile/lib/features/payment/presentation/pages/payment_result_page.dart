import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/order_status.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../order/data/models/customer_order.dart';
import '../../../order/presentation/pages/order_detail_page.dart';

/// Kết quả đặt hàng: thành công, chờ thanh toán hoặc thanh toán thất bại.
class PaymentResultPage extends StatefulWidget {
  const PaymentResultPage({
    super.key,
    required this.store,
    required this.order,
  });

  final CustomerStore store;
  final CustomerOrder order;

  @override
  State<PaymentResultPage> createState() => _PaymentResultPageState();
}

class _PaymentResultPageState extends State<PaymentResultPage>
    with ActionRunner {
  late CustomerOrder _order = widget.order;

  Future<void> _update(Future<CustomerOrder> Function(String id) action) async {
    final updated = await perform(
      () => action(_order.id),
      success: 'Đã cập nhật kết quả thanh toán',
    );
    if (updated != null) setState(() => _order = updated);
  }

  void _goHome() => Navigator.of(context).popUntil((route) => route.isFirst);

  void _openOrder() {
    final navigator = Navigator.of(context)..popUntil((route) => route.isFirst);
    navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(store: widget.store, id: _order.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = widget.store.repository;
    final isFailed =
        _order.needsPayment && _order.paymentStatus == PaymentStatus.failed;
    final (icon, title, message) = switch (_order) {
      _ when isFailed => (
        Icons.error_outline,
        'Thanh toán thất bại',
        'Đơn đã được tạo nhưng chưa nhận được tiền qua ${_order.paymentMethod.label}. Bạn có thể thử lại.',
      ),
      _ when _order.needsPayment => (
        Icons.hourglass_top,
        'Đang chờ thanh toán',
        'Hoàn tất thanh toán trong ứng dụng ${_order.paymentMethod.label}, rồi kiểm tra lại ở đây.',
      ),
      _ => (
        Icons.check_circle_outline,
        'Đặt hàng thành công',
        'Nhà hàng sẽ xác nhận đơn trong ít phút.',
      ),
    };
    return DetailScaffold(
      title: 'Kết quả đặt hàng',
      body: DetailBody(
        children: [
          const SizedBox(height: 12),
          CircleAvatar(
            radius: 44,
            backgroundColor: isFailed
                ? AppColors.errorSoft
                : _order.needsPayment
                ? AppColors.amberSoft
                : AppColors.success,
            child: Icon(
              icon,
              size: 44,
              color: isFailed
                  ? AppColors.error
                  : _order.needsPayment
                  ? AppColors.onAmber
                  : AppColors.onSuccess,
            ),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          AppCard(
            child: InfoRows({
              'Mã đơn': _order.code,
              'Nhà hàng': _order.restaurantName,
              'Phương thức': _order.paymentMethod.label,
              'Tổng tiền': Formatters.money(_order.totalAmount),
            }),
          ),
          if (_order.needsPayment)
            AppButton(
              label: isFailed ? 'Thử thanh toán lại' : 'Kiểm tra lại',
              isPrimary: true,
              isLarge: true,
              onPressed: isBusy
                  ? null
                  : () => _update(
                      isFailed
                          ? repository.retryPayment
                          : repository.checkPayment,
                    ),
            ),
          AppButton(
            label: 'Xem đơn hàng',
            isPrimary: !_order.needsPayment,
            isLarge: true,
            onPressed: _openOrder,
          ),
          AppButton(label: 'Về trang chủ', onPressed: _goHome),
        ],
      ),
    );
  }
}
