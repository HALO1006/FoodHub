import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../data/models/admin_user.dart';
import '../../data/repositories/admin_repository.dart';
import '../widgets/status_badge.dart';

class CustomerDetailPage extends StatefulWidget {
  const CustomerDetailPage({
    super.key,
    required this.repository,
    required this.customer,
  });

  final AdminRepository repository;
  final Customer customer;

  @override
  State<CustomerDetailPage> createState() => _CustomerDetailPageState();
}

class _CustomerDetailPageState extends State<CustomerDetailPage>
    with ActionRunner {
  late Customer _customer = widget.customer;

  Future<void> _toggleLock() async {
    final locking = _customer.status != UserStatus.banned;
    final name = _customer.fullName;
    final confirmed = await confirmAction(
      context,
      title: locking ? 'Khóa tài khoản?' : 'Mở khóa tài khoản?',
      message: locking
          ? '"$name" sẽ bị đăng xuất và không đăng nhập được nữa.'
          : '"$name" sẽ đăng nhập và đặt hàng lại được.',
      confirmLabel: locking ? 'Khóa' : 'Mở khóa',
      isDanger: locking,
    );
    if (!confirmed) return;
    final updated = await perform(
      () => widget.repository.setCustomerStatus(
        _customer.id,
        locking ? UserStatus.banned : UserStatus.active,
      ),
      success: locking ? 'Đã khóa $name' : 'Đã mở khóa $name',
    );
    if (updated != null) setState(() => _customer = updated);
  }

  @override
  Widget build(BuildContext context) {
    final locked = _customer.status == UserStatus.banned;
    return DetailScaffold(
      title: 'Chi tiết khách hàng',
      body: DetailBody(
        children: [
          AppCard(
            child: CardHeading(
              icon: Icons.person_outline,
              title: _customer.fullName,
              badge: StatusBadge.customer(_customer.status),
            ),
          ),
          SectionCard(
            title: 'Thông tin tài khoản',
            child: InfoRows({
              'Email': _customer.email,
              'Điện thoại': _customer.phone,
              'Ngày tham gia': Formatters.date(_customer.createdAt),
            }),
          ),
          SectionCard(
            title: 'Mua hàng',
            child: InfoRows({
              'Số đơn đã đặt': Formatters.number(_customer.orderCount),
              'Đã chi tiêu': Formatters.money(_customer.totalSpent),
            }),
          ),
        ],
      ),
      actions: [
        AppButton(
          label: locked ? 'Mở khóa tài khoản' : 'Khóa tài khoản',
          isDanger: !locked,
          isPrimary: locked,
          onPressed: isBusy ? null : _toggleLock,
        ),
      ],
    );
  }
}
