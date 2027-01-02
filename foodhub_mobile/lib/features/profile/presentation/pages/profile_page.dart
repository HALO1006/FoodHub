import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/link_card.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../address/presentation/pages/address_list_page.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../notification/presentation/pages/notifications_page.dart';
import '../../data/models/customer_profile.dart';
import '../widgets/profile_avatar.dart';
import 'change_password_page.dart';
import 'edit_profile_page.dart';

/// Tab "Tài khoản" của khách.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.store,
    required this.profile,
    required this.links,
    required this.footer,
  });

  final CustomerStore store;
  final Loader<CustomerProfile> profile;

  /// Các lối vào do khung app thêm, ví dụ đăng ký làm Shipper.
  final List<Widget> links;
  final Widget footer;

  Future<void> _push(BuildContext context, Widget page) =>
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

  Future<void> _edit(BuildContext context, CustomerProfile current) async {
    await _push(
      context,
      EditProfilePage(repository: store.repository, profile: current),
    );
    await profile.load();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: profile.load,
      children: [
        LoadView<CustomerProfile>(
          loader: profile,
          builder: (context, data) => AppCard(
            child: Row(
              children: [
                ProfileAvatar(photo: data.avatar),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.fullName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        data.email,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      if (data.phone.isNotEmpty)
                        Text(
                          data.phone,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sửa thông tin',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _edit(context, data),
                ),
              ],
            ),
          ),
        ),
        ResponsiveGrid(
          children: [
            LinkCard(
              icon: Icons.place_outlined,
              label: 'Địa chỉ giao hàng',
              onTap: () => _push(context, AddressListPage(store: store)),
            ),
            LinkCard(
              icon: Icons.notifications_outlined,
              label: 'Thông báo',
              onTap: () => _push(context, NotificationsPage(store: store)),
            ),
            LinkCard(
              icon: Icons.lock_outline,
              label: 'Đổi mật khẩu',
              onTap: () => _push(
                context,
                ChangePasswordPage(repository: store.repository),
              ),
            ),
            ...links,
          ],
        ),
        footer,
      ],
    );
  }
}
