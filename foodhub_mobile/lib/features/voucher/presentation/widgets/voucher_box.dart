import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../../customer/presentation/state/customer_store.dart';

/// Ô nhập mã giảm giá của giỏ hàng, hoặc mã đang áp dụng.
class VoucherBox extends StatefulWidget {
  const VoucherBox({super.key, required this.store});

  final CustomerStore store;

  @override
  State<VoucherBox> createState() => _VoucherBoxState();
}

class _VoucherBoxState extends State<VoucherBox> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final code = _code.text.trim().toUpperCase();
    setState(() => _error = code.isEmpty ? 'Vui lòng nhập mã giảm giá' : null);
    if (code.isNotEmpty) await widget.store.applyVoucher(code);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return SectionCard(
      title: 'Mã giảm giá',
      child: ListenableBuilder(
        listenable: store.quote,
        builder: (context, _) {
          final applied = store.voucherCode;
          final isLoading = store.quote.isLoading;
          if (applied != null && !isLoading && store.quote.error == null) {
            return Row(
              children: [
                const Icon(Icons.local_offer, color: AppColors.primaryDark),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Đang dùng mã $applied',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'Bỏ mã giảm giá',
                  icon: const Icon(Icons.close),
                  onPressed: () => store.applyVoucher(null),
                ),
              ],
            );
          }
          return FormColumn(
            children: [
              AppTextField(
                label: 'Nhập mã',
                hint: 'Ví dụ: FOODHUBNEW',
                controller: _code,
                serverError: _error ?? store.voucherError,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                textInputAction: TextInputAction.done,
                onSubmitted: _apply,
              ),
              AppButton(
                label: isLoading ? 'Đang kiểm tra' : 'Áp dụng',
                onPressed: isLoading ? null : _apply,
              ),
            ],
          );
        },
      ),
    );
  }
}
