import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../state/auth_scope.dart';
import '../widgets/auth_parts.dart';
import '../widgets/auth_scaffold.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthScope.read(context).login(_email.text, _password.text);
      TextInput.finishAutofillContext();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, AppRouter.home, (_) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.isUnauthorized
            ? 'Email hoặc mật khẩu không đúng, hoặc tài khoản đã bị khóa.'
            : e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Đăng nhập',
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 8),
              const _LoginLogo(),
              const SizedBox(height: 10),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text.rich(
                    TextSpan(
                      text: 'Food',
                      children: [
                        TextSpan(
                          text: 'Hub',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ],
                    ),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(width: 6),
                  PillLabel('VN'),
                ],
              ),
              const SizedBox(height: 2),
              const AuthHeading(
                title: 'Chào mừng trở lại!',
                subtitle:
                    'Đăng nhập để tiếp tục khám phá hàng ngàn món ngon gần bạn',
              ),
              const SizedBox(height: 20),
              AppTextField(
                label: 'Email',
                hint: 'vidu@email.com',
                icon: Icons.mail_outline,
                controller: _email,
                validator: Validators.email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Mật khẩu',
                hint: 'Nhập mật khẩu',
                icon: Icons.lock_outline,
                isPassword: true,
                controller: _password,
                validator: (value) =>
                    Validators.required(value, 'Vui lòng nhập mật khẩu'),
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: _submit,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRouter.forgotPassword),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.text,
                    padding: EdgeInsets.zero,
                    textStyle: const TextStyle(
                      fontFamily: 'BeVietnamPro',
                      fontSize: 13,
                    ),
                  ),
                  child: const Text('Quên mật khẩu?'),
                ),
              ),
              const SizedBox(height: 10),
              if (_error != null) ErrorMessage(_error!),
              PrimaryButton(
                label: 'Đăng nhập',
                isLoading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 24),
              const InfoCard(
                icon: Icons.moped_outlined,
                iconBackground: AppColors.success,
                iconColor: AppColors.onSuccess,
                title: 'Giao siêu nhanh 20 phút',
                subtitle: 'Hàng ngàn ưu đãi Freeship đang chờ bạn',
              ),
              const SizedBox(height: 32),
              AuthSwitchLink(
                question: 'Chưa có tài khoản?',
                action: 'Đăng ký ngay',
                onTap: () => Navigator.pushNamed(context, AppRouter.register),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginLogo extends StatelessWidget {
  const _LoginLogo();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      clipBehavior: Clip.none,
      children: [
        BrandMark(size: 56, halo: true),
        Positioned(
          right: -2,
          bottom: 2,
          child: CircleAvatar(
            radius: 13,
            backgroundColor: Colors.white,
            child: Icon(Icons.favorite, size: 16, color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}
