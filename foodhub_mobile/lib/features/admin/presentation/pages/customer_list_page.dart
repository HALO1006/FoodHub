import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../data/models/admin_user.dart';
import '../../data/repositories/admin_repository.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../widgets/status_badge.dart';
import 'customer_detail_page.dart';

class CustomerListPage extends StatefulWidget {
  const CustomerListPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<CustomerListPage> createState() => _CustomerListPageState();
}

class _CustomerListPageState extends State<CustomerListPage> {
  String _keyword = '';
  UserStatus? _status;

  late final PageLoader<Customer> _loader = PageLoader(
    (page) => widget.repository.customers(
      keyword: _keyword,
      status: _status,
      page: page,
    ),
  );

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  void _filter(VoidCallback change) {
    setState(change);
    _loader.loadFirst();
  }

  Future<void> _open(Customer customer) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerDetailPage(
          repository: widget.repository,
          customer: customer,
        ),
      ),
    );
    if (mounted) await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return PagedListView<Customer>(
      loader: _loader,
      emptyMessage: 'Không tìm thấy khách hàng phù hợp',
      filters: [
        SearchField(
          hint: 'Tìm tên, email, số điện thoại',
          onChanged: (value) => _filter(() => _keyword = value),
        ),
        FilterChips<UserStatus?>(
          options: {
            null: 'Tất cả',
            for (final status in UserStatus.values)
              status: customerStatusLabel(status),
          },
          selected: _status,
          onSelected: (value) => _filter(() => _status = value),
        ),
      ],
      itemBuilder: (customer) => AppCard(
        onTap: () => _open(customer),
        child: Column(
          children: [
            CardHeading(
              icon: Icons.person_outline,
              title: customer.fullName,
              badge: StatusBadge.customer(customer.status),
            ),
            const SizedBox(height: 6),
            IconLine(Icons.mail_outline, customer.email),
            IconLine(Icons.phone_outlined, customer.phone),
            IconLine(
              Icons.receipt_long_outlined,
              '${customer.orderCount} đơn · ${Formatters.money(customer.totalSpent)}',
            ),
          ],
        ),
      ),
    );
  }
}
