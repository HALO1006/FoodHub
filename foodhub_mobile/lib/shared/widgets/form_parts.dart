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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: InputDecorator(
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.all(12),
              errorText: field.errorText,
              errorMaxLines: 2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value == null ? 'Chọn ngày' : Formatters.date(value),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 15,
                      color: value == null ? AppColors.hint : AppColors.text,
                    ),
                  ),
                ),
                const Icon(
                  Icons.event_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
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

/// Hai ô cạnh nhau.
class FormPair extends StatelessWidget {
  const FormPair(this.first, this.second, {super.key});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 12),
        Expanded(child: second),
      ],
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
