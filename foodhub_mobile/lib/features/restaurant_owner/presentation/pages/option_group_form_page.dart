import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../../product/data/models/product.dart';

/// Thêm hoặc sửa một nhóm tùy chọn; đóng lại với nhóm mới, chưa lưu lên máy chủ.
class OptionGroupFormPage extends StatefulWidget {
  const OptionGroupFormPage({super.key, this.group});

  final OptionGroup? group;

  @override
  State<OptionGroupFormPage> createState() => _OptionGroupFormPageState();
}

class _OptionGroupFormPageState extends State<OptionGroupFormPage> {
  /// Giới hạn của máy chủ (`OptionGroupRequest`).
  static const int _maxName = 100;

  final _formKey = GlobalKey<FormState>();
  late final OptionGroup? _old = widget.group;
  late final _name = TextEditingController(text: _old?.name);
  late final _min = TextEditingController(
    text: '${_old == null || _old.minSelect == 0 ? 1 : _old.minSelect}',
  );
  late final _max = TextEditingController(text: '${_old?.maxSelect ?? 1}');
  late bool _isRequired = _old?.isRequired ?? false;
  late List<ProductOption> _options = _old?.options ?? const [];
  bool _showOptionsError = false;

  @override
  void dispose() {
    _name.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  static String? _validateName(String? value) =>
      Validators.required(value, 'Vui lòng nhập tên nhóm') ??
      (value!.trim().length > _maxName ? 'Tên tối đa $_maxName ký tự' : null);

  static String? _validateMin(String? value) =>
      (int.tryParse(value ?? '') ?? 0) > 0 ? null : 'Phải từ 1 trở lên';

  String? _validateMax(String? value) {
    final max = int.tryParse(value ?? '') ?? 0;
    if (max <= 0) return 'Phải từ 1 trở lên';
    if (_isRequired && max < (int.tryParse(_min.text) ?? 0)) {
      return 'Không được nhỏ hơn số ít nhất';
    }
    return _options.isNotEmpty && max > _options.length
        ? 'Nhóm chỉ có ${_options.length} lựa chọn'
        : null;
  }

  Future<void> _editOption([int? index]) async {
    final option = await showDialog<ProductOption>(
      context: context,
      builder: (_) =>
          _OptionDialog(option: index == null ? null : _options[index]),
    );
    if (option == null || !mounted) return;
    setState(() {
      _showOptionsError = false;
      _options = index == null
          ? [..._options, option]
          : [
              for (final (i, old) in _options.indexed)
                i == index ? option : old,
            ];
    });
  }

  Future<void> _deleteOption(ProductOption option) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa lựa chọn?',
      message: '${option.name} sẽ bị xóa khỏi nhóm.',
      confirmLabel: 'Xóa',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _options = [
        for (final old in _options)
          if (!identical(old, option)) old,
      ];
    });
  }

  void _submit() {
    final isValid = _formKey.currentState!.validate();
    setState(() => _showOptionsError = _options.isEmpty);
    if (!isValid || _options.isEmpty) return;
    Navigator.of(context).pop(
      OptionGroup(
        id: _old?.id,
        name: _name.text.trim(),
        isRequired: _isRequired,
        minSelect: _isRequired ? int.parse(_min.text) : 0,
        maxSelect: int.parse(_max.text),
        options: _options,
      ),
    );
  }

  static Widget _countField(
    String label,
    TextEditingController controller,
    FormFieldValidator<String> validator,
  ) => AppTextField(
    label: label,
    hint: '1',
    controller: controller,
    validator: validator,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(2),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final max = _countField('Chọn nhiều nhất', _max, _validateMax);
    return DetailScaffold(
      title: _old == null ? 'Thêm nhóm tùy chọn' : 'Sửa nhóm tùy chọn',
      body: Form(
        key: _formKey,
        child: DetailBody(
          children: [
            SectionCard(
              title: 'Quy tắc chọn',
              child: FormColumn(
                children: [
                  AppTextField(
                    label: 'Tên nhóm',
                    hint: 'Ví dụ: Size, Topping',
                    controller: _name,
                    validator: _validateName,
                  ),
                  SwitchRow(
                    title: 'Bắt buộc chọn',
                    subtitle: 'Khách phải chọn trước khi thêm món vào giỏ',
                    value: _isRequired,
                    onChanged: (value) => setState(() => _isRequired = value),
                  ),
                  if (_isRequired)
                    FormPair(
                      _countField('Chọn ít nhất', _min, _validateMin),
                      max,
                    )
                  else
                    max,
                ],
              ),
            ),
            SectionCard(
              title: 'Các lựa chọn',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  if (_showOptionsError)
                    const ErrorMessage('Nhóm cần ít nhất một lựa chọn'),
                  for (final (i, option) in _options.indexed)
                    _OptionTile(
                      option: option,
                      onEdit: () => _editOption(i),
                      onDelete: () => _deleteOption(option),
                    ),
                  AppButton(label: 'Thêm lựa chọn', onPressed: _editOption),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Xong',
          isPrimary: true,
          isLarge: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.onEdit,
    required this.onDelete,
  });

  final ProductOption option;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                option.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '+${Formatters.money(option.extraPrice)}'
                '${option.isAvailable ? '' : ' · hết'}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Sửa ${option.name}',
          icon: const Icon(Icons.edit_outlined),
          onPressed: onEdit,
        ),
        IconButton(
          tooltip: 'Xóa ${option.name}',
          icon: const Icon(Icons.delete_outline),
          color: AppColors.error,
          onPressed: onDelete,
        ),
      ],
    );
  }
}

class _OptionDialog extends StatefulWidget {
  const _OptionDialog({this.option});

  final ProductOption? option;

  @override
  State<_OptionDialog> createState() => _OptionDialogState();
}

class _OptionDialogState extends State<_OptionDialog> {
  /// Giới hạn của máy chủ (`OptionRequest`).
  static const int _maxName = 120;

  final _formKey = GlobalKey<FormState>();
  late final ProductOption? _old = widget.option;
  late final _name = TextEditingController(text: _old?.name);
  late final _price = TextEditingController(text: '${_old?.extraPrice ?? 0}');
  late bool _isAvailable = _old?.isAvailable ?? true;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      ProductOption(
        id: _old?.id,
        name: _name.text.trim(),
        extraPrice: int.parse(_price.text),
        isAvailable: _isAvailable,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_old == null ? 'Thêm lựa chọn' : 'Sửa lựa chọn'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: FormColumn(
              children: [
                AppTextField(
                  label: 'Tên lựa chọn',
                  hint: 'Ví dụ: Tô lớn',
                  controller: _name,
                  validator: (value) =>
                      Validators.required(value, 'Vui lòng nhập tên') ??
                      (value!.trim().length > _maxName
                          ? 'Tên tối đa $_maxName ký tự'
                          : null),
                ),
                AppTextField(
                  label: 'Giá phụ thu (đ)',
                  hint: '0 nếu không thu thêm',
                  controller: _price,
                  validator: (value) =>
                      Validators.required(value, 'Nhập 0 nếu không thu thêm'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Còn bán'),
                  value: _isAvailable,
                  onChanged: (value) => setState(() => _isAvailable = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        TextButton(onPressed: _submit, child: const Text('Đồng ý')),
      ],
    );
  }
}
