import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../state/partner_spec.dart';

/// Các nút phù hợp với trạng thái hiện tại: duyệt/từ chối, khóa hoặc mở khóa.
class PartnerActions<T extends Object> extends StatefulWidget {
  const PartnerActions({
    super.key,
    required this.spec,
    required this.item,
    required this.onChanged,
  });

  final PartnerSpec<T, Object?> spec;
  final T item;
  final ValueChanged<T> onChanged;

  @override
  State<PartnerActions<T>> createState() => _PartnerActionsState<T>();
}

class _PartnerActionsState<T extends Object> extends State<PartnerActions<T>>
    with ActionRunner {
  PartnerSpec<T, Object?> get _spec => widget.spec;
  String get _name => _spec.nameOf(widget.item);

  Future<void> _run(Future<T> Function() action, String success) async {
    final updated = await perform(action, success: success);
    if (updated != null) widget.onChanged(updated);
  }

  Future<void> _approve() async {
    final confirmed = await confirmAction(
      context,
      title: 'Phê duyệt ${_spec.noun}?',
      message: '"$_name" sẽ được hoạt động trên FoodHub ngay sau khi duyệt.',
      confirmLabel: 'Phê duyệt',
    );
    if (!confirmed) return;
    await _run(() => _spec.approve(widget.item), 'Đã duyệt $_name');
  }

  Future<void> _reject() async {
    final reason = await askReason(
      context,
      title: 'Từ chối hồ sơ?',
      message: 'Hồ sơ của "$_name" sẽ không được duyệt.',
      confirmLabel: 'Từ chối',
    );
    if (reason == null) return;
    await _run(
      () => _spec.reject(widget.item, reason),
      'Đã từ chối hồ sơ của $_name',
    );
  }

  Future<void> _lock() async {
    final reason = await askReason(
      context,
      title: 'Khóa ${_spec.noun}?',
      message: '"$_name" sẽ không thể nhận đơn cho đến khi được mở khóa.',
      confirmLabel: 'Khóa',
    );
    if (reason == null) return;
    await _run(() => _spec.lock(widget.item, reason), 'Đã khóa $_name');
  }

  Future<void> _unlock() async {
    final confirmed = await confirmAction(
      context,
      title: 'Mở khóa ${_spec.noun}?',
      message: '"$_name" sẽ hoạt động trở lại.',
      confirmLabel: 'Mở khóa',
    );
    if (!confirmed) return;
    await _run(() => _spec.unlock(widget.item), 'Đã mở khóa $_name');
  }

  VoidCallback? _enabled(VoidCallback action) => isBusy ? null : action;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return ActionRow(
      children: [
        if (_spec.isPending(item)) ...[
          AppButton(
            label: 'Từ chối',
            isDanger: true,
            onPressed: _enabled(_reject),
          ),
          AppButton(
            label: 'Phê duyệt',
            isPrimary: true,
            onPressed: _enabled(_approve),
          ),
        ],
        if (_spec.isActive(item))
          AppButton(
            label: 'Khóa ${_spec.noun}',
            isDanger: true,
            onPressed: _enabled(_lock),
          ),
        if (_spec.isLocked(item))
          AppButton(
            label: 'Mở khóa ${_spec.noun}',
            isPrimary: true,
            onPressed: _enabled(_unlock),
          ),
      ],
    );
  }
}
