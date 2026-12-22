import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/password_reset.dart';
import '../state/auth_scope.dart';
import '../widgets/auth_parts.dart';
import '../widgets/auth_scaffold.dart';

/// Bước 3/3 khôi phục mật khẩu: đặt mật khẩu mới.
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key, required this.args});

  final ResetPasswordArgs args;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _backToLogin({String? message}) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRouter.login,
      ModalRoute.withName(AppRouter.welcome),
      arguments: LoginArgs(
        identifier: widget.args.identifier,
        message: message,
      ),
    );
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthScope.read(context)
          .resetPassword(widget.args.token, _password.text);
      if (!mounted) return;
      _backToLogin(
        message:
            'Đặt lại mật khẩu thành công! Hãy đăng nhập bằng mật khẩu mới.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.fieldErrors['newPassword'] ?? e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Đặt lại mật khẩu',
      showAvatar: false,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            const SizedBox(height: 8),
            const AuthBadgeIcon(icon: Icons.lock_reset),
            const SizedBox(height: 10),
            const AuthHeading(
              title: 'Tạo mật khẩu mới',
              subtitle: 'Mật khẩu mới nên khác các mật khẩu đã dùng trước đây để bảo vệ tài khoản FoodHub của bạn.',
            ),
            const SizedBox(height: 20),
            AppTextField(
              label: 'Mật khẩu mới',
              hint: 'Ít nhất 8 ký tự, có chữ và số',
              icon: Icons.password,
              isPassword: true,
              controller: _password,
              validator: Validators.newPassword,
              autofillHints: const [AutofillHints.newPassword],
            ),
            const SizedBox(height: 10),
            PasswordStrengthMeter(password: _password.text),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Xác nhận mật khẩu mới',
              hint: 'Nhập lại mật khẩu mới',
              icon: Icons.lock_outline,
              isPassword: true,
              controller: _confirm,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Vui lòng nhập lại mật khẩu';
                }
                return value == _password.text
                    ? null
                    : 'Mật khẩu nhập lại không khớp';
              },
              textInputAction: TextInputAction.done,
              onSubmitted: _submit,
            ),
            const SizedBox(height: 16),
            const InfoCard(
              icon: Icons.devices_other,
              iconBackground: Colors.white,
              iconColor: AppColors.primaryDark,
              title: 'Đăng xuất khỏi mọi thiết bị',
              subtitle: 'Sau khi đổi mật khẩu, mọi phiên đăng nhập cũ sẽ bị chấm dứt để bảo vệ tài khoản.',
            ),
            const SizedBox(height: 20),
            if (_error != null) ErrorMessage(_error!),
            PrimaryButton(
              label: 'Cập nhật mật khẩu',
              isLoading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _loading ? null : () => _backToLogin(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
              child: const Text('Hủy bỏ và quay lại Đăng nhập'),
            ),
          ],
        ),
      ),
    );
  }
}
