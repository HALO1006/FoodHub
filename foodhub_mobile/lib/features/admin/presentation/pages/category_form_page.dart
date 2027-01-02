import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../../category/data/models/food_category.dart';
import '../../data/repositories/admin_repository.dart';

/// Thêm hoặc sửa danh mục; đóng lại với true khi đã lưu.
class CategoryFormPage extends StatefulWidget {
  const CategoryFormPage({super.key, required this.repository, this.category});

  final AdminRepository repository;
  final FoodCategory? category;

  @override
  State<CategoryFormPage> createState() => _CategoryFormPageState();
}

class _CategoryFormPageState extends State<CategoryFormPage> with ActionRunner {
  /// Giới hạn của máy chủ (`CategoryRequest`).
  static const int _maxName = 120;

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name);
  late final _description = TextEditingController(
    text: widget.category?.description,
  );
  late final _imageUrl = TextEditingController(text: widget.category?.imageUrl);
  late final _order = TextEditingController(
    text: '${widget.category?.displayOrder ?? 0}',
  );
  late bool _isActive = widget.category?.isActive ?? true;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    for (final controller in [_name, _description, _imageUrl, _order]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _clearServerErrors([_]) {
    if (_serverErrors.isNotEmpty) setState(() => _serverErrors = const {});
  }

  static String? _validateName(String? value) =>
      Validators.required(value, 'Vui lòng nhập tên danh mục') ??
      (value!.trim().length > _maxName
          ? 'Tên danh mục tối đa $_maxName ký tự'
          : null);

  static String? _validateImageUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    final valid =
        uri != null &&
        (uri.isScheme('https') || uri.isScheme('http')) &&
        uri.host.isNotEmpty;
    return valid ? null : 'Đường dẫn ảnh phải bắt đầu bằng https://';
  }

  Future<void> _submit() async {
    _clearServerErrors();
    if (!_formKey.currentState!.validate()) return;
    final imageUrl = _imageUrl.text.trim();
    final category = FoodCategory(
      id: widget.category?.id,
      name: _name.text.trim(),
      description: _description.text.trim(),
      imageUrl: imageUrl.isEmpty ? null : imageUrl,
      displayOrder: int.parse(_order.text),
      isActive: _isActive,
    );
    final saved = await perform(() async {
      try {
        return await widget.repository.saveCategory(category);
      } on ApiException catch (error) {
        if (mounted) setState(() => _serverErrors = error.fieldErrors);
        rethrow;
      }
    }, success: 'Đã lưu danh mục ${category.name}');
    if (saved != null && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: widget.category == null ? 'Thêm danh mục' : 'Sửa danh mục',
      body: Form(
        key: _formKey,
        child: DetailBody(
          children: [
            AppCard(
              child: FormColumn(
                children: [
                  AppTextField(
                    label: 'Tên danh mục',
                    hint: 'Ví dụ: Trà sữa',
                    controller: _name,
                    validator: _validateName,
                    serverError: _serverErrors['name'],
                    onChanged: _clearServerErrors,
                  ),
                  AppTextField(
                    label: 'Mô tả (không bắt buộc)',
                    hint: 'Giới thiệu ngắn về nhóm món',
                    controller: _description,
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                    keyboardType: TextInputType.multiline,
                  ),
                  AppTextField(
                    label: 'Đường dẫn ảnh (không bắt buộc)',
                    hint: 'https://...',
                    controller: _imageUrl,
                    validator: _validateImageUrl,
                    keyboardType: TextInputType.url,
                  ),
                  AppTextField(
                    label: 'Thứ tự hiển thị',
                    hint: '0',
                    controller: _order,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    validator: (value) =>
                        Validators.required(value, 'Vui lòng nhập thứ tự'),
                  ),
                  SwitchRow(
                    title: 'Hiển thị với khách hàng',
                    subtitle: 'Tắt để ẩn danh mục mà không cần xóa',
                    value: _isActive,
                    onChanged: (value) => setState(() => _isActive = value),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Lưu danh mục',
          isPrimary: true,
          onPressed: isBusy ? null : _submit,
        ),
      ],
    );
  }
}
