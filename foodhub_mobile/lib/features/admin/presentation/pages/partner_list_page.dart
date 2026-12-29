import 'package:material_ui/material_ui.dart';

import '../../../../shared/state/loader.dart';
import '../state/partner_spec.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../widgets/partner_actions.dart';
import 'partner_detail_page.dart';

/// Danh sách và hồ sơ chờ duyệt của nhà hàng hoặc shipper.
class PartnerListPage<T extends Object, S> extends StatefulWidget {
  const PartnerListPage({
    super.key,
    required this.spec,
    this.startWithPending = false,
  });

  final PartnerSpec<T, S> spec;
  final bool startWithPending;

  @override
  State<PartnerListPage<T, S>> createState() => _PartnerListPageState<T, S>();
}

class _PartnerListPageState<T extends Object, S>
    extends State<PartnerListPage<T, S>> {
  late bool _pendingOnly = widget.startWithPending;
  String _keyword = '';
  S? _status;

  late final PageLoader<T> _loader = PageLoader(
    (page) => widget.spec.fetch(
      _keyword,
      _pendingOnly ? widget.spec.pendingStatus : _status,
      page,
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

  Future<void> _open(T item) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartnerDetailPage<T>(spec: widget.spec, item: item),
      ),
    );
    if (mounted) await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    return PagedListView<T>(
      loader: _loader,
      emptyMessage: _pendingOnly
          ? 'Không có hồ sơ nào chờ duyệt'
          : 'Không tìm thấy ${spec.noun} phù hợp',
      filters: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Danh sách')),
            ButtonSegment(value: true, label: Text('Hồ sơ chờ duyệt')),
          ],
          selected: {_pendingOnly},
          onSelectionChanged: (value) =>
              _filter(() => _pendingOnly = value.first),
        ),
        SearchField(
          hint: spec.searchHint,
          onChanged: (value) => _filter(() => _keyword = value),
        ),
        if (!_pendingOnly)
          FilterChips<S?>(
            options: spec.statusFilters,
            selected: _status,
            onSelected: (value) => _filter(() => _status = value),
          ),
      ],
      itemBuilder: (item) => AppCard(
        onTap: () => _open(item),
        child: Column(
          children: [
            CardHeading(
              icon: spec.icon,
              title: spec.nameOf(item),
              badge: spec.badgeOf(item),
            ),
            const SizedBox(height: 6),
            for (final (icon, text) in spec.summaryOf(item))
              IconLine(icon, text),
            if (spec.isPending(item)) ...[
              const SizedBox(height: 12),
              PartnerActions<T>(
                spec: spec,
                item: item,
                onChanged: (_) => _loader.load(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
