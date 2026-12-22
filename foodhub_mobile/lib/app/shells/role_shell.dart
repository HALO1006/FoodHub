import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/state/auth_scope.dart';
import '../../shared/enums/user_role.dart';
import '../theme.dart';

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Khung chính của từng vai trò, với thanh điều hướng dưới theo thiết kế.
/// Các tab chưa làm hiển thị "đang phát triển"; tab cuối là tài khoản.
class RoleShell extends StatefulWidget {
  const RoleShell({super.key, required this.role});

  final UserRole role;

  static String titleOf(UserRole role) => switch (role) {
    UserRole.customer => 'FoodHub',
    UserRole.restaurant => 'FoodHub Nhà hàng',
    UserRole.shipper => 'FoodHub Tài xế',
    UserRole.admin => 'FoodHub Quản trị',
  };

  static List<_Tab> _tabsOf(UserRole role) => switch (role) {
    UserRole.customer => const [
      _Tab('Trang chủ', Icons.home_outlined, Icons.home),
      _Tab('Đơn hàng', Icons.receipt_long_outlined, Icons.receipt_long),
      _Tab('Yêu thích', Icons.favorite_border, Icons.favorite),
    ],
    UserRole.restaurant => const [
      _Tab('Đơn hàng', Icons.receipt_long_outlined, Icons.receipt_long),
      _Tab('Thực đơn', Icons.restaurant_menu_outlined, Icons.restaurant_menu),
      _Tab('Báo cáo', Icons.bar_chart_outlined, Icons.bar_chart),
    ],
    UserRole.shipper => const [
      _Tab('Hoạt động', Icons.two_wheeler_outlined, Icons.two_wheeler),
      _Tab(
        'Thu nhập',
        Icons.account_balance_wallet_outlined,
        Icons.account_balance_wallet,
      ),
      _Tab('Hiệu suất', Icons.insights_outlined, Icons.insights),
    ],
    UserRole.admin => const [
      _Tab('Tổng quan', Icons.dashboard_outlined, Icons.dashboard),
      _Tab('Đơn hàng', Icons.receipt_long_outlined, Icons.receipt_long),
      _Tab('Đối tác', Icons.storefront_outlined, Icons.storefront),
    ],
  };

  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ...RoleShell._tabsOf(widget.role),
      const _Tab('Tài khoản', Icons.person_outline, Icons.person),
    ];
    final accountIndex = tabs.length - 1;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          _index == accountIndex ? 'Tài khoản' : RoleShell.titleOf(widget.role),
        ),
      ),
      body: IndexedStack(
        index: _index,
        children: [
          for (final tab in tabs.take(accountIndex)) _ComingSoon(tab: tab),
          const _AccountTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primarySoft,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          for (final tab in tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon, color: AppColors.primary),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.tab});

  final _Tab tab;

  @override
  Widget build(BuildContext context) {
    final name = AuthScope.watch(context).user?.fullName ?? '';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Xin chào, $name',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.primarySoft,
              child: Icon(tab.icon, size: 30, color: AppColors.primaryDark),
            ),
            const SizedBox(height: 12),
            Text(
              'Màn hình "${tab.label}" đang được phát triển',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountTab extends StatelessWidget {
  const _AccountTab();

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
        OutlinedButton.icon(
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
        ),
      ],
    );
  }
}
