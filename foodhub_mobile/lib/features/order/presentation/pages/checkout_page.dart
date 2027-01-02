import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/order_item.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/choice_tile.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/order_lines.dart';
import '../../../address/data/models/address.dart';
import '../../../address/presentation/pages/address_list_page.dart';
import '../../../cart/data/models/cart.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../payment/presentation/pages/payment_result_page.dart';
import '../../data/models/checkout.dart';

/// Xác nhận địa chỉ, thanh toán và chi phí trước khi đặt hàng.
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.store});

  final CustomerStore store;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> with ActionRunner {
  /// Giới hạn của máy chủ (`CreateOrderRequest`).
  static const int _maxNote = 1000;

  CustomerStore get _store => widget.store;
  final _note = TextEditingController();
  PaymentMethod _method = PaymentMethod.cod;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit(Address address) async {
    final note = _note.text.trim();
    final order = await perform(
      () => _store.repository.placeOrder(
        CheckoutRequest(
          addressId: address.id!,
          paymentMethod: _method,
          voucherCode: _store.voucherCode,
          customerNote: note.isEmpty ? null : note,
        ),
      ),
      success: 'Đã tạo đơn hàng',
    );
    if (order == null || !mounted) return;
    // Bấm quay lại từ trang kết quả thì về trang chủ, không về giỏ hàng cũ.
    unawaited(
      Navigator.of(context).pushAndRemoveUntil<void>(
        MaterialPageRoute(
          builder: (_) => PaymentResultPage(store: _store, order: order),
        ),
        (route) => route.isFirst,
      ),
    );
    await _store.clearCheckout();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _store.cart,
        _store.quote,
        _store.addressChanges,
      ]),
      builder: (context, _) {
        final address = _store.address;
        final quote = _store.quote;
        final canSubmit =
            !isBusy &&
            address != null &&
            quote.data != null &&
            quote.error == null &&
            !quote.isLoading;
        return DetailScaffold(
          title: 'Xác nhận đơn hàng',
          body: DetailBody(
            children: [
              _buildAddress(address),
              SectionCard(
                title: 'Ghi chú',
                child: AppTextField(
                  label: 'Lời nhắn cho quán và shipper (không bắt buộc)',
                  hint: 'Ví dụ: gọi trước khi đến',
                  controller: _note,
                  maxLines: 2,
                  inputFormatters: [LengthLimitingTextInputFormatter(_maxNote)],
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                ),
              ),
              SectionCard(
                title: 'Phương thức thanh toán',
                child: Column(
                  children: [
                    for (final method in PaymentMethod.values)
                      ChoiceTile(
                        title: method.label,
                        isSelected: method == _method,
                        onTap: () => setState(() => _method = method),
                      ),
                  ],
                ),
              ),
              SectionCard(
                title: 'Chi tiết chi phí',
                child: LoadView<CheckoutQuote>(
                  loader: quote,
                  builder: (context, data) => OrderLines(
                    items: [
                      for (final item
                          in _store.cart.data?.items ?? const <CartItem>[])
                        OrderItem(
                          name: item.name,
                          quantity: item.quantity,
                          unitPrice: item.unitPrice,
                          options: item.options,
                          note: item.note,
                        ),
                    ],
                    subtotalAmount: data.subtotalAmount,
                    deliveryFee: data.deliveryFee,
                    discountAmount: data.discountAmount,
                    totalAmount: data.totalAmount,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            AppButton(
              label: quote.data == null
                  ? 'Đặt hàng'
                  : 'Đặt hàng · ${Formatters.money(quote.data!.totalAmount)}',
              isPrimary: true,
              isLarge: true,
              onPressed: canSubmit ? () => _submit(address) : null,
            ),
          ],
        );
      },
    );
  }

  Widget _buildAddress(Address? address) {
    return SectionCard(
      title: 'Giao đến',
      trailing: TextButton(
        onPressed: () => pickAddress(context, _store),
        style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
        child: Text(address == null ? 'Thêm địa chỉ' : 'Thay đổi'),
      ),
      child: address != null
          ? InfoRows({
              'Người nhận': address.recipientName,
              'Điện thoại': address.recipientPhone,
              'Địa chỉ': address.full,
              'Ghi chú': address.note.isEmpty ? null : address.note,
            })
          : LoadView<List<Address>>(
              loader: _store.addresses,
              builder: (_, _) =>
                  const ErrorMessage('Cần có địa chỉ giao hàng để đặt đơn.'),
            ),
    );
  }
}
