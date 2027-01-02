import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/voucher.dart';
import '../../data/repositories/voucher_repository.dart';
import 'voucher_form_page.dart';

/// Danh sách voucher, dùng cho cả quản trị viên và chủ nhà hàng.
class VoucherListPage extends StatefulWidget {
  const VoucherListPage({super.key, required this.repository});

  final VoucherRepository repository;

  @override
  State<VoucherListPage> createState() => _VoucherListPageState();
}

class _VoucherListPageState extends State<VoucherListPage> with ActionRunner {
  String _keyword = '';
  VoucherState? _state;

  late final PageLoader<Voucher> _loader = PageLoader(
    (page) => widget.repository.vouchers(
      keyword: _keyword,
      state: _state,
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

  Future<void> _openForm([Voucher? voucher]) async {
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) =>
            VoucherFormPage(repository: widget.repository, voucher: voucher),
      ),
    );
    if (saved == true && mounted) await _loader.load();
  }

  Future<void> _toggle(Voucher voucher) async {
    final turningOff = voucher.isActive;
    if (turningOff &&
        !await confirmAction(
          context,
          title: 'Tắt voucher?',
          message: 'Khách sẽ không dùng được mã ${voucher.code} nữa.',
          confirmLabel: 'Tắt voucher',
          isDanger: true,
        )) {
      return;
    }
    final updated = await perform(
      () => widget.repository.setVoucherActive(
        voucher.id!,
        isActive: !turningOff,
      ),
      success: '${turningOff ? 'Đã tắt' : 'Đã bật'} mã ${voucher.code}',
    );
    if (updated != null) await _loader.load();
  }

  Future<void> _delete(Voucher voucher) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa voucher?',
      message: 'Mã ${voucher.code} sẽ bị xóa khỏi hệ thống.',
      confirmLabel: 'Xóa',
      isDanger: true,
    );
    if (!confirmed) return;
    final deleted = await perform(() async {
      await widget.repository.deleteVoucher(voucher.id!);
      return true;
    }, success: 'Đã xóa mã ${voucher.code}');
    if (deleted != null) await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return PagedListView<Voucher>(
      loader: _loader,
      emptyMessage: 'Không tìm thấy voucher phù hợp',
      filters: [
        AppButton(label: 'Thêm voucher', isPrimary: true, onPressed: _openForm),
        SearchField(
          hint: 'Tìm mã hoặc tên voucher',
          onChanged: (value) => _filter(() => _keyword = value),
        ),
        FilterChips<VoucherState?>(
          options: {
            null: 'Tất cả',
            for (final state in VoucherState.values) state: state.label,
          },
          selected: _state,
          onSelected: (value) => _filter(() => _state = value),
        ),
      ],
      itemBuilder: (voucher) => _VoucherCard(
        voucher: voucher,
        isBusy: isBusy,
        onEdit: () => _openForm(voucher),
        onToggle: () => _toggle(voucher),
        onDelete: () => _delete(voucher),
      ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({
    required this.voucher,
    required this.isBusy,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final Voucher voucher;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  String get _discount {
    final value = voucher.discountType == DiscountType.percentage
        ? '${voucher.discountValue}%'
        : Formatters.money(voucher.discountValue);
    final cap = voucher.maxDiscountAmount == null
        ? ''
        : ' (tối đa ${Formatters.money(voucher.maxDiscountAmount!)})';
    final min = voucher.minOrderAmount == 0
        ? ''
        : ' cho đơn từ ${Formatters.money(voucher.minOrderAmount)}';
    return 'Giảm $value$cap$min';
  }

  @override
  Widget build(BuildContext context) {
    final state = voucher.stateAt(DateTime.now());
    final limit = voucher.usageLimit;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: CardHeading(
                  icon: Icons.local_offer_outlined,
                  title: voucher.code,
                  badge: AppBadge(state.label, switch (state) {
                    VoucherState.running => BadgeTone.good,
                    VoucherState.upcoming => BadgeTone.waiting,
                    VoucherState.ended ||
                    VoucherState.disabled => BadgeTone.neutral,
                  }),
                ),
              ),
              IconButton(
                tooltip: 'Xóa ${voucher.code}',
                icon: const Icon(Icons.delete_outline),
                onPressed: isBusy ? null : onDelete,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(voucher.title),
          const SizedBox(height: 4),
          Text(_discount, style: const TextStyle(fontWeight: FontWeight.w600)),
          IconLine(
            Icons.storefront_outlined,
            voucher.restaurantName ?? 'Toàn hệ thống',
          ),
          IconLine(
            Icons.event_outlined,
            '${Formatters.date(voucher.startAt)} – ${Formatters.date(voucher.endAt)}',
          ),
          IconLine(
            Icons.confirmation_number_outlined,
            'Đã dùng ${Formatters.number(voucher.usedCount)}'
            '${limit == null ? ' · không giới hạn' : ' / ${Formatters.number(limit)}'}',
          ),
          if (limit != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: voucher.usedCount / limit,
                minHeight: 6,
                backgroundColor: AppColors.mutedDark,
                semanticsLabel: 'Lượt đã dùng',
              ),
            ),
          ],
          const SizedBox(height: 12),
          ActionRow(
            children: [
              // Voucher đã kết thúc thì bật hay tắt không còn tác dụng.
              if (state != VoucherState.ended)
                AppButton(
                  label: voucher.isActive ? 'Tắt' : 'Bật lại',
                  isDanger: voucher.isActive,
                  onPressed: isBusy ? null : onToggle,
                ),
              AppButton(label: 'Sửa', onPressed: isBusy ? null : onEdit),
            ],
          ),
        ],
      ),
    );
  }
}
