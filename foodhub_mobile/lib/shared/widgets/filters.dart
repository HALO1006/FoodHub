import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/formatters.dart';

/// Ô tìm kiếm, chờ người dùng ngừng gõ rồi mới gọi [onChanged].
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  static const Duration debounce = Duration(milliseconds: 350);

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _controller = TextEditingController();
  Timer? _timer;

  void _onChanged(String value) {
    setState(() {});
    _timer?.cancel();
    _timer = Timer(SearchField.debounce, () => widget.onChanged(value.trim()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: _onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search, size: 21),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Xóa tìm kiếm',
                icon: const Icon(Icons.close, size: 20),
                onPressed: () {
                  _controller.clear();
                  _onChanged('');
                },
              ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppColors.primaryDark,
      backgroundColor: AppColors.muted,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: isSelected ? Colors.white : AppColors.text,
      ),
    );
  }
}

/// Hàng nút chọn một giá trị; khóa null nghĩa là "Tất cả".
class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.isScrollable = false,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Xếp trên một hàng cuộn ngang, dùng khi có nhiều lựa chọn.
  final bool isScrollable;

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final MapEntry(key: value, value: label) in options.entries)
        _FilterChip(
          label: label,
          isSelected: value == selected,
          onTap: () => onSelected(value),
        ),
    ];
    return isScrollable
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(spacing: 8, children: chips),
          )
        : Wrap(spacing: 8, runSpacing: 4, children: chips);
  }
}

DateTimeRange lastDays(int days) {
  final now = DateTime.now();
  return DateTimeRange(
    start: DateTime(now.year, now.month, now.day - days + 1),
    end: DateTime(now.year, now.month, now.day + 1),
  );
}

DateTimeRange lastMonths(int months) {
  final now = DateTime.now();
  return DateTimeRange(
    start: DateTime(now.year, now.month - months + 1),
    end: DateTime(now.year, now.month, now.day + 1),
  );
}

/// Chọn nhanh khoảng thời gian hoặc tự chọn ngày. Ngày cuối của khoảng không tính vào.
class DateRangeFilter extends StatefulWidget {
  const DateRangeFilter({
    super.key,
    required this.presets,
    required this.initial,
    required this.onChanged,
  });

  final Map<String, DateTimeRange? Function()> presets;
  final String initial;
  final ValueChanged<DateTimeRange?> onChanged;

  @override
  State<DateRangeFilter> createState() => _DateRangeFilterState();
}

class _DateRangeFilterState extends State<DateRangeFilter> {
  late String? _preset = widget.initial;

  /// Hai ngày người dùng tự chọn, tính cả ngày cuối.
  DateTimeRange? _custom;

  Future<void> _pickCustom() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 10),
      lastDate: now,
      initialDateRange: _custom,
      builder: (context, child) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 720),
          child: child,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _preset = null;
      _custom = picked;
    });
    final end = picked.end;
    widget.onChanged(
      DateTimeRange(
        start: picked.start,
        end: DateTime(end.year, end.month, end.day + 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final custom = _preset == null ? _custom : null;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final MapEntry(key: label, value: range) in widget.presets.entries)
          _FilterChip(
            label: label,
            isSelected: label == _preset,
            onTap: () {
              setState(() => _preset = label);
              widget.onChanged(range());
            },
          ),
        _FilterChip(
          label: custom == null
              ? 'Chọn ngày'
              : '${Formatters.date(custom.start)} – ${Formatters.date(custom.end)}',
          isSelected: custom != null,
          onTap: _pickCustom,
        ),
      ],
    );
  }
}
