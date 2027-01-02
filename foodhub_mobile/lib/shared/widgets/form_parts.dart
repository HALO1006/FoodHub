import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/formatters.dart';

/// Ô chọn ngày có nhãn, báo lỗi ngay bên dưới như [TextFormField].
class DateField extends FormField<DateTime> {
  DateField({
    super.key,
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime> onPicked,
    super.validator,
  }) : super(
         initialValue: value,
         builder: (field) =>
             _DateInput(label: label, field: field, onPicked: onPicked),
       );
}

class _DateInput extends StatelessWidget {
  const _DateInput({
    required this.label,
    required this.field,
    required this.onPicked,
  });

  final String label;
  final FormFieldState<DateTime> field;
  final ValueChanged<DateTime> onPicked;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: field.value ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null) return;
    field.didChange(picked);
    onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    final value = field.value;
    return _PickerBox(
      label: label,
      text: value == null ? null : Formatters.date(value),
      placeholder: 'Chọn ngày',
      icon: Icons.event_outlined,
      errorText: field.errorText,
      onTap: () => _pick(context),
    );
  }
}

/// Ô chọn giờ, giá trị dạng "HH:mm".
class TimeField extends FormField<String> {
  TimeField({
    super.key,
    required String label,
    required String? value,
    required ValueChanged<String> onPicked,
    super.validator,
  }) : super(
         initialValue: value,
         builder: (field) =>
             _TimeInput(label: label, field: field, onPicked: onPicked),
       );
}

class _TimeInput extends StatelessWidget {
  const _TimeInput({
    required this.label,
    required this.field,
    required this.onPicked,
  });

  final String label;
  final FormFieldState<String> field;
  final ValueChanged<String> onPicked;

  Future<void> _pick(BuildContext context) async {
    final parts = (field.value ?? '08:00').split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    String two(int value) => value.toString().padLeft(2, '0');
    final value = '${two(picked.hour)}:${two(picked.minute)}';
    field.didChange(value);
    onPicked(value);
  }

  @override
  Widget build(BuildContext context) => _PickerBox(
    label: label,
    text: field.value,
    placeholder: 'Chọn giờ',
    icon: Icons.schedule,
    errorText: field.errorText,
    onTap: () => _pick(context),
  );
}

/// Ô có nhãn, trông như ô nhập nhưng mở hộp chọn khi bấm.
class _PickerBox extends StatelessWidget {
  const _PickerBox({
    required this.label,
    required this.text,
    required this.placeholder,
    required this.icon,
    required this.errorText,
    required this.onTap,
  });

  final String label;

  /// Null khi chưa chọn.
  final String? text;
  final String placeholder;
  final IconData icon;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: InputDecorator(
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.all(12),
              errorText: errorText,
              errorMaxLines: 2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text ?? placeholder,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 15,
                      color: text == null ? AppColors.hint : AppColors.text,
                    ),
                  ),
                ),
                Icon(icon, size: 18, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Các ô của biểu mẫu, cách đều nhau.
class FormColumn extends StatelessWidget {
  const FormColumn({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          child,
        ],
      ],
    );
  }
}

/// Hai ô cạnh nhau; xếp chồng khi không đủ chỗ cho cỡ chữ đang dùng.
class FormPair extends StatelessWidget {
  const FormPair(this.first, this.second, {super.key});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth < MediaQuery.textScalerOf(context).scale(270)
          ? FormColumn(children: [first, second])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: first),
                const SizedBox(width: 12),
                Expanded(child: second),
              ],
            ),
    );
  }
}

/// Công tắc có nhãn và giải thích.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }
}
