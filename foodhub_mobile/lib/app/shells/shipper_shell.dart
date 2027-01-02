import 'package:material_ui/material_ui.dart';

import '../../features/shipper/data/models/shipper_profile.dart';
import '../../features/shipper/data/repositories/shipper_repository.dart';
import '../../features/shipper/data/sample/sample_shipper_repository.dart';
import '../../features/shipper/presentation/pages/available_tasks_page.dart';
import '../../features/shipper/presentation/pages/earnings_page.dart';
import '../../features/shipper/presentation/pages/shipper_dashboard_page.dart';
import '../../features/shipper/presentation/pages/shipper_profile_page.dart';
import '../../features/shipper/presentation/widgets/application_view.dart';
import '../../features/shipper/presentation/widgets/offline_banner.dart';
import '../../shared/enums/application_status.dart';
import '../../shared/state/loader.dart';
import '../theme.dart';
import 'account_tab.dart';

enum _Section {
  dashboard(
    'Hoạt động',
    'FoodHub Tài xế',
    Icons.two_wheeler_outlined,
    Icons.two_wheeler,
  ),
  tasks(
    'Đơn mới',
    'Đơn có thể nhận',
    Icons.receipt_long_outlined,
    Icons.receipt_long,
  ),
  earnings(
    'Thu nhập',
    'Thu nhập',
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet,
  ),
  account('Tài khoản', 'Tài khoản', Icons.person_outline, Icons.person);

  const _Section(this.label, this.title, this.icon, this.selectedIcon);

  final String label;
  final String title;
  final IconData icon;
  final IconData selectedIcon;
}

/// Khung Shipper. Hồ sơ chưa được duyệt thì chỉ thấy trạng thái hồ sơ.
class ShipperShell extends StatefulWidget {
  const ShipperShell({super.key, this.repository});

  /// Chỉ truyền vào khi test.
  final ShipperRepository? repository;

  @override
  State<ShipperShell> createState() => _ShipperShellState();
}

class _ShipperShellState extends State<ShipperShell> {
  // Nơi chọn nguồn dữ liệu của khung Shipper.
  late final ShipperRepository _repository =
      widget.repository ?? SampleShipperRepository();
  late final _profile = DataLoader<ShipperProfile>(_repository.profile);
  _Section _section = _Section.dashboard;

  /// Đang ở màn hình hồ sơ; giữ đến khi shipper bấm "Bắt đầu nhận đơn".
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
    _Section.dashboard => ShipperDashboardPage(
      repository: _repository,
      onFindTasks: () => _open(_Section.tasks),
    ),
    _Section.tasks => AvailableTasksPage(repository: _repository),
    _Section.earnings => EarningsPage(repository: _repository),
    _Section.account => ShipperProfilePage(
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
        body: OfflineBanner(
          isOnline: _repository.isOnline,
          child: ApplicationView(
            repository: _repository,
            loader: _profile,
            approvedMessage: 'Chúc mừng! Bạn có thể nhận đơn ngay bây giờ.',
            approvedAction: 'Bắt đầu nhận đơn',
            onApproved: () => setState(() => _showApplication = false),
          ),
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
      body: OfflineBanner(
        isOnline: _repository.isOnline,
        child: _buildSection(),
      ),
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
