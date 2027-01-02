import 'package:material_ui/material_ui.dart';

import '../../features/restaurant_owner/data/models/restaurant_profile.dart';
import '../../features/restaurant_owner/data/repositories/restaurant_owner_repository.dart';
import '../../features/restaurant_owner/data/sample/sample_restaurant_owner_repository.dart';
import '../../features/restaurant_owner/presentation/pages/menu_page.dart';
import '../../features/restaurant_owner/presentation/pages/restaurant_dashboard_page.dart';
import '../../features/restaurant_owner/presentation/pages/restaurant_info_page.dart';
import '../../features/restaurant_owner/presentation/pages/restaurant_orders_page.dart';
import '../../features/restaurant_owner/presentation/pages/restaurant_report_page.dart';
import '../../features/restaurant_owner/presentation/widgets/restaurant_application_view.dart';
import '../../shared/enums/application_status.dart';
import '../../shared/state/loader.dart';
import '../theme.dart';
import 'account_tab.dart';

enum _Section {
  dashboard(
    'Tổng quan',
    'FoodHub Nhà hàng',
    Icons.storefront_outlined,
    Icons.storefront,
  ),
  orders(
    'Đơn hàng',
    'Đơn hàng',
    Icons.receipt_long_outlined,
    Icons.receipt_long,
  ),
  menu(
    'Thực đơn',
    'Thực đơn',
    Icons.restaurant_menu_outlined,
    Icons.restaurant_menu,
  ),
  report('Báo cáo', 'Báo cáo', Icons.bar_chart_outlined, Icons.bar_chart),
  info('Quán', 'Nhà hàng của tôi', Icons.settings_outlined, Icons.settings);

  const _Section(this.label, this.title, this.icon, this.selectedIcon);

  final String label;
  final String title;
  final IconData icon;
  final IconData selectedIcon;
}

/// Khung nhà hàng. Hồ sơ chưa được duyệt thì chỉ thấy phần đăng ký.
class RestaurantShell extends StatefulWidget {
  const RestaurantShell({super.key, this.repository});

  /// Chỉ truyền vào khi test.
  final RestaurantOwnerRepository? repository;

  @override
  State<RestaurantShell> createState() => _RestaurantShellState();
}

class _RestaurantShellState extends State<RestaurantShell> {
  // Nơi chọn nguồn dữ liệu của khung nhà hàng.
  late final RestaurantOwnerRepository _repository =
      widget.repository ?? SampleRestaurantOwnerRepository();
  late final _profile = DataLoader<RestaurantProfile>(_repository.profile);
  _Section _section = _Section.dashboard;

  /// Đang ở màn hình hồ sơ; giữ đến khi chủ quán bấm "Vào trang quản lý".
  bool _showApplication = true;
  bool _isFirstLoad = true;

  @override
  void initState() {
    super.initState();
    _profile
      ..addListener(_onProfileChanged)
      ..load();
  }

  void _onProfileChanged() {
    final profile = _profile.data;
    if (profile == null || !_isFirstLoad) return;
    _isFirstLoad = false;
    // Hồ sơ đã duyệt từ trước thì vào thẳng trang chính.
    if (profile.status == ApplicationStatus.approved) {
      setState(() => _showApplication = false);
    }
  }

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  void _open(_Section section) => setState(() => _section = section);

  Widget _buildSection() => switch (_section) {
    _Section.dashboard => RestaurantDashboardPage(
      repository: _repository,
      onOpenOrders: () => _open(_Section.orders),
      onOpenReport: () => _open(_Section.report),
    ),
    _Section.orders => RestaurantOrdersPage(repository: _repository),
    _Section.menu => MenuPage(repository: _repository),
    _Section.report => RestaurantReportPage(repository: _repository),
    _Section.info => RestaurantInfoPage(
      repository: _repository,
      footer: const LogoutButton(),
    ),
  };

  @override
  Widget build(BuildContext context) {
    if (_showApplication) {
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(_Section.dashboard.title),
        ),
        body: RestaurantApplicationView(
          repository: _repository,
          loader: _profile,
          approvedMessage: 'Chúc mừng! Bạn có thể đăng món và nhận đơn.',
          approvedAction: 'Vào trang quản lý',
          onApproved: () => setState(() => _showApplication = false),
        ),
        bottomNavigationBar: const SafeArea(
          minimum: EdgeInsets.all(16),
          child: LogoutButton(),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(_section.title),
      ),
      body: _buildSection(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _section.index,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primarySoft,
        onDestinationSelected: (index) => _open(_Section.values[index]),
        destinations: [
          for (final section in _Section.values)
            NavigationDestination(
              icon: Icon(section.icon),
              selectedIcon: Icon(
                section.selectedIcon,
                color: AppColors.primary,
              ),
              label: section.label,
            ),
        ],
      ),
    );
  }
}
