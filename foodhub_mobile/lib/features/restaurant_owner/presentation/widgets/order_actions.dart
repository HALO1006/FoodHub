import 'package:material_ui/material_ui.dart';

import '../../../../shared/enums/order_status.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../data/models/restaurant_order.dart';
import '../../data/repositories/restaurant_owner_repository.dart';

/// Các nút xử lý đơn theo đúng thứ tự trạng thái, dùng ở trang chính, danh sách và chi tiết.
mixin OrderActions<W extends StatefulWidget> on ActionRunner<W> {
  RestaurantOwnerRepository get orderRepository;

  /// Gọi sau khi đơn đã đổi trạng thái.
  Future<void> reloadOrders();

  List<Widget> orderButtons(RestaurantOrder order) {
    AppButton primary(
      String label,
      Future<RestaurantOrder> Function(String id) action,
      String done,
    ) => AppButton(
      label: label,
      isPrimary: true,
      isLarge: true,
      onPressed: isBusy
          ? null
          : () => _run(() => action(order.id), '$done đơn ${order.code}'),
    );
    return switch (order.status) {
      OrderStatus.pending => [
        AppButton(
          label: 'Từ chối',
          isDanger: true,
          isLarge: true,
          onPressed: isBusy ? null : () => _reject(order),
        ),
        primary('Xác nhận', orderRepository.confirmOrder, 'Đã xác nhận'),
      ],
      OrderStatus.confirmed => [
        primary(
          'Bắt đầu chuẩn bị',
          orderRepository.startPreparing,
          'Bắt đầu chuẩn bị',
        ),
      ],
      OrderStatus.preparing => [
        primary('Món đã sẵn sàng', orderRepository.markReady, 'Đã làm xong'),
      ],
      _ => const [],
    };
  }

  Future<void> _reject(RestaurantOrder order) async {
    final reason = await askReason(
      context,
      title: 'Từ chối đơn?',
      message: 'Đơn ${order.code} sẽ bị từ chối và không mở lại được.',
      confirmLabel: 'Từ chối đơn',
      hint: 'Khách sẽ xem được lý do này',
    );
    if (reason == null || !mounted) return;
    await _run(
      () => orderRepository.rejectOrder(order.id, reason),
      'Đã từ chối đơn ${order.code}',
    );
  }

  Future<void> _run(
    Future<RestaurantOrder> Function() action,
    String success,
  ) async {
    final updated = await perform(action, success: success);
    if (updated != null && mounted) await reloadOrders();
  }
}
