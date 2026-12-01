import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/product_options.dart';

/// Chọn size, topping. Trả về id các tùy chọn, hoặc null nếu đóng lại.
Future<Set<String>?> showOptionSheet(
  BuildContext context, {
  required String productName,
  required num price,
  required List<ProductOptionGroup> groups,
}) {
  return showModalBottomSheet<Set<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (_) =>
        _OptionSheet(productName: productName, price: price, groups: groups),
  );
}

class _OptionSheet extends StatefulWidget {
  const _OptionSheet({
    required this.productName,
    required this.price,
    required this.groups,
  });

  final String productName;
  final num price;
  final List<ProductOptionGroup> groups;

  @override
  State<_OptionSheet> createState() => _OptionSheetState();
}

class _OptionSheetState extends State<_OptionSheet> {
  final Set<String> _selected = {};

  int _count(ProductOptionGroup group) =>
      group.options.where((o) => _selected.contains(o.id)).length;

  bool get _valid => widget.groups.every((g) => g.accepts(_count(g)));

  num get _total => widget.groups
      .expand((g) => g.options)
      .where((o) => _selected.contains(o.id))
      .fold(widget.price, (sum, o) => sum + o.extraPrice);

  void _toggle(ProductOptionGroup group, ProductOption option) {
    setState(() {
      if (_selected.remove(option.id)) return;
      if (group.maxSelect == 1) {
        _selected.removeAll(group.options.map((o) => o.id));
      } else if (_count(group) >= group.maxSelect) {
        return;
      }
      _selected.add(option.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.productName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final group in widget.groups) ...[
                      const SizedBox(height: 14),
                      Text(
                        '${group.name} (${group.rule})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final option in group.options)
                            FilterChip(
                              label: Text(
                                option.extraPrice > 0
                                    ? '${option.name} +${formatMoney(option.extraPrice)}'
                                    : option.name,
                              ),
                              selected: _selected.contains(option.id),
                              onSelected: option.available
                                  ? (_) => _toggle(group, option)
                                  : null,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Thêm vào giỏ · ${formatMoney(_total)}',
                onPressed: _valid
                    ? () => Navigator.pop(context, _selected)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
