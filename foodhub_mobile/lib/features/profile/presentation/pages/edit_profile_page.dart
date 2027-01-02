import 'package:material_ui/material_ui.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/photo.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../data/models/customer_profile.dart';
import '../../data/repositories/profile_repository.dart';
import '../widgets/profile_avatar.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    super.key,
    required this.repository,
    required this.profile,
  });

  final ProfileRepository repository;
  final CustomerProfile profile;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> with ActionRunner {
  /// Giới hạn của máy chủ (`UpdateProfileRequest`).
  static const int _maxName = 150;

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late Photo? _avatar = widget.profile.avatar;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _clearServerErrors([_]) {
    if (_serverErrors.isNotEmpty) setState(() => _serverErrors = const {});
  }

  Future<void> _pickAvatar() async {
    final bytes = await pickPhoto(context, maxSize: 512);
    if (bytes != null && mounted) {
      setState(() => _avatar = Photo(bytes: bytes));
    }
  }

  Future<void> _submit() async {
    _clearServerErrors();
    if (!_formKey.currentState!.validate()) return;
    final saved = await perform(() async {
      try {
        return await widget.repository.updateProfile(
          CustomerProfile(
            fullName: _name.text.trim(),
            email: widget.profile.email,
            phone: Validators.normalizePhone(_phone.text),
            avatar: _avatar,
          ),
        );
      } on ApiException catch (error) {
        if (mounted) setState(() => _serverErrors = error.fieldErrors);
        rethrow;
      }
    }, success: 'Đã lưu thông tin');
    if (saved != null && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Thông tin cá nhân',
      body: Form(
        key: _formKey,
        child: DetailBody(
          children: [
            Center(child: ProfileAvatar(photo: _avatar, radius: 48)),
            Center(
              child: AppButton(label: 'Đổi ảnh', onPressed: _pickAvatar),
            ),
            AppCard(
              child: FormColumn(
                children: [
                  AppTextField(
                    label: 'Họ và tên',
                    hint: 'Ví dụ: Nguyễn Văn An',
                    controller: _name,
                    serverError: _serverErrors['fullName'],
                    onChanged: _clearServerErrors,
                    validator: (value) =>
                        Validators.required(value, 'Vui lòng nhập họ tên') ??
                        (value!.trim().length > _maxName
                            ? 'Họ tên tối đa $_maxName ký tự'
                            : null),
                  ),
                  AppTextField(
                    label: 'Số điện thoại',
                    hint: '0901 234 567',
                    controller: _phone,
                    serverError: _serverErrors['phone'],
                    onChanged: _clearServerErrors,
                    validator: Validators.phone,
                    keyboardType: TextInputType.phone,
                  ),
                  InfoRows({'Email': widget.profile.email}),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Lưu thay đổi',
          isPrimary: true,
          isLarge: true,
          onPressed: isBusy ? null : _submit,
        ),
      ],
    );
  }
}
