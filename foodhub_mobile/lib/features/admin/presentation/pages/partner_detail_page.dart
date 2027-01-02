import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/error_message.dart';
import '../state/partner_spec.dart';
import '../widgets/partner_actions.dart';

class PartnerDetailPage<T extends Object> extends StatefulWidget {
  const PartnerDetailPage({super.key, required this.spec, required this.item});

  final PartnerSpec<T, Object?> spec;
  final T item;

  @override
  State<PartnerDetailPage<T>> createState() => _PartnerDetailPageState<T>();
}

class _PartnerDetailPageState<T extends Object>
    extends State<PartnerDetailPage<T>> {
  late T _item = widget.item;

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final reason = spec.reasonOf(_item);
    final hasActions =
        spec.isPending(_item) || spec.isActive(_item) || spec.isLocked(_item);
    return DetailScaffold(
      title: spec.detailTitle,
      body: DetailBody(
        children: [
          AppCard(
            child: CardHeading(
              icon: spec.icon,
              title: spec.nameOf(_item),
              badge: spec.badgeOf(_item),
            ),
          ),
          if (reason != null) ErrorMessage('Lý do: $reason'),
          for (final MapEntry(key: title, value: rows)
              in spec.sectionsOf(_item).entries)
            SectionCard(title: title, child: InfoRows(rows)),
        ],
      ),
      actions: [
        if (hasActions)
          PartnerActions<T>(
            spec: spec,
            item: _item,
            onChanged: (item) => setState(() => _item = item),
          ),
      ],
    );
  }
}
