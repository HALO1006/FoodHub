import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Ô nhập có nhãn phía trên; [isPassword] thêm nút ẩn/hiện nội dung.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    this.icon,
    this.prefix,
    this.labelTrailing,
    this.controller,
    this.validator,
    this.serverError,
    this.onChanged,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.isPassword = false,
    this.maxLines = 1,
    this.inputFormatters,
    this.onSubmitted,
  });

  final String label;
  final String hint;
  final IconData? icon;
  final Widget? prefix;
  final Widget? labelTrailing;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;

  /// Lỗi của riêng trường này do máy chủ trả về.
  final String? serverError;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final bool isPassword;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final VoidCallback? onSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            ?widget.labelTrailing,
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          onChanged: widget.onChanged,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          obscureText: _obscured,
          maxLines: widget.maxLines,
          inputFormatters: widget.inputFormatters,
          onFieldSubmitted: (_) => widget.onSubmitted?.call(),
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: widget.hint,
            // Không dùng forceErrorText: nó làm validate() thất bại cả khi bấm gửi lại.
            errorText: widget.serverError,
            prefixIcon:
                widget.prefix ??
                (widget.icon == null ? null : Icon(widget.icon, size: 21)),
            suffixIcon: widget.isPassword
                ? IconButton(
                    tooltip: _obscured ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                    icon: Icon(
                      _obscured
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 21,
                    ),
                    onPressed: () => setState(() => _obscured = !_obscured),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
