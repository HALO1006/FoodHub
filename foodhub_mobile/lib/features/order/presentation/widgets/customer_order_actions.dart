import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../cart/presentation/pages/cart_page.dart';
import '../../../customer/presentation/widgets/cart_actions.dart';
import '../../../payment/presentation/pages/payment_result_page.dart';
import '../../../review/presentation/pages/review_form_page.dart';
import '../../data/models/customer_order.dart';

/// Hủy, đặt lại, đánh giá và thanh toán; dùng ở danh sách và chi tiết đơn.
mixin CustomerOrderActions<W extends StatefulWidget> on CartActions<W> {
  /// Gọi sau khi đơn đã thay đổi.
  Future<void> reloadOrders();

  List<Widget> orderButtons(CustomerOrder order) => [
    if (order.canCancel)
      AppButton(
        label: 'Hủy đơn',
        isDanger: true,
        isLarge: true,
        onPressed: isBusy ? null : () => _cancel(order),
      ),
    if (order.needsPayment)
      AppButton(
        label: 'Thanh toán',
        isPrimary: true,
        isLarge: true,
        onPressed: isBusy
            ? null
            : () => _open(PaymentResultPage(store: store, order: order)),
      ),
    if (order.isFinished)
      AppButton(
        label: 'Đặt lại',
        isLarge: true,
        onPressed: isBusy ? null : () => _reorder(order),
      ),
    if (order.canReview)
      AppButton(
        label: 'Đánh giá',
        isPrimary: true,
        isLarge: true,
        onPressed: isBusy
            ? null
            : () => _open(
                ReviewFormPage(repository: store.repository, order: order),
              ),
      ),
  ];

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => page));
    if (mounted) await reloadOrders();
  }

  Future<void> _cancel(CustomerOrder order) async {
    final reason = await askReason(
      context,
      title: 'Hủy đơn hàng?',
      message: 'Đơn ${order.code} sẽ bị hủy và không mở lại được.',
      confirmLabel: 'Hủy đơn này',
      hint: 'Nhà hàng sẽ xem được lý do này',
    );
    if (reason == null || !mounted) return;
    final cancelled = await perform(
      () => store.repository.cancelOrder(order.id, reason),
      success: 'Đã hủy đơn ${order.code}',
    );
    if (cancelled != null && mounted) await reloadOrders();
  }

  Future<void> _reorder(CustomerOrder order) async {
    final added = await putInCart(
      ({required replaceCart}) =>
          store.repository.reorder(order.id, replaceCart: replaceCart),
      success: 'Đã thêm các món vào giỏ',
    );
    if (added && mounted) await _open(CartPage(store: store));
  }
}
