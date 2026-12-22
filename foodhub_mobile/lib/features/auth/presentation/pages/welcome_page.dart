import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../shared/widgets/error_message.dart';
import '../widgets/auth_parts.dart';
import '../widgets/google_login.dart';

/// Màn hình đầu tiên khi chưa đăng nhập.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> with GoogleLogin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 48,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const _Hero(),
                      const SizedBox(height: 28),
                      Column(
                        children: [
                          if (googleError != null) ErrorMessage(googleError!),
                          FilledButton(
                            onPressed: googleLoading
                                ? null
                                : () => Navigator.pushNamed(
                                    context,
                                    AppRouter.login,
                                  ),
                            child: const Text('Đăng nhập'),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: googleLoading
                                ? null
                                : () => Navigator.pushNamed(
                                    context,
                                    AppRouter.register,
                                  ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primaryDark,
                              minimumSize: const Size.fromHeight(48),
                              side: const BorderSide(
                                color: AppColors.primary,
                                width: 1.2,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radius,
                                ),
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'BeVietnamPro',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('Tạo tài khoản mới'),
                          ),
                          const SizedBox(height: 20),
                          const OrDivider(),
                          const SizedBox(height: 20),
                          GoogleSignInButton(
                            isLoading: googleLoading,
                            onPressed: signInWithGoogle,
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Bằng việc tiếp tục, bạn đồng ý với Điều khoản dịch vụ và Chính sách bảo mật của FoodHub.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SizedBox(height: 12),
        BrandMark(size: 72, halo: true),
        SizedBox(height: 14),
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
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 6),
        Text(
          'Món ngon gần bạn, giao tận nơi trong vài phút',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
        SizedBox(height: 28),
        _Feature(
          icon: Icons.ramen_dining_outlined,
          title: 'Hàng ngàn quán ngon',
          subtitle: 'Từ phở, cơm tấm đến trà sữa quanh bạn',
        ),
        SizedBox(height: 12),
        _Feature(
          icon: Icons.moped_outlined,
          title: 'Giao nhanh, theo dõi trực tiếp',
          subtitle: 'Biết tài xế đang ở đâu trong suốt hành trình',
        ),
        SizedBox(height: 12),
        _Feature(
          icon: Icons.verified_user_outlined,
          title: 'Thanh toán an toàn',
          subtitle: 'Tiền mặt hoặc ví điện tử, minh bạch từng đơn',
        ),
      ],
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      color: AppColors.surface,
      icon: icon,
      iconBackground: AppColors.primarySoft,
      iconColor: AppColors.primaryDark,
      title: title,
      subtitle: subtitle,
    );
  }
}
