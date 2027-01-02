import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../data/models/address.dart';
import 'address_form_page.dart';

/// Mở danh sách để chọn địa chỉ giao hàng cho lần đặt này.
Future<void> pickAddress(BuildContext context, CustomerStore store) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AddressListPage(store: store, isPicking: true),
      ),
    );

class AddressListPage extends StatefulWidget {
  const AddressListPage({
    super.key,
    required this.store,
    this.isPicking = false,
  });

  final CustomerStore store;

  /// Bấm vào một địa chỉ thì chọn nó và quay lại.
  final bool isPicking;

  @override
  State<AddressListPage> createState() => _AddressListPageState();
}

class _AddressListPageState extends State<AddressListPage> with ActionRunner {
  CustomerStore get _store => widget.store;

  Future<void> _openForm([Address? address]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            AddressFormPage(repository: _store.repository, address: address),
      ),
    );
    if (saved == true) await _store.addresses.load();
  }

  Future<void> _delete(Address address) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa địa chỉ?',
      message: address.full,
      confirmLabel: 'Xóa địa chỉ',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    final deleted = await perform(() async {
      await _store.repository.deleteAddress(address.id!);
      return true;
    }, success: 'Đã xóa địa chỉ');
    if (deleted != null) await _store.addresses.load();
  }

  void _select(Address address) {
    _store.selectAddress(address);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: widget.isPicking ? 'Chọn địa chỉ' : 'Địa chỉ giao hàng',
      body: PageBody(
        onRefresh: _store.addresses.load,
        children: [
          LoadView<List<Address>>(
            loader: _store.addresses,
            builder: (context, addresses) => addresses.isEmpty
                ? const SizedBox(
                    width: double.infinity,
                    child: StateMessage(
                      icon: Icons.add_location_alt_outlined,
                      message: 'Chưa có địa chỉ nào',
                    ),
                  )
                : ResponsiveGrid(
                    children: [
                      for (final address in addresses) _buildCard(address),
                    ],
                  ),
          ),
        ],
      ),
      actions: [
        AppButton(
          label: 'Thêm địa chỉ',
          isPrimary: true,
          isLarge: true,
          onPressed: _openForm,
        ),
      ],
    );
  }

  Widget _buildCard(Address address) {
    final isCurrent = widget.isPicking && address.id == _store.address?.id;
    return AppCard(
      key: ValueKey(address.id),
      onTap: widget.isPicking ? () => _select(address) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                address.label.isEmpty ? address.recipientName : address.label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (address.isDefault)
                const AppBadge('Mặc định', BadgeTone.waiting),
              if (isCurrent) const AppBadge('Đang chọn', BadgeTone.good),
            ],
          ),
          const SizedBox(height: 4),
          Text('${address.recipientName} · ${address.recipientPhone}'),
          Text(
            address.full,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          if (address.note.isNotEmpty)
            Text(
              'Ghi chú: ${address.note}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          const SizedBox(height: 10),
          ActionRow(
            children: [
              AppButton(
                label: 'Xóa',
                isDanger: true,
                onPressed: isBusy ? null : () => _delete(address),
              ),
              AppButton(
                label: 'Sửa',
                onPressed: isBusy ? null : () => _openForm(address),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
