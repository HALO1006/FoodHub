import 'package:material_ui/material_ui.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../data/repositories/profile_repository.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key, required this.repository});

  final ProfileRepository repository;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage>
    with ActionRunner {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _clearServerErrors([_]) {
    if (_serverErrors.isNotEmpty) setState(() => _serverErrors = const {});
  }

  Future<void> _submit() async {
    _clearServerErrors();
    if (!_formKey.currentState!.validate()) return;
    final changed = await perform(() async {
      try {
        await widget.repository.changePassword(
          currentPassword: _current.text,
          newPassword: _password.text,
        );
        return true;
      } on ApiException catch (error) {
        if (mounted) setState(() => _serverErrors = error.fieldErrors);
        rethrow;
      }
    }, success: 'Đã đổi mật khẩu');
    if (changed != null && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Đổi mật khẩu',
      body: Form(
        key: _formKey,
        child: DetailBody(
          children: [
            AppCard(
              child: FormColumn(
                children: [
                  AppTextField(
                    label: 'Mật khẩu hiện tại',
                    hint: 'Nhập mật khẩu đang dùng',
                    isPassword: true,
                    controller: _current,
                    serverError: _serverErrors['currentPassword'],
                    onChanged: _clearServerErrors,
                    autofillHints: const [AutofillHints.password],
                    validator: (value) => value == null || value.isEmpty
                        ? 'Vui lòng nhập mật khẩu hiện tại'
                        : null,
                  ),
                  AppTextField(
                    label: 'Mật khẩu mới',
                    hint: 'Ít nhất 8 ký tự, có chữ và số',
                    isPassword: true,
                    controller: _password,
                    serverError: _serverErrors['newPassword'],
                    onChanged: _clearServerErrors,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: (value) =>
                        Validators.newPassword(value) ??
                        (value == _current.text
                            ? 'Mật khẩu mới phải khác mật khẩu hiện tại'
                            : null),
                  ),
                  AppTextField(
                    label: 'Nhập lại mật khẩu mới',
                    hint: 'Nhập lại lần nữa',
                    isPassword: true,
                    controller: _confirm,
                    textInputAction: TextInputAction.done,
                    onSubmitted: _submit,
                    validator: (value) => value == _password.text
                        ? null
                        : 'Mật khẩu nhập lại không khớp',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Cập nhật mật khẩu',
          isPrimary: true,
          isLarge: true,
          onPressed: isBusy ? null : _submit,
        ),
      ],
    );
  }
}
