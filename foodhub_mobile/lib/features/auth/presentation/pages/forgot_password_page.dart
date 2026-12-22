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

enum _RecoveryMethod { phone, email }

/// Bước 1/3 khôi phục mật khẩu: nhập email hoặc số điện thoại để nhận mã.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  _RecoveryMethod _method = _RecoveryMethod.email;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final identifier = Validators.normalizeIdentifier(
      _method == _RecoveryMethod.phone ? _phone.text : _email.text,
    );
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final request = await AuthScope.read(context)
          .requestResetCode(identifier);
      if (!mounted) return;
      setState(() => _loading = false);
      Navigator.pushNamed(
        context,
        AppRouter.verifyCode,
        arguments: VerifyCodeArgs(identifier: identifier, request: request),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final byPhone = _method == _RecoveryMethod.phone;
    return AuthScaffold(
      title: 'Quên mật khẩu',
      showAvatar: false,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            const SizedBox(height: 8),
            const AuthBadgeIcon(icon: Icons.lock_reset),
            const SizedBox(height: 10),
            const AuthHeading(
              title: 'Quên mật khẩu?',
              subtitle: 'Đừng lo lắng! Nhập email hoặc số điện thoại của tài khoản FoodHub để nhận mã xác thực đặt lại mật khẩu.',
            ),
            const SizedBox(height: 20),
            _MethodSwitch(
              method: _method,
              onChanged: (method) => setState(() {
                _formKey.currentState?.reset();
                _error = null;
                _method = method;
              }),
            ),
            const SizedBox(height: 24),
            if (byPhone)
              AppTextField(
                key: const ValueKey('phone'),
                label: 'Số điện thoại đăng ký',
                hint: '0912 345 678',
                prefix: const _CountryPrefix(),
                controller: _phone,
                validator: Validators.phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
              )
            else
              AppTextField(
                key: const ValueKey('email'),
                label: 'Email đăng ký',
                hint: 'vidu@email.com',
                icon: Icons.mail_outline,
                controller: _email,
                validator: Validators.email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
              ),
            const SizedBox(height: 16),
            const _Notice(),
            const SizedBox(height: 22),
            if (_error != null) ErrorMessage(_error!),
            PrimaryButton(
              label: 'Gửi mã xác thực',
              isLoading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Quay lại Đăng nhập'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.text,
                textStyle: const TextStyle(
                  fontFamily: 'BeVietnamPro',
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodSwitch extends StatelessWidget {
  const _MethodSwitch({required this.method, required this.onChanged});

  final _RecoveryMethod method;
  final ValueChanged<_RecoveryMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(_RecoveryMethod value, IconData icon, String label) {
      final selected = value == method;
      final color = selected ? AppColors.primaryDark : AppColors.textSecondary;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: Material(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: selected ? null : () => onChanged(value),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          option(_RecoveryMethod.email, Icons.alternate_email, 'Email'),
          option(_RecoveryMethod.phone, Icons.phone, 'Số điện thoại'),
        ],
      ),
    );
  }
}

class _CountryPrefix extends StatelessWidget {
  const _CountryPrefix();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 20, right: 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('VN', style: TextStyle(fontSize: 12)),
          SizedBox(width: 6),
          Text('+84', style: TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice();

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontWeight: FontWeight.w700, color: AppColors.text);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 20, color: AppColors.primaryDark),
          SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'Mã gồm 6 chữ số được gửi đến '),
                  TextSpan(text: 'email đăng ký', style: bold),
                  TextSpan(text: ' của tài khoản và có hiệu lực trong '),
                  TextSpan(text: '10 phút', style: bold),
                  TextSpan(text: '.'),
                ],
              ),
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
