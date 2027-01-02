import 'package:material_ui/material_ui.dart';

/// Nút giảm, số lượng và nút tăng. Giới hạn 1–99 như máy chủ.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final int value;

  /// Null khi đang bận.
  final ValueChanged<int>? onChanged;

  static const int max = 99;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: 'Giảm số lượng',
          icon: const Icon(Icons.remove),
          onPressed: onChanged == null || value <= 1
              ? null
              : () => onChanged(value - 1),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 40),
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Tăng số lượng',
          icon: const Icon(Icons.add),
          onPressed: onChanged == null || value >= max
              ? null
              : () => onChanged(value + 1),
        ),
      ],
    );
  }
}
