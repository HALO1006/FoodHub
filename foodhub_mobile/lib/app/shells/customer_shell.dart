import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/state/auth_scope.dart';
import '../../features/customer/data/repositories/customer_repository.dart';
import '../../features/customer/data/sample/sample_customer_repository.dart';
import '../../features/customer/presentation/state/customer_store.dart';
import '../../features/customer/presentation/widgets/cart_bar.dart';
import '../../features/favorite/presentation/pages/favorites_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/notification/presentation/pages/notifications_page.dart';
import '../../features/order/presentation/pages/orders_page.dart';
import '../../features/profile/data/models/customer_profile.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../shared/models/photo.dart';
import '../../shared/state/loader.dart';
import '../theme.dart';
import 'account_tab.dart';

enum _Section {
  home('Trang chủ', 'FoodHub', Icons.home_outlined, Icons.home),
  orders(
    'Đơn hàng',
    'Đơn hàng của tôi',
    Icons.receipt_long_outlined,
    Icons.receipt_long,
  ),
  favorites(
    'Yêu thích',
    'Nhà hàng yêu thích',
    Icons.favorite_border,
    Icons.favorite,
  ),
  account('Tài khoản', 'Tài khoản của tôi', Icons.person_outline, Icons.person);

  const _Section(this.label, this.title, this.icon, this.selectedIcon);

  final String label;
  final String title;
  final IconData icon;
  final IconData selectedIcon;
}

/// Khung chính của khách hàng.
class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key, this.repository});

  /// Chỉ truyền vào khi test.
  final CustomerRepository? repository;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  late final CustomerStore _store;
  late final DataLoader<CustomerProfile> _profile;
  _Section _section = _Section.home;

  @override
  void initState() {
    super.initState();
    // Nơi chọn nguồn dữ liệu của khung khách hàng.
    final repository = widget.repository ?? _sampleRepository();
    _store = CustomerStore(repository)..load();
    _profile = DataLoader(repository.profile)..load();
  }

  /// Dữ liệu mẫu nhưng dùng tên và email của người đang đăng nhập.
  CustomerRepository _sampleRepository() {
    final user = AuthScope.read(context).user;
    return SampleCustomerRepository(
      profile: user == null
          ? null
          : CustomerProfile(
              fullName: user.fullName,
              email: user.email,
              phone: user.phone ?? '',
              avatar: user.avatarUrl == null
                  ? null
                  : Photo(url: user.avatarUrl),
            ),
    );
  }

  @override
  void dispose() {
    _store.dispose();
    _profile.dispose();
    super.dispose();
  }

  Widget _buildSection() => switch (_section) {
    _Section.home => ListenableBuilder(
      listenable: _profile,
      builder: (context, _) =>
          HomePage(store: _store, userName: _profile.data?.fullName),
    ),
    _Section.orders => OrdersPage(store: _store),
    _Section.favorites => FavoritesPage(store: _store),
    _Section.account => ProfilePage(
      store: _store,
      profile: _profile,
      links: const [ShipperSignUp()],
      footer: const LogoutButton(),
    ),
  };

  void _openNotifications() => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => NotificationsPage(store: _store)),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(_section.title),
        actions: [
          ListenableBuilder(
            listenable: _store.unread,
            builder: (context, _) {
              final unread = _store.unread.data ?? 0;
              return IconButton(
                tooltip: unread == 0
                    ? 'Mở thông báo'
                    : 'Mở thông báo, $unread chưa đọc',
                icon: Badge.count(
                  count: unread,
                  isLabelVisible: unread > 0,
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: _openNotifications,
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildSection()),
          if (_section != _Section.account) CartBar(store: _store),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _section.index,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primarySoft,
        onDestinationSelected: (index) =>
            setState(() => _section = _Section.values[index]),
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
