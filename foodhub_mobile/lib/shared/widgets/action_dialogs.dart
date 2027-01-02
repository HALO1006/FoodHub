import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/validators.dart';
import 'app_text_field.dart';
import '../state/loader.dart';

/// Hỏi lại trước khi thực hiện; trả về true khi người dùng đồng ý.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool isDanger = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Hủy'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: isDanger
              ? TextButton.styleFrom(foregroundColor: AppColors.error)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Hộp thoại xác nhận bắt buộc nhập lý do; trả về null khi hủy.
Future<String?> askReason(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String hint = 'Người gửi sẽ xem được lý do này',
}) => showDialog<String>(
  context: context,
  builder: (_) => _ReasonDialog(
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    hint: hint,
  ),
);

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.hint,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String hint;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  /// Giới hạn của máy chủ (`ReasonRequest`).
  static const int _maxLength = 500;

  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  String? _validate(String? value) =>
      Validators.required(value, 'Vui lòng nhập lý do') ??
      (value!.trim().length > _maxLength
          ? 'Lý do tối đa $_maxLength ký tự'
          : null);

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _reason.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.message),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Lý do',
                  hint: widget.hint,
                  controller: _reason,
                  validator: _validate,
                  maxLines: 3,
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        TextButton(
          onPressed: _submit,
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Chạy một thao tác của màn hình, chặn bấm lặp và báo kết quả.
mixin ActionRunner<W extends StatefulWidget> on State<W> {
  bool isBusy = false;

  /// Trả về null khi thao tác lỗi (đã báo cho người dùng).
  /// [onError] trả về true khi màn hình tự xử lý lỗi đó, không cần báo nữa.
  Future<R?> perform<R extends Object>(
    Future<R> Function() action, {
    required String success,
    bool Function(Object error)? onError,
  }) async {
    if (isBusy) return null;
    setState(() => isBusy = true);
    R? result;
    var message = success;
    var isHandled = false;
    try {
      result = await action();
    } catch (error) {
      isHandled = onError?.call(error) ?? false;
      message = errorMessageOf(error);
    }
    if (!mounted) return null;
    setState(() => isBusy = false);
    if (isHandled) return null;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    return result;
  }
}
