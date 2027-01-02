import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/order_lines.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../order/data/models/checkout.dart';
import '../../../order/presentation/pages/checkout_page.dart';
import '../../../voucher/presentation/widgets/voucher_box.dart';
import '../../data/models/cart.dart';
import '../widgets/cart_item_card.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key, required this.store});

  final CustomerStore store;

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> with ActionRunner {
  CustomerStore get _store => widget.store;

  Future<void> _change(Future<Cart> Function() action, String success) async {
    final cart = await perform(action, success: success);
    if (cart != null) await _store.refreshCart();
  }

  void _setQuantity(CartItem item, int quantity) => _change(
    () => _store.repository.updateCartItem(item.id, quantity: quantity),
    'Đã cập nhật số lượng',
  );

  Future<void> _remove(CartItem item) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa món?',
      message: '${item.name} sẽ bị xóa khỏi giỏ hàng.',
      confirmLabel: 'Xóa món',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    await _change(
      () => _store.repository.removeCartItem(item.id),
      'Đã xóa ${item.name}',
    );
  }

  Future<void> _editNote(CartItem item) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(note: item.note),
    );
    if (note == null || !mounted) return;
    await _change(
      () => _store.repository.updateCartItem(item.id, note: note),
      'Đã lưu ghi chú',
    );
  }

  void _checkout() => Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => CheckoutPage(store: _store)));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_store.cart, _store.quote]),
      builder: (context, _) {
        final cart = _store.cart.error == null ? _store.cart.data : null;
        final canCheckout =
            cart != null &&
            !_store.cart.isLoading &&
            cart.items.every((item) => item.isAvailable);
        return DetailScaffold(
          title: 'Giỏ hàng',
          body: PageBody(
            onRefresh: _store.refreshCart,
            children: [
              LoadView<Cart>(loader: _store.cart, builder: _buildContent),
            ],
          ),
          actions: [
            if (cart != null && !cart.isEmpty)
              AppButton(
                label: 'Đặt hàng',
                isPrimary: true,
                isLarge: true,
                onPressed: isBusy || !canCheckout ? null : _checkout,
              ),
          ],
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, Cart cart) {
    if (cart.isEmpty) {
      return SizedBox(
        width: double.infinity,
        child: StateMessage(
          icon: Icons.shopping_bag_outlined,
          message: 'Giỏ hàng đang trống',
          actionLabel: 'Tìm món ngon',
          onRetry: () => Navigator.of(context).pop(),
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: DetailScaffold.maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              cart.restaurantName ?? '',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            for (final item in cart.items)
              CartItemCard(
                key: ValueKey(item.id),
                item: item,
                isBusy: isBusy,
                onQuantityChanged: (quantity) => _setQuantity(item, quantity),
                onEditNote: () => _editNote(item),
                onRemove: () => _remove(item),
              ),
            VoucherBox(store: _store),
            SectionCard(
              title: 'Chi phí',
              child: LoadView<CheckoutQuote>(
                loader: _store.quote,
                builder: (context, quote) => AmountRows(
                  subtotalAmount: quote.subtotalAmount,
                  deliveryFee: quote.deliveryFee,
                  discountAmount: quote.discountAmount,
                  totalAmount: quote.totalAmount,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({this.note});

  final String? note;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  /// Giới hạn của máy chủ (`UpdateCartItemRequest`).
  static const int _maxLength = 500;

  late final _note = TextEditingController(text: widget.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ghi chú món'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: AppTextField(
            label: 'Ghi chú cho quán',
            hint: 'Ví dụ: ít hành',
            controller: _note,
            maxLines: 3,
            inputFormatters: [LengthLimitingTextInputFormatter(_maxLength)],
            textInputAction: TextInputAction.newline,
            keyboardType: TextInputType.multiline,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _note.text.trim()),
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
