import 'package:material_ui/material_ui.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/photo.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../data/models/restaurant_profile.dart';
import '../../data/repositories/restaurant_owner_repository.dart';

/// Gửi hồ sơ mở nhà hàng hoặc sửa thông tin; đóng lại với true khi đã lưu.
class RestaurantFormPage extends StatefulWidget {
  const RestaurantFormPage({
    super.key,
    required this.repository,
    required this.isApplication,
    this.info,
  });

  final RestaurantOwnerRepository repository;
  final bool isApplication;
  final RestaurantInfo? info;

  @override
  State<RestaurantFormPage> createState() => _RestaurantFormPageState();
}

class _RestaurantFormPageState extends State<RestaurantFormPage>
    with ActionRunner {
  /// Giới hạn của máy chủ (`RestaurantRequest`).
  static const int _maxName = 200;
  static const int _maxAddress = 255;
  static const int _maxArea = 100;

  final _formKey = GlobalKey<FormState>();
  late final RestaurantInfo? _old = widget.info;
  late final _name = TextEditingController(text: _old?.name);
  late final _description = TextEditingController(text: _old?.description);
  late final _phone = TextEditingController(text: _old?.phone);
  late final _address = TextEditingController(text: _old?.addressLine);
  late final _ward = TextEditingController(text: _old?.ward);
  late final _district = TextEditingController(text: _old?.district);
  late final _city = TextEditingController(text: _old?.city);
  late String? _openTime = _old?.openTime;
  late String? _closeTime = _old?.closeTime;
  late Photo? _logo = _old?.logo;
  late Photo? _cover = _old?.cover;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    for (final controller in [
      _name,
      _description,
      _phone,
      _address,
      _ward,
      _district,
      _city,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _clearServerErrors([_]) {
    if (_serverErrors.isNotEmpty) setState(() => _serverErrors = const {});
  }

  /// [message] là null khi ô không bắt buộc.
  static FormFieldValidator<String> _text(int max, [String? message]) =>
      (value) =>
          (message == null ? null : Validators.required(value, message)) ??
          ((value ?? '').trim().length > max ? 'Tối đa $max ký tự' : null);

  Future<void> _submit() async {
    _clearServerErrors();
    if (!_formKey.currentState!.validate()) return;
    final info = RestaurantInfo(
      name: _name.text.trim(),
      description: _description.text.trim(),
      phone: Validators.normalizePhone(_phone.text),
      addressLine: _address.text.trim(),
      ward: _ward.text.trim(),
      district: _district.text.trim(),
      city: _city.text.trim(),
      openTime: _openTime!,
      closeTime: _closeTime!,
      logo: _logo,
      cover: _cover,
    );
    final saved = await perform(() async {
      try {
        return await (widget.isApplication
            ? widget.repository.submitApplication(info)
            : widget.repository.updateProfile(info));
      } on ApiException catch (error) {
        if (mounted) setState(() => _serverErrors = error.fieldErrors);
        rethrow;
      }
    }, success: widget.isApplication ? 'Đã gửi hồ sơ' : 'Đã lưu thông tin');
    if (saved != null && mounted) Navigator.of(context).pop(true);
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller, {
    required String name,
    FormFieldValidator<String>? validator,
    TextInputType? keyboardType,
  }) => AppTextField(
    label: label,
    hint: hint,
    controller: controller,
    validator: validator,
    serverError: _serverErrors[name],
    onChanged: _clearServerErrors,
    keyboardType: keyboardType,
  );

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: widget.isApplication ? 'Đăng ký mở nhà hàng' : 'Sửa nhà hàng',
      body: Form(
        key: _formKey,
        child: DetailBody(
          children: [
            SectionCard(
              title: 'Hình ảnh',
              child: FormColumn(
                children: [
                  PhotoField(
                    label: 'Ảnh bìa',
                    photo: _cover,
                    icon: Icons.image_outlined,
                    onPicked: (photo) => setState(() => _cover = photo),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 160,
                      child: PhotoField(
                        label: 'Ảnh đại diện',
                        photo: _logo,
                        icon: Icons.storefront,
                        aspectRatio: 1,
                        onPicked: (photo) => setState(() => _logo = photo),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Thông tin chung',
              child: FormColumn(
                children: [
                  _field(
                    'Tên nhà hàng',
                    'Ví dụ: Phở Thìn Lò Đúc',
                    _name,
                    name: 'name',
                    validator: _text(_maxName, 'Vui lòng nhập tên nhà hàng'),
                  ),
                  AppTextField(
                    label: 'Mô tả (không bắt buộc)',
                    hint: 'Món đặc trưng, phong cách phục vụ',
                    controller: _description,
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                    keyboardType: TextInputType.multiline,
                  ),
                  _field(
                    'Số điện thoại',
                    '0901 234 567',
                    _phone,
                    name: 'phone',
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
                    'Ví dụ: 19 Hai Bà Trưng',
                    _address,
                    name: 'addressLine',
                    validator: _text(_maxAddress, 'Vui lòng nhập địa chỉ'),
                  ),
                  FormPair(
                    _field(
                      'Phường/xã',
                      'Không bắt buộc',
                      _ward,
                      name: 'ward',
                      validator: _text(_maxArea),
                    ),
                    _field(
                      'Quận/huyện',
                      'Không bắt buộc',
                      _district,
                      name: 'district',
                      validator: _text(_maxArea),
                    ),
                  ),
                  _field(
                    'Tỉnh/thành phố',
                    'Ví dụ: TP.HCM',
                    _city,
                    name: 'city',
                    validator: _text(_maxArea, 'Vui lòng nhập tỉnh/thành phố'),
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Giờ hoạt động',
              child: FormPair(
                TimeField(
                  label: 'Giờ mở cửa',
                  value: _openTime,
                  onPicked: (time) => _openTime = time,
                  validator: (value) =>
                      value == null ? 'Vui lòng chọn giờ mở cửa' : null,
                ),
                TimeField(
                  label: 'Giờ đóng cửa',
                  value: _closeTime,
                  onPicked: (time) => _closeTime = time,
                  validator: (value) => value == null
                      ? 'Vui lòng chọn giờ đóng cửa'
                      : value == _openTime
                      ? 'Phải khác giờ mở cửa'
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: widget.isApplication ? 'Gửi hồ sơ' : 'Lưu thay đổi',
          isPrimary: true,
          isLarge: true,
          onPressed: isBusy ? null : _submit,
        ),
      ],
    );
  }
}
