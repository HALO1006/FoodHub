import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/photo.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../../category/data/models/food_category.dart';
import '../../../product/data/models/product.dart';
import '../../data/repositories/restaurant_owner_repository.dart';
import 'option_group_form_page.dart';

typedef _FormData = ({Product? product, List<FoodCategory> categories});

/// Thêm món khi [productId] là null, ngược lại thì sửa; đóng lại với true khi đã lưu.
class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, required this.repository, this.productId});

  final RestaurantOwnerRepository repository;
  final String? productId;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  late final _data = DataLoader<_FormData>(_fetch)..load();

  @override
  void dispose() {
    _data.dispose();
    super.dispose();
  }

  Future<_FormData> _fetch() async {
    final id = widget.productId;
    return (
      categories: await widget.repository.categories(),
      product: id == null ? null : await widget.repository.product(id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.productId == null ? 'Thêm món' : 'Sửa món';
    return ListenableBuilder(
      listenable: _data,
      builder: (context, _) {
        final data = _data.error == null ? _data.data : null;
        return data == null
            ? DetailScaffold(
                title: title,
                body: LoadView<_FormData>(
                  loader: _data,
                  builder: (_, _) => const SizedBox.shrink(),
                ),
              )
            : _ProductForm(
                title: title,
                repository: widget.repository,
                product: data.product,
                categories: data.categories,
              );
      },
    );
  }
}

class _ProductForm extends StatefulWidget {
  const _ProductForm({
    required this.title,
    required this.repository,
    required this.product,
    required this.categories,
  });

  final String title;
  final RestaurantOwnerRepository repository;
  final Product? product;
  final List<FoodCategory> categories;

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> with ActionRunner {
  /// Giới hạn của máy chủ (`ProductRequest`).
  static const int _maxName = 200;

  final _formKey = GlobalKey<FormState>();
  late final Product? _old = widget.product;
  late final _name = TextEditingController(text: _old?.name);
  late final _description = TextEditingController(text: _old?.description);
  late final _basePrice = _number(_old?.basePrice);
  late final _salePrice = _number(_old?.salePrice);
  late final _minutes = _number(_old?.preparationMinutes ?? 15);

  /// Danh mục đã bị xóa thì coi như chưa chọn.
  late String? _categoryId =
      widget.categories.any((category) => category.id == _old?.categoryId)
      ? _old?.categoryId
      : null;
  late Photo? _photo = _old?.photo;
  late bool _isAvailable = _old?.isAvailable ?? true;
  late bool _isFeatured = _old?.isFeatured ?? false;
  late List<OptionGroup> _groups = _old?.optionGroups ?? const [];
  Map<String, String> _serverErrors = const {};

  static TextEditingController _number(int? value) =>
      TextEditingController(text: value?.toString());

  @override
  void dispose() {
    for (final controller in [
      _name,
      _description,
      _basePrice,
      _salePrice,
      _minutes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _clearServerErrors([_]) {
    if (_serverErrors.isNotEmpty) setState(() => _serverErrors = const {});
  }

  static String? _validateName(String? value) =>
      Validators.required(value, 'Vui lòng nhập tên món') ??
      (value!.trim().length > _maxName ? 'Tên tối đa $_maxName ký tự' : null);

  static String? _validateBasePrice(String? value) {
    final price = int.tryParse(value ?? '');
    if (price == null) return 'Vui lòng nhập giá bán';
    return price > 0 ? null : 'Giá bán phải lớn hơn 0';
  }

  String? _validateSalePrice(String? value) {
    final sale = int.tryParse(value ?? '');
    if (sale == null) return null;
    if (sale <= 0) return 'Giá ưu đãi phải lớn hơn 0';
    final base = int.tryParse(_basePrice.text);
    return base != null && sale > base ? 'Không được lớn hơn giá bán' : null;
  }

  Future<void> _editGroup([int? index]) async {
    final group = await Navigator.of(context).push<OptionGroup>(
      MaterialPageRoute(
        builder: (_) =>
            OptionGroupFormPage(group: index == null ? null : _groups[index]),
      ),
    );
    if (group == null || !mounted) return;
    setState(() {
      _groups = index == null
          ? [..._groups, group]
          : [for (final (i, old) in _groups.indexed) i == index ? group : old];
    });
  }

  Future<void> _deleteGroup(OptionGroup group) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa nhóm tùy chọn?',
      message: 'Nhóm ${group.name} và các lựa chọn bên trong sẽ bị xóa.',
      confirmLabel: 'Xóa nhóm',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _groups = [
        for (final old in _groups)
          if (!identical(old, group)) old,
      ];
    });
  }

  Future<void> _submit() async {
    _clearServerErrors();
    if (!_formKey.currentState!.validate()) return;
    final product = Product(
      id: _old?.id,
      name: _name.text.trim(),
      description: _description.text.trim(),
      categoryId: _categoryId,
      basePrice: int.parse(_basePrice.text),
      salePrice: int.tryParse(_salePrice.text),
      isAvailable: _isAvailable,
      isFeatured: _isFeatured,
      preparationMinutes: int.parse(_minutes.text),
      soldCount: _old?.soldCount ?? 0,
      photo: _photo,
      optionGroups: _groups,
    );
    final saved = await perform(() async {
      try {
        return await widget.repository.saveProduct(product);
      } on ApiException catch (error) {
        if (mounted) setState(() => _serverErrors = error.fieldErrors);
        rethrow;
      }
    }, success: 'Đã lưu món ${product.name}');
    if (saved != null && mounted) Navigator.of(context).pop(true);
  }

  Widget _numberField(
    String label,
    String hint,
    TextEditingController controller, {
    required String name,
    FormFieldValidator<String>? validator,
    int maxDigits = 9,
  }) => AppTextField(
    label: label,
    hint: hint,
    controller: controller,
    validator: validator,
    serverError: _serverErrors[name],
    onChanged: _clearServerErrors,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(maxDigits),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: widget.title,
      body: Form(
        key: _formKey,
        child: DetailBody(
          children: [
            SectionCard(
              title: 'Thông tin món',
              child: FormColumn(
                children: [
                  PhotoField(
                    label: 'Ảnh món',
                    photo: _photo,
                    icon: Icons.restaurant_outlined,
                    onPicked: (photo) => setState(() => _photo = photo),
                  ),
                  AppTextField(
                    label: 'Tên món',
                    hint: 'Ví dụ: Phở bò tái nạm',
                    controller: _name,
                    validator: _validateName,
                    serverError: _serverErrors['name'],
                    onChanged: _clearServerErrors,
                  ),
                  _CategoryField(
                    categories: widget.categories,
                    value: _categoryId,
                    onChanged: (id) => _categoryId = id,
                  ),
                  AppTextField(
                    label: 'Mô tả (không bắt buộc)',
                    hint: 'Thành phần, hương vị',
                    controller: _description,
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                    keyboardType: TextInputType.multiline,
                  ),
                  FormPair(
                    _numberField(
                      'Giá bán (đ)',
                      'Ví dụ: 65000',
                      _basePrice,
                      name: 'basePrice',
                      validator: _validateBasePrice,
                    ),
                    _numberField(
                      'Giá ưu đãi (đ)',
                      'Không bắt buộc',
                      _salePrice,
                      name: 'salePrice',
                      validator: _validateSalePrice,
                    ),
                  ),
                  _numberField(
                    'Thời gian chuẩn bị (phút)',
                    'Ví dụ: 15',
                    _minutes,
                    name: 'preparationMinutes',
                    maxDigits: 3,
                    validator: (value) => Validators.required(
                      value,
                      'Vui lòng nhập thời gian chuẩn bị',
                    ),
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Size và topping',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  if (_groups.isEmpty)
                    const Text(
                      'Món chưa có nhóm tùy chọn nào.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  for (final (i, group) in _groups.indexed)
                    _GroupTile(
                      group: group,
                      onEdit: () => _editGroup(i),
                      onDelete: () => _deleteGroup(group),
                    ),
                  AppButton(label: 'Thêm nhóm tùy chọn', onPressed: _editGroup),
                  const Text(
                    'Thay đổi ở đây được lưu khi bạn bấm "Lưu món".',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Bán hàng',
              child: Column(
                children: [
                  SwitchRow(
                    title: 'Còn bán',
                    subtitle: 'Tắt khi hết món, khách sẽ không đặt được',
                    value: _isAvailable,
                    onChanged: (value) => setState(() => _isAvailable = value),
                  ),
                  SwitchRow(
                    title: 'Món nổi bật',
                    subtitle: 'Ưu tiên giới thiệu với khách',
                    value: _isFeatured,
                    onChanged: (value) => setState(() => _isFeatured = value),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Lưu món',
          isPrimary: true,
          isLarge: true,
          onPressed: isBusy ? null : _submit,
        ),
      ],
    );
  }
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({
    required this.categories,
    required this.value,
    required this.onChanged,
  });

  final List<FoodCategory> categories;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Danh mục',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: value,
          hint: const Text('Chọn danh mục'),
          validator: (value) => value == null ? 'Vui lòng chọn danh mục' : null,
          style: const TextStyle(
            fontFamily: 'BeVietnamPro',
            fontSize: 15,
            color: AppColors.text,
          ),
          items: [
            for (final category in categories)
              DropdownMenuItem(value: category.id, child: Text(category.name)),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.group,
    required this.onEdit,
    required this.onDelete,
  });

  final OptionGroup group;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 12),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  group.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Sửa nhóm ${group.name}',
                icon: const Icon(Icons.edit_outlined),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Xóa nhóm ${group.name}',
                icon: const Icon(Icons.delete_outline),
                color: AppColors.error,
                onPressed: onDelete,
              ),
            ],
          ),
          Text(
            group.rule,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          for (final option in group.options)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      option.isAvailable ? option.name : '${option.name} (hết)',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('+${Formatters.money(option.extraPrice)}'),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
