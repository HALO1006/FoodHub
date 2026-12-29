import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../data/models/shipper_profile.dart';
import '../../data/repositories/shipper_repository.dart';
import '../widgets/offline_banner.dart';
import '../widgets/shipper_avatar.dart';

/// Gửi hồ sơ đăng ký hoặc sửa hồ sơ đã duyệt; đóng lại với true khi đã lưu.
class ShipperFormPage extends StatefulWidget {
  const ShipperFormPage({
    super.key,
    required this.repository,
    required this.isApplication,
    this.info,
  });

  final ShipperRepository repository;
  final bool isApplication;
  final ShipperInfo? info;

  @override
  State<ShipperFormPage> createState() => _ShipperFormPageState();
}

class _ShipperFormPageState extends State<ShipperFormPage> with ActionRunner {
  /// Biển số xe máy sau khi bỏ dấu cách, dấu chấm và gạch nối.
  static final RegExp _plate = RegExp(r'^\d{2}[A-ZĐ]{1,2}\d{4,6}$');
  static final RegExp _separators = RegExp(r'[\s.\-]');

  final _formKey = GlobalKey<FormState>();
  late final ShipperInfo? _old = widget.info;
  late final _fullName = TextEditingController(text: _old?.fullName);
  late final _phone = TextEditingController(text: _old?.phone);
  late final _identity = TextEditingController(text: _old?.identityNumber);
  late final _area = TextEditingController(text: _old?.area);
  late final _vehicleName = TextEditingController(text: _old?.vehicleName);
  late final _vehicleColor = TextEditingController(text: _old?.vehicleColor);
  late final _licensePlate = TextEditingController(text: _old?.licensePlate);
  late final _license = TextEditingController(text: _old?.licenseNumber);
  late VehicleType _type = _old?.vehicleType ?? VehicleType.motorbike;
  late Uint8List? _avatarBytes = _old?.avatarBytes;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    for (final controller in [
      _fullName,
      _phone,
      _identity,
      _area,
      _vehicleName,
      _vehicleColor,
      _licensePlate,
      _license,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _clearServerErrors([_]) {
    if (_serverErrors.isNotEmpty) setState(() => _serverErrors = const {});
  }

  static FormFieldValidator<String> _required(String message) =>
      (value) => Validators.required(value, message);

  static String? _twelveDigits(String? value, String name) {
    final length = value?.length ?? 0;
    if (length == 0) return 'Vui lòng nhập $name';
    return length == 12 ? null : 'Phải đủ 12 chữ số';
  }

  static String? _validatePlate(String? value) {
    final text = (value ?? '').toUpperCase().replaceAll(_separators, '');
    if (text.isEmpty) return 'Vui lòng nhập biển số xe';
    return _plate.hasMatch(text)
        ? null
        : 'Biển số không hợp lệ, ví dụ: 59-X1 123.45';
  }

  /// Xe máy điện công suất nhỏ không cần giấy phép lái xe.
  String? _validateLicense(String? value) =>
      _type == VehicleType.electric && (value ?? '').isEmpty
      ? null
      : _twelveDigits(value, 'số giấy phép lái xe');

  ShipperInfo get _info => ShipperInfo(
    fullName: _fullName.text.trim(),
    phone: Validators.normalizePhone(_phone.text),
    identityNumber: _identity.text,
    area: _area.text.trim(),
    vehicleType: _type,
    vehicleName: _vehicleName.text.trim(),
    vehicleColor: _vehicleColor.text.trim(),
    licensePlate: _licensePlate.text.trim().toUpperCase(),
    licenseNumber: _license.text,
    avatarUrl: _old?.avatarUrl,
    avatarBytes: _avatarBytes,
  );

  Future<void> _pickAvatar() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
      );
      final bytes = await file?.readAsBytes();
      if (bytes != null && mounted) setState(() => _avatarBytes = bytes);
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được thư viện ảnh.')),
      );
    }
  }

  Future<void> _submit() async {
    _clearServerErrors();
    if (!_formKey.currentState!.validate()) return;
    final info = _info;
    final saved = await perform(() async {
      try {
        return await (widget.isApplication
            ? widget.repository.submitApplication(info)
            : widget.repository.updateProfile(info));
      } on ApiException catch (error) {
        if (mounted) setState(() => _serverErrors = error.fieldErrors);
        rethrow;
      }
    }, success: widget.isApplication ? 'Đã gửi hồ sơ' : 'Đã lưu hồ sơ');
    if (saved != null && mounted) Navigator.of(context).pop(true);
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller, {
    required String name,
    FormFieldValidator<String>? validator,
    TextInputType? keyboardType,
    bool isDigits = false,
  }) => AppTextField(
    label: label,
    hint: hint,
    controller: controller,
    validator: validator,
    serverError: _serverErrors[name],
    onChanged: _clearServerErrors,
    keyboardType: isDigits ? TextInputType.number : keyboardType,
    inputFormatters: isDigits
        ? [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(12),
          ]
        : null,
  );

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: widget.isApplication ? 'Đăng ký Shipper' : 'Sửa hồ sơ',
      body: OfflineBanner(
        isOnline: widget.repository.isOnline,
        child: Form(
          key: _formKey,
          child: DetailBody(
            children: [
              SectionCard(
                title: 'Thông tin cá nhân',
                child: FormColumn(
                  children: [
                    Column(
                      children: [
                        ShipperAvatar(info: _info, radius: 40),
                        TextButton(
                          onPressed: _pickAvatar,
                          child: const Text('Chọn ảnh đại diện'),
                        ),
                      ],
                    ),
                    _field(
                      'Họ và tên',
                      'Như trên căn cước công dân',
                      _fullName,
                      name: 'fullName',
                      validator: _required('Vui lòng nhập họ và tên'),
                    ),
                    _field(
                      'Số điện thoại',
                      '0901 234 567',
                      _phone,
                      name: 'phone',
                      validator: Validators.phone,
                      keyboardType: TextInputType.phone,
                    ),
                    _field(
                      'Số căn cước công dân',
                      '12 chữ số',
                      _identity,
                      name: 'identityNumber',
                      validator: (value) =>
                          _twelveDigits(value, 'số căn cước công dân'),
                      isDigits: true,
                    ),
                    _field(
                      'Khu vực hoạt động',
                      'Ví dụ: Quận 1, TP.HCM',
                      _area,
                      name: 'area',
                      validator: _required('Vui lòng nhập khu vực hoạt động'),
                    ),
                  ],
                ),
              ),
              SectionCard(
                title: 'Thông tin xe',
                child: FormColumn(
                  children: [
                    SegmentedButton<VehicleType>(
                      showSelectedIcon: false,
                      segments: [
                        for (final type in VehicleType.values)
                          ButtonSegment(value: type, label: Text(type.label)),
                      ],
                      selected: {_type},
                      onSelectionChanged: (value) =>
                          setState(() => _type = value.first),
                    ),
                    _field(
                      'Dòng xe',
                      'Ví dụ: Honda Wave Alpha',
                      _vehicleName,
                      name: 'vehicleName',
                      validator: _required('Vui lòng nhập dòng xe'),
                    ),
                    _field(
                      'Màu xe',
                      'Ví dụ: Đỏ',
                      _vehicleColor,
                      name: 'vehicleColor',
                      validator: _required('Vui lòng nhập màu xe'),
                    ),
                    _field(
                      'Biển số xe',
                      'Ví dụ: 59-X1 123.45',
                      _licensePlate,
                      name: 'licensePlate',
                      validator: _validatePlate,
                    ),
                    _field(
                      _type == VehicleType.electric
                          ? 'Số giấy phép lái xe (nếu có)'
                          : 'Số giấy phép lái xe',
                      '12 chữ số',
                      _license,
                      name: 'licenseNumber',
                      validator: _validateLicense,
                      isDigits: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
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
