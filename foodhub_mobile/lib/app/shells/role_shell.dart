import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/state/auth_scope.dart';
import '../../shared/enums/user_role.dart';
import '../theme.dart';
import 'account_tab.dart';

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Khung chính của khách hàng và nhà hàng, với thanh điều hướng dưới theo thiết kế.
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
    // Dùng ShipperShell và AdminShell.
    UserRole.shipper || UserRole.admin => const [],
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
          const AccountTab(),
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
