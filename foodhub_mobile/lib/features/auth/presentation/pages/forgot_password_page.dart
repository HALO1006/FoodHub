import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../widgets/auth_parts.dart';
import '../widgets/auth_scaffold.dart';

enum _RecoveryMethod { phone, email }

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  _RecoveryMethod _method = _RecoveryMethod.phone;

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    // TODO: email gọi POST /auth/forgot-password; backend chưa hỗ trợ OTP qua điện thoại.
    showNotConnected(context);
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
            const _RecoveryIcon(),
            const SizedBox(height: 10),
            const AuthHeading(
              title: 'Quên mật khẩu?',
              subtitle: 'Đừng lo lắng! Nhập số điện thoại hoặc email liên kết với tài khoản FoodHub để nhận mã xác thực đặt lại mật khẩu.',
            ),
            const SizedBox(height: 20),
            _MethodSwitch(
              method: _method,
              onChanged: (method) => setState(() {
                _formKey.currentState?.reset();
                _method = method;
              }),
            ),
            const SizedBox(height: 24),
            if (byPhone)
              AppTextField(
                key: const ValueKey('phone'),
                label: 'Số điện thoại đăng ký',
                hint: '0912 345 678',
                labelTrailing: const _OtpHint(),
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
            _Notice(byPhone: byPhone),
            const SizedBox(height: 22),
            PrimaryButton(
              label: byPhone ? 'Gửi mã xác thực OTP' : 'Gửi hướng dẫn',
              onPressed: _submit,
            ),
            const SizedBox(height: 22),
            const _HotlinePill(),
            const SizedBox(height: 16),
            InfoCard(
              color: AppColors.surface,
              icon: Icons.support_agent,
              iconBackground: AppColors.amberSoft,
              iconColor: AppColors.text,
              title: 'Không còn dùng số này?',
              subtitle: 'Hỗ trợ khôi phục tài khoản trong 5 phút',
              trailing: _HelpButton(onTap: () => showNotConnected(context)),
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

class _RecoveryIcon extends StatelessWidget {
  const _RecoveryIcon();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primarySoft, width: 3),
          ),
          child: const Icon(
            Icons.lock_reset,
            size: 42,
            color: AppColors.primary,
          ),
        ),
        const Positioned(
          right: -8,
          bottom: -2,
          child: CircleAvatar(
            radius: 15,
            backgroundColor: AppColors.success,
            child: Icon(
              Icons.verified_user_outlined,
              size: 16,
              color: AppColors.onSuccess,
            ),
          ),
        ),
      ],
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
          option(_RecoveryMethod.phone, Icons.phone, 'Số điện thoại'),
          option(_RecoveryMethod.email, Icons.alternate_email, 'Email'),
        ],
      ),
    );
  }
}

class _OtpHint extends StatelessWidget {
  const _OtpHint();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.bolt, size: 14, color: AppColors.primaryDark),
        SizedBox(width: 2),
        Text(
          'Nhận OTP qua SMS / Zalo',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.primaryDark,
          ),
        ),
      ],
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
  const _Notice({required this.byPhone});

  final bool byPhone;

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontWeight: FontWeight.w700, color: AppColors.text);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 20,
            color: AppColors.primaryDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: byPhone
                    ? const [
                        TextSpan(text: 'Mã OTP sẽ có hiệu lực trong vòng '),
                        TextSpan(text: '60 giây', style: bold),
                        TextSpan(
                          text: ' và chỉ gửi đến số điện thoại đã được xác thực trước đó trên ứng dụng.',
                        ),
                      ]
                    : const [
                        TextSpan(
                          text: 'Hướng dẫn đặt lại mật khẩu có hiệu lực trong ',
                        ),
                        TextSpan(text: '15 phút', style: bold),
                        TextSpan(text: ' và chỉ gửi đến email đã đăng ký.'),
                      ],
              ),
              style: const TextStyle(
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

class _HotlinePill extends StatelessWidget {
  const _HotlinePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text.rich(
        TextSpan(
          text: 'Gặp trở ngại khi lấy lại mật khẩu?  ',
          children: [
            TextSpan(
              text: 'Gọi CSKH 1900 1234',
              style: TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
      ),
    );
  }
}

class _HelpButton extends StatelessWidget {
  const _HelpButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: AppColors.mutedDark,
          foregroundColor: AppColors.primaryDark,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontFamily: 'BeVietnamPro',
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        child: const Text('Trợ giúp', textAlign: TextAlign.center),
      ),
    );
  }
}
