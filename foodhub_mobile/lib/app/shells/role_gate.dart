import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/state/auth_scope.dart';
import '../../shared/enums/user_role.dart';
import '../router.dart';
import '../theme.dart';

/// Chỉ cho người đã đăng nhập và có [role] xem [child].
///
/// Đây chỉ là lớp bảo vệ giao diện: máy chủ vẫn kiểm tra quyền ở từng API.
class RoleGate extends StatelessWidget {
  const RoleGate({super.key, required this.role, required this.child});

  final UserRole role;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.watch(context).user;
    // Chưa đăng nhập: FoodHubApp đang chuyển về trang chào mừng.
    if (user == null) return const Scaffold(body: SizedBox.shrink());
    if (user.hasRole(role)) return child;
    return _AccessDenied(ownRole: user.primaryRole);
  }
}

class _AccessDenied extends StatelessWidget {
  const _AccessDenied({required this.ownRole});

  final UserRole? ownRole;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.primarySoft,
                  child: Icon(
                    Icons.lock_outline,
                    size: 34,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Bạn không có quyền truy cập',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  ownRole == null
                      ? 'Tài khoản chưa được cấp vai trò mà ứng dụng hỗ trợ. Vui lòng liên hệ CSKH.'
                      : 'Chức năng này không thuộc quyền của tài khoản ${ownRole!.label.toLowerCase()}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                if (ownRole != null)
                  FilledButton(
                    onPressed: () => AppRouter.openHome(context),
                    child: const Text('Về trang của tôi'),
                  )
                else
                  FilledButton(
                    onPressed: () => AuthScope.read(context).logout(),
                    child: const Text('Đăng xuất'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
