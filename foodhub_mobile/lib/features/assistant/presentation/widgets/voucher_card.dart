import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/network/api_scope.dart';
import '../../../../core/utils/formatters.dart';
import '../../../cart/data/repositories/cart_repository.dart';
import '../../../voucher/data/repositories/voucher_repository.dart';
import '../../data/models/assistant_models.dart';

/// Thẻ mã giảm giá. Khách kiểm tra mã với giỏ hàng hiện tại; mã chỉ thật sự trừ tiền khi đặt hàng.
class VoucherCard extends StatefulWidget {
  const VoucherCard(this.voucher, {super.key, required this.canUse});

  final VoucherCardData voucher;
  final bool canUse;

  @override
  State<VoucherCard> createState() => _VoucherCardState();
}

class _VoucherCardState extends State<VoucherCard> {
  bool _checking = false;
  String? _error;
  ({num subtotal, num discount})? _result;

  Future<void> _check() async {
    final api = ApiScope.of(context);
    setState(() {
      _checking = true;
      _error = null;
      _result = null;
    });
    try {
      final cart = await CartRepository(api).load();
      if (cart.restaurantId == null) {
        _error = 'Giỏ hàng đang trống. Hãy thêm món rồi kiểm tra lại.';
      } else {
        final discount = await VoucherRepository(api).discountFor(
          widget.voucher.code,
          restaurantId: cart.restaurantId!,
          amount: cart.subtotal,
        );
        _result = (subtotal: cart.subtotal, discount: discount);
      }
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _checking = false);
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.voucher.code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Đã sao chép mã ${widget.voucher.code}')),
      );
  }

  String get _terms {
    final v = widget.voucher;
    return [
      v.isPercentage
          ? 'Giảm ${v.value.round()}%'
          : 'Giảm ${formatMoney(v.value)}',
      if (v.isPercentage && v.maxDiscount != null)
        'tối đa ${formatMoney(v.maxDiscount!)}',
      if (v.minOrder > 0) 'cho đơn từ ${formatMoney(v.minOrder)}',
      'đến ${formatDate(v.endAt)}',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFBE7D3), Color(0xFFF1E3D6)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.amberSoft,
                    child: Icon(
                      Icons.confirmation_number_outlined,
                      size: 16,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.voucher.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Mã'),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      widget.voucher.code,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sao chép mã',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.copy, size: 17),
                    onPressed: _copy,
                  ),
                ],
              ),
              Text(_terms, style: const TextStyle(height: 1.4)),
              if (widget.canUse) ...[
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _checking ? null : _check,
                  icon: const Icon(Icons.verified_outlined, size: 18),
                  label: const Text('Kiểm tra với giỏ hàng'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    minimumSize: const Size(0, 42),
                    elevation: 0,
                    textStyle: const TextStyle(
                      fontFamily: 'BeVietnamPro',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 13, color: AppColors.error),
            ),
          ),
        if (_result case final result?)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE5FCE1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 20,
                  color: AppColors.onSuccess,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mã áp dụng được',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSuccess,
                        ),
                      ),
                      Text(
                        'Tạm tính: ${formatMoney(result.subtotal)} - ${formatMoney(result.discount)} = ${formatMoney(result.subtotal - result.discount)} (chưa tính phí giao). Nhập mã khi đặt hàng.',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
