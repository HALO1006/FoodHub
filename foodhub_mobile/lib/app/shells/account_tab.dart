import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/state/auth_scope.dart';
import '../../features/shipper/data/models/shipper_profile.dart';
import '../../features/shipper/data/repositories/shipper_repository.dart';
import '../../features/shipper/data/sample/sample_shipper_repository.dart';
import '../../features/shipper/presentation/pages/application_page.dart';
import '../../shared/enums/user_role.dart';
import '../../shared/widgets/app_parts.dart';
import '../theme.dart';

/// Thông tin người đang đăng nhập và nút đăng xuất, dùng chung cho mọi vai trò.
class AccountTab extends StatelessWidget {
  const AccountTab({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.watch(context).user;
    if (user == null) return const SizedBox.shrink();
    final initial = user.fullName.trim().isEmpty
        ? '?'
        : user.fullName.trim().characters.first.toUpperCase();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary,
                foregroundImage: user.avatarUrl == null
                    ? null
                    : NetworkImage(user.avatarUrl!),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    if (user.phone != null)
                      Text(
                        user.phone!,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final role in user.roles)
                          Chip(
                            label: Text(role.label),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: AppColors.primarySoft,
                            side: BorderSide.none,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (user.hasRole(UserRole.customer) &&
            !user.hasRole(UserRole.shipper)) ...[
          const _ShipperSignUp(),
          const SizedBox(height: 16),
        ],
        const LogoutButton(),
      ],
    );
  }
}

/// Lối vào đăng ký Shipper dành cho khách hàng.
class _ShipperSignUp extends StatefulWidget {
  const _ShipperSignUp();

  @override
  State<_ShipperSignUp> createState() => _ShipperSignUpState();
}

class _ShipperSignUpState extends State<_ShipperSignUp> {
  // Nguồn dữ liệu của phần đăng ký; giữ lại để mở lần sau vẫn thấy hồ sơ đã gửi.
  final ShipperRepository _repository = SampleShipperRepository(
    application: ApplicationStatus.none,
  );

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ApplicationPage(repository: _repository),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.two_wheeler, color: AppColors.primaryDark),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Đăng ký làm Shipper',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

/// Nút đăng xuất kèm hộp thoại xác nhận.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final auth = AuthScope.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text('Bạn sẽ cần đăng nhập lại để tiếp tục sử dụng.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    // FoodHubApp đưa người dùng về trang chào mừng khi phiên kết thúc.
    if (confirmed == true) await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _confirmLogout(context),
      icon: const Icon(Icons.logout),
      label: const Text('Đăng xuất'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.error,
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: AppColors.divider),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
      ),
    );
  }
}
