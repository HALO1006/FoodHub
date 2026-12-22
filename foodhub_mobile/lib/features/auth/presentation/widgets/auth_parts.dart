import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/validators.dart';

/// Biểu tượng tô phở của FoodHub trên nền tròn màu cam.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 80, this.halo = false});

  final double size;
  final bool halo;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.ramen_dining, size: size * 0.52, color: Colors.white),
    );
    if (!halo) return mark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: Color(0xFFFAD2C4),
        shape: BoxShape.circle,
      ),
      child: mark,
    );
  }
}

/// Nhãn nhỏ bo tròn, ví dụ "VN".
class PillLabel extends StatelessWidget {
  const PillLabel(
    this.text, {
    super.key,
    this.color = AppColors.primarySoft,
    this.icon,
    this.fontSize = 11,
  });

  final String text;
  final Color color;
  final IconData? icon;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 4),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class AuthHeading extends StatelessWidget {
  const AuthHeading({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Thẻ thông tin: biểu tượng tròn, tiêu đề, mô tả.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.color = AppColors.field,
    this.titleTrailing,
    this.trailing,
    this.subtitleMaxLines,
    this.subtitleSize = 12,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color color;
  final Widget? titleTrailing;
  final Widget? trailing;
  final int? subtitleMaxLines;
  final double subtitleSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: iconBackground,
            child: Icon(icon, size: 21, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    ?titleTrailing,
                  ],
                ),
                Text(
                  subtitle,
                  maxLines: subtitleMaxLines,
                  overflow: subtitleMaxLines == null
                      ? null
                      : TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: subtitleSize,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

/// "Chưa có tài khoản? Đăng ký ngay"
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          question,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            textStyle: const TextStyle(
              fontFamily: 'BeVietnamPro',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

/// Giao diện chưa nối API: báo rõ thay vì giả vờ thành công.
void showNotConnected(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Chức năng chưa được kết nối máy chủ')),
    );
}

/// Đường kẻ có chữ "hoặc" ở giữa.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.mutedDark)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'hoặc',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
        Expanded(child: Divider(color: AppColors.mutedDark)),
      ],
    );
  }
}

/// Nút "Tiếp tục với Google" theo hướng dẫn nhận diện của Google: nền trắng, viền xám.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => _SocialButton(
    mark: const _GoogleMark(),
    label: 'Tiếp tục với Google',
    isLoading: isLoading,
    onPressed: onPressed,
  );
}

class GithubSignInButton extends StatelessWidget {
  const GithubSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => _SocialButton(
    mark: const FaIcon(
      FontAwesomeIcons.github,
      size: 22,
      color: Color(0xFF181717),
    ),
    label: 'Tiếp tục với GitHub',
    isLoading: isLoading,
    onPressed: onPressed,
  );
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.mark,
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final Widget mark;
  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.text,
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: AppColors.mutedDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        textStyle: const TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: isLoading
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                mark,
                const SizedBox(width: 10),
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
  }
}

/// Chữ "G" bốn màu của Google, vẽ bằng chữ để không cần thêm ảnh.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => const SweepGradient(
        colors: [
          Color(0xFFEA4335),
          Color(0xFFFBBC05),
          Color(0xFF34A853),
          Color(0xFF4285F4),
          Color(0xFFEA4335),
        ],
        stops: [0.0, 0.3, 0.55, 0.8, 1.0],
      ).createShader(bounds),
      child: const Text(
        'G',
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 22,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}

/// Thanh độ mạnh và danh sách tiêu chí của mật khẩu mới.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});

  final String password;

  static const _colors = [
    AppColors.mutedDark,
    AppColors.error,
    Color(0xFFF59E0B),
    Color(0xFF2E7D32),
    Color(0xFF1B6D24),
  ];

  @override
  Widget build(BuildContext context) {
    final strength = PasswordStrength(password);
    final level = strength.level;
    Widget rule(bool ok, String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: ok ? const Color(0xFF2E7D32) : AppColors.hint,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: ok ? AppColors.text : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      label: level == 0 ? null : 'Độ mạnh mật khẩu: ${strength.label}',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.field,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Độ mạnh mật khẩu',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                if (level > 0)
                  Text(
                    strength.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _colors[level],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 1; i <= 4; i++) ...[
                  if (i > 1) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 5,
                      decoration: BoxDecoration(
                        color: i <= level
                            ? _colors[level]
                            : AppColors.mutedDark,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            rule(strength.hasLength, 'Tối thiểu 8 ký tự'),
            rule(strength.hasLetter, 'Có ít nhất 1 chữ cái'),
            rule(strength.hasDigit, 'Có ít nhất 1 chữ số (0-9)'),
            rule(
              strength.hasUpperOrSymbol,
              'Nên có chữ in hoa hoặc ký tự đặc biệt (@, #, \$...)',
            ),
          ],
        ),
      ),
    );
  }
}

/// Thông báo kết quả bước trước, ví dụ "Đăng ký thành công".
class SuccessMessage extends StatelessWidget {
  const SuccessMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 20,
              color: AppColors.onSuccess,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.onSuccess,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Biểu tượng tròn ở đầu các màn hình khôi phục mật khẩu.
class AuthBadgeIcon extends StatelessWidget {
  const AuthBadgeIcon({super.key, required this.icon});

  final IconData icon;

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
          child: Icon(icon, size: 40, color: AppColors.primary),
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
