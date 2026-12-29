import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/state/auth_scope.dart';
import '../../features/shipper/data/api/api_shipper_repository.dart';
import '../../features/shipper/data/models/shipper_event.dart';
import '../../features/shipper/data/models/shipper_profile.dart';
import '../../features/shipper/data/repositories/shipper_repository.dart';
import '../../features/shipper/presentation/pages/available_tasks_page.dart';
import '../../features/shipper/presentation/pages/earnings_page.dart';
import '../../features/shipper/presentation/pages/shipper_dashboard_page.dart';
import '../../features/shipper/presentation/pages/shipper_profile_page.dart';
import '../../features/shipper/presentation/widgets/application_view.dart';
import '../../features/shipper/presentation/widgets/offline_banner.dart';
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
      widget.repository ?? ApiShipperRepository.of(AuthScope.read(context));
  late final StreamSubscription<ShipperEvent> _events;
  late final _profile = DataLoader<ShipperProfile>(_repository.profile);
  _Section _section = _Section.dashboard;

  /// Đang ở màn hình hồ sơ; giữ đến khi shipper bấm "Bắt đầu nhận đơn".
  bool _showApplication = true;
  bool _isFirstLoad = true;

  @override
  void initState() {
    super.initState();
    _events = _repository.events.listen(_onEvent);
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
    _events.cancel();
    _profile.dispose();
    if (widget.repository == null) _repository.dispose();
    super.dispose();
  }

  void _onEvent(ShipperEvent event) {
    switch (event) {
      // Tab "Đơn mới" tự tải lại nên không cần nhắc.
      case TaskAdded() when _section != _Section.tasks:
        _notify(
          'Đơn mới từ ${event.restaurantName}',
          SnackBarAction(label: 'Xem', onPressed: _showTasks),
        );
      case DeliveryChanged(isReady: true):
        _notify('Đơn ${event.orderCode}: món đã sẵn sàng để lấy');
      case DeliveryChanged(isCancelled: true):
        _notify('Đơn ${event.orderCode} đã bị hủy');
      case _:
    }
  }

  void _notify(String message, [SnackBarAction? action]) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  /// Thông báo có thể hiện khi đang mở chi tiết đơn, nên đóng các trang phía trên trước.
  void _showTasks() {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _open(_Section.tasks);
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
