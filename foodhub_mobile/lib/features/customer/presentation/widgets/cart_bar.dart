import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../cart/presentation/pages/cart_page.dart';
import '../state/customer_store.dart';

/// Thanh giỏ hàng ở cuối màn hình; ẩn khi giỏ trống.
class CartBar extends StatelessWidget {
  const CartBar({super.key, required this.store});

  final CustomerStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store.cart,
      builder: (context, _) {
        final cart = store.cart.data;
        if (cart == null || cart.isEmpty) return const SizedBox.shrink();
        return SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Material(
            color: AppColors.primaryDark,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => CartPage(store: store)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shopping_bag, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        children: [
                          Text(
                            '${cart.itemCount} món · ${Formatters.money(cart.subtotal)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const Text(
                            'Xem giỏ hàng',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
