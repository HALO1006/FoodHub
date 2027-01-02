import 'package:material_ui/material_ui.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../cart/data/models/cart.dart';
import '../../../cart/data/repositories/cart_repository.dart';
import '../state/customer_store.dart';

/// Thêm món vào giỏ, hỏi lại khi giỏ đang có món của nhà hàng khác.
mixin CartActions<W extends StatefulWidget> on ActionRunner<W> {
  CustomerStore get store;

  Future<bool> putInCart(
    Future<Cart> Function({required bool replaceCart}) add, {
    required String success,
  }) async {
    var isConflict = false;
    var cart = await perform(
      () => add(replaceCart: false),
      success: success,
      onError: (error) => isConflict =
          error is ApiException && error.code == CartRepository.conflictCode,
    );
    if (isConflict && mounted) {
      final current = store.cart.data?.restaurantName ?? 'nhà hàng khác';
      final confirmed = await confirmAction(
        context,
        title: 'Tạo giỏ hàng mới?',
        message:
            'Giỏ hàng đang có món của $current. Thêm món này sẽ xóa giỏ hiện tại.',
        confirmLabel: 'Tạo giỏ mới',
        isDanger: true,
      );
      if (!confirmed || !mounted) return false;
      cart = await perform(() => add(replaceCart: true), success: success);
    }
    if (cart == null) return false;
    await store.refreshCart();
    return true;
  }
}
