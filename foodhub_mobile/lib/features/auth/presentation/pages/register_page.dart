import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/password_reset.dart';
import '../../data/models/register_request.dart';
import '../state/auth_scope.dart';
import '../widgets/auth_parts.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/social_login.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> with SocialLogin {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late final _openDocument = TapGestureRecognizer()
    ..onTap = () => showNotConnected(context);
  bool _accepted = true;
  bool _loading = false;
  String? _error;

  /// Lỗi theo tên trường của API: fullName, phone, email, password.
  Map<String, String> _fieldErrors = const {};

  static const _formFields = {'fullName', 'phone', 'email', 'password'};

  @override
  void initState() {
    super.initState();
    // Thanh độ mạnh cập nhật theo từng ký tự.
    _password.addListener(() => setState(() {}));
  }

  @override
  void onSocialStart() => setState(() => _error = null);

  @override
  void dispose() {
    for (final controller in [_name, _phone, _email, _password, _confirm]) {
      controller.dispose();
    }
    _openDocument.dispose();
    super.dispose();
  }

  void _clearFieldError(String field) {
    if (!_fieldErrors.containsKey(field)) return;
    setState(() => _fieldErrors = {..._fieldErrors}..remove(field));
  }

  void _showError(ApiException e) {
    final fieldErrors = switch (e.code) {
      'EMAIL_EXISTS' => {'email': e.message},
      'PHONE_EXISTS' => {'phone': e.message},
      _ => {
        for (final entry in e.fieldErrors.entries)
          if (_formFields.contains(entry.key)) entry.key: entry.value,
      },
    };
    setState(() {
      _loading = false;
      _fieldErrors = fieldErrors;
      _error = fieldErrors.isEmpty ? e.message : null;
    });
  }

  Future<void> _submit() async {
    if (_loading || socialBusy) return;
    // Lỗi cũ của máy chủ không được chặn lần gửi mới.
    if (_fieldErrors.isNotEmpty) {
      setState(() => _fieldErrors = const {});
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (!_accepted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Bạn cần đồng ý với điều khoản để đăng ký'),
          ),
        );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    final email = _email.text.trim().toLowerCase();
    try {
      await AuthScope.read(context).register(
        RegisterRequest(
          fullName: _name.text.trim(),
          phone: Validators.normalizePhone(_phone.text),
          email: email,
          password: _password.text,
        ),
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRouter.login,
        ModalRoute.withName(AppRouter.welcome),
        arguments: LoginArgs(
          identifier: email,
          message: 'Đăng ký thành công! Hãy đăng nhập để bắt đầu.',
        ),
      );
    } on ApiException catch (e) {
      if (mounted) _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(
      color: AppColors.primary,
      fontWeight: FontWeight.w500,
    );
    return AuthScaffold(
      title: 'Đăng ký',
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            const Stack(
              children: [
                BrandMark(),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: PillLabel('VN', color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const PillLabel(
              'FoodHub Việt Nam',
              icon: Icons.verified,
              fontSize: 13,
            ),
            const SizedBox(height: 8),
            const AuthHeading(
              title: 'Tạo tài khoản mới',
              subtitle: 'Đăng ký thành viên để nhận ngay ưu đãi giảm 30% và hàng ngàn voucher freeship',
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Họ và tên',
              hint: 'Nguyễn Văn A',
              icon: Icons.person_outline,
              controller: _name,
              serverError: _fieldErrors['fullName'],
              onChanged: (_) => _clearFieldError('fullName'),
              validator: (value) =>
                  Validators.required(value, 'Vui lòng nhập họ và tên'),
              keyboardType: TextInputType.name,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Số điện thoại',
              hint: '0901 234 567',
              icon: Icons.smartphone,
              controller: _phone,
              serverError: _fieldErrors['phone'],
              onChanged: (_) => _clearFieldError('phone'),
              validator: Validators.phone,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Email',
              hint: 'vidu@email.com',
              icon: Icons.mail_outline,
              controller: _email,
              serverError: _fieldErrors['email'],
              onChanged: (_) => _clearFieldError('email'),
              validator: Validators.email,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Mật khẩu',
              hint: 'Ít nhất 8 ký tự, có chữ và số',
              icon: Icons.lock_outline,
              isPassword: true,
              controller: _password,
              serverError: _fieldErrors['password'],
              onChanged: (_) => _clearFieldError('password'),
              validator: Validators.newPassword,
            ),
            if (_password.text.isNotEmpty) ...[
              const SizedBox(height: 10),
              PasswordStrengthMeter(password: _password.text),
            ],
            const SizedBox(height: 14),
            AppTextField(
              label: 'Xác nhận mật khẩu',
              hint: 'Nhập lại mật khẩu',
              icon: Icons.verified_user_outlined,
              isPassword: true,
              controller: _confirm,
              validator: (value) => value == _password.text
                  ? null
                  : 'Mật khẩu nhập lại không khớp',
              textInputAction: TextInputAction.done,
              onSubmitted: _submit,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: Checkbox(
                    semanticLabel: 'Đồng ý với điều khoản',
                    value: _accepted,
                    onChanged: (value) =>
                        setState(() => _accepted = value ?? false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Tôi đồng ý với ',
                      children: [
                        TextSpan(
                          text: 'Điều khoản dịch vụ',
                          style: link,
                          recognizer: _openDocument,
                        ),
                        const TextSpan(text: ' và '),
                        TextSpan(
                          text: 'Chính sách bảo mật',
                          style: link,
                          recognizer: _openDocument,
                        ),
                        const TextSpan(text: ' của FoodHub'),
                      ],
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if ((_error ?? socialError) != null)
              ErrorMessage((_error ?? socialError)!),
            PrimaryButton(
              label: 'Đăng ký ngay',
              isLoading: _loading,
              onPressed: socialBusy ? null : _submit,
            ),
            const SizedBox(height: 18),
            const OrDivider(),
            const SizedBox(height: 18),
            SocialLoginButtons(
              loading: socialLoading,
              enabled: !_loading,
              onSelected: signInWith,
            ),
            const SizedBox(height: 22),
            const InfoCard(
              color: AppColors.primarySoft,
              icon: Icons.card_giftcard,
              iconBackground: Colors.white,
              iconColor: AppColors.primary,
              title: 'Quà chào mừng bạn mới',
              subtitle: 'Tặng voucher 50.000đ cho lần đặt đầu tiên',
              subtitleMaxLines: 1,
              subtitleSize: 13.5,
              titleTrailing: _HotLabel(),
            ),
            const SizedBox(height: 18),
            AuthSwitchLink(
              question: 'Đã có tài khoản?',
              action: 'Đăng nhập ngay',
              onTap: () => Navigator.maybePop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _HotLabel extends StatelessWidget {
  const _HotLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Text(
        'HOT',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
