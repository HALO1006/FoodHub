import 'package:material_ui/material_ui.dart';

import '../../features/admin/data/api/api_admin_repository.dart';
import '../../features/admin/data/models/admin_restaurant.dart';
import '../../features/admin/data/models/admin_user.dart';
import '../../features/admin/data/repositories/admin_repository.dart';
import '../../features/admin/presentation/pages/category_list_page.dart';
import '../../features/admin/presentation/pages/customer_list_page.dart';
import '../../features/admin/presentation/pages/dashboard_page.dart';
import '../../features/admin/presentation/pages/order_list_page.dart';
import '../../features/admin/presentation/pages/partner_list_page.dart';
import '../../features/admin/presentation/pages/report_page.dart';
import '../../features/admin/presentation/pages/voucher_list_page.dart';
import '../../features/admin/presentation/state/admin_section.dart';
import '../../features/admin/presentation/state/partner_spec.dart';
import '../../features/auth/presentation/state/auth_scope.dart';
import '../theme.dart';
import 'account_tab.dart';

/// Khung quản trị: thanh điều hướng dưới trên điện thoại, thanh bên trên màn hình rộng.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key, this.repository});

  /// Chỉ truyền vào khi test.
  final AdminRepository? repository;

  static const double wideBreakpoint = 900;

  /// Số mục nằm trên thanh dưới; các mục còn lại nằm trong "Thêm".
  static const int _primaryCount = 4;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  // Nơi duy nhất chọn nguồn dữ liệu của giao diện quản trị.
  late final AdminRepository _repository =
      widget.repository ?? ApiAdminRepository(AuthScope.read(context).api);
  AdminSection _section = AdminSection.dashboard;
  bool _startWithPending = false;

  void _open(AdminSection section, {bool pending = false}) => setState(() {
    _section = section;
    _startWithPending = pending;
  });

  Future<void> _openMore() async {
    final section = await showModalBottomSheet<AdminSection>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final section in AdminSection.values.skip(
                AdminShell._primaryCount,
              ))
                ListTile(
                  leading: Icon(section.icon),
                  title: Text(section.label),
                  selected: section == _section,
                  onTap: () => Navigator.pop(context, section),
                ),
            ],
          ),
        ),
      ),
    );
    if (section != null && mounted) _open(section);
  }

  Widget _buildSection() => switch (_section) {
    AdminSection.dashboard => DashboardPage(
      repository: _repository,
      onOpenSection: _open,
    ),
    AdminSection.orders => OrderListPage(repository: _repository),
    AdminSection.restaurants =>
      PartnerListPage<AdminRestaurant, RestaurantStatus>(
        spec: RestaurantSpec(_repository),
        startWithPending: _startWithPending,
      ),
    AdminSection.shippers => PartnerListPage<Shipper, UserStatus>(
      spec: ShipperSpec(_repository),
      startWithPending: _startWithPending,
    ),
    AdminSection.customers => CustomerListPage(repository: _repository),
    AdminSection.categories => CategoryListPage(repository: _repository),
    AdminSection.vouchers => VoucherListPage(repository: _repository),
    AdminSection.reports => ReportPage(repository: _repository),
    AdminSection.account => const AccountTab(),
  };

  @override
  Widget build(BuildContext context) {
    final isWide =
        MediaQuery.sizeOf(context).width >= AdminShell.wideBreakpoint;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          _section == AdminSection.dashboard
              ? 'FoodHub Quản trị'
              : _section.label,
        ),
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isWide) ...[
            NavigationRail(
              extended: true,
              scrollable: true,
              minExtendedWidth: 200,
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.primarySoft,
              selectedIndex: _section.index,
              onDestinationSelected: (index) =>
                  _open(AdminSection.values[index]),
              destinations: [
                for (final section in AdminSection.values)
                  NavigationRailDestination(
                    icon: Icon(section.icon),
                    selectedIcon: Icon(
                      section.selectedIcon,
                      color: AppColors.primary,
                    ),
                    label: Text(section.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1, color: AppColors.divider),
          ],
          // Khóa giữ trạng thái của mục khi đổi giữa hai kiểu điều hướng.
          Expanded(key: ValueKey(_section), child: _buildSection()),
        ],
      ),
      bottomNavigationBar: isWide ? null : _buildBottomBar(),
    );
  }

  Widget _buildBottomBar() {
    const primaryCount = AdminShell._primaryCount;
    return NavigationBar(
      selectedIndex: _section.index.clamp(0, primaryCount),
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primarySoft,
      onDestinationSelected: (index) => index == primaryCount
          ? _openMore()
          : _open(AdminSection.values[index]),
      destinations: [
        for (final section in AdminSection.values.take(primaryCount))
          NavigationDestination(
            icon: Icon(section.icon),
            selectedIcon: Icon(section.selectedIcon, color: AppColors.primary),
            label: section.label,
          ),
        const NavigationDestination(
          icon: Icon(Icons.more_horiz),
          selectedIcon: Icon(Icons.more_horiz, color: AppColors.primary),
          label: 'Thêm',
        ),
      ],
    );
  }
}
