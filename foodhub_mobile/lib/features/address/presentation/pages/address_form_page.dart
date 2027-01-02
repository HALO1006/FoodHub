import 'package:material_ui/material_ui.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../data/models/address.dart';
import '../../data/repositories/address_repository.dart';

/// Thêm địa chỉ khi [address] là null, ngược lại thì sửa; đóng lại với true khi đã lưu.
class AddressFormPage extends StatefulWidget {
  const AddressFormPage({super.key, required this.repository, this.address});

  final AddressRepository repository;
  final Address? address;

  @override
  State<AddressFormPage> createState() => _AddressFormPageState();
}

class _AddressFormPageState extends State<AddressFormPage> with ActionRunner {
  final _formKey = GlobalKey<FormState>();
  late final Address? _old = widget.address;
  late final _label = TextEditingController(text: _old?.label);
  late final _name = TextEditingController(text: _old?.recipientName);
  late final _phone = TextEditingController(text: _old?.recipientPhone);
  late final _street = TextEditingController(text: _old?.streetAddress);
  late final _ward = TextEditingController(text: _old?.ward);
  late final _district = TextEditingController(text: _old?.district);
  late final _city = TextEditingController(text: _old?.city);
  late final _note = TextEditingController(text: _old?.note);
  late bool _isDefault = _old?.isDefault ?? false;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    for (final controller in [
      _label,
      _name,
      _phone,
      _street,
      _ward,
      _district,
      _city,
      _note,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _clearServerErrors([_]) {
    if (_serverErrors.isNotEmpty) setState(() => _serverErrors = const {});
  }

  Future<void> _submit() async {
    _clearServerErrors();
    if (!_formKey.currentState!.validate()) return;
    final address = Address(
      id: _old?.id,
      label: _label.text.trim(),
      recipientName: _name.text.trim(),
      recipientPhone: Validators.normalizePhone(_phone.text),
      streetAddress: _street.text.trim(),
      ward: _ward.text.trim(),
      district: _district.text.trim(),
      city: _city.text.trim(),
      note: _note.text.trim(),
      isDefault: _isDefault,
    );
    final saved = await perform(() async {
      try {
        return await widget.repository.saveAddress(address);
      } on ApiException catch (error) {
        if (mounted) setState(() => _serverErrors = error.fieldErrors);
        rethrow;
      }
    }, success: 'Đã lưu địa chỉ');
    if (saved != null && mounted) Navigator.of(context).pop(true);
  }

  /// [name] là tên trường của máy chủ (`AddressRequest`), [max] là giới hạn của nó.
  Widget _field(
    String label,
    String hint,
    TextEditingController controller, {
    required String name,
    required int max,
    String? required,
  }) => AppTextField(
    label: label,
    hint: hint,
    controller: controller,
    serverError: _serverErrors[name],
    onChanged: _clearServerErrors,
    validator: (value) =>
        (required == null ? null : Validators.required(value, required)) ??
        ((value ?? '').trim().length > max ? 'Tối đa $max ký tự' : null),
  );

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: _old == null ? 'Thêm địa chỉ' : 'Sửa địa chỉ',
      body: Form(
        key: _formKey,
        child: DetailBody(
          children: [
            SectionCard(
              title: 'Người nhận',
              child: FormColumn(
                children: [
                  _field(
                    'Họ và tên',
                    'Ví dụ: Nguyễn Văn An',
                    _name,
                    name: 'recipientName',
                    max: 150,
                    required: 'Vui lòng nhập tên người nhận',
                  ),
                  AppTextField(
                    label: 'Số điện thoại',
                    hint: '0901 234 567',
                    controller: _phone,
                    serverError: _serverErrors['recipientPhone'],
                    onChanged: _clearServerErrors,
                    validator: Validators.phone,
                    keyboardType: TextInputType.phone,
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Địa chỉ',
              child: FormColumn(
                children: [
                  _field(
                    'Số nhà, tên đường',
                    'Ví dụ: 2 Lê Lợi',
                    _street,
                    name: 'streetAddress',
                    max: 255,
                    required: 'Vui lòng nhập số nhà, tên đường',
                  ),
                  FormPair(
                    _field(
                      'Phường/xã',
                      'Không bắt buộc',
                      _ward,
                      name: 'ward',
                      max: 100,
                    ),
                    _field(
                      'Quận/huyện',
                      'Không bắt buộc',
                      _district,
                      name: 'district',
                      max: 100,
                    ),
                  ),
                  _field(
                    'Tỉnh/thành phố',
                    'Ví dụ: TP.HCM',
                    _city,
                    name: 'city',
                    max: 100,
                    required: 'Vui lòng nhập tỉnh/thành phố',
                  ),
                  _field(
                    'Tên gợi nhớ',
                    'Ví dụ: Nhà, Văn phòng',
                    _label,
                    name: 'label',
                    max: 50,
                  ),
                  _field(
                    'Ghi chú cho shipper',
                    'Ví dụ: gửi ở quầy lễ tân',
                    _note,
                    name: 'note',
                    max: 500,
                  ),
                ],
              ),
            ),
            AppCard(
              child: SwitchRow(
                title: 'Địa chỉ mặc định',
                subtitle: 'Tự chọn khi đặt hàng',
                value: _isDefault,
                onChanged: (value) => setState(() => _isDefault = value),
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Lưu địa chỉ',
          isPrimary: true,
          isLarge: true,
          onPressed: isBusy ? null : _submit,
        ),
      ],
    );
  }
}
