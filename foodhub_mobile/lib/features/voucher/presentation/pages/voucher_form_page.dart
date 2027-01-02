import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/form_parts.dart';
import '../../data/models/voucher.dart';
import '../../data/repositories/voucher_repository.dart';

/// Thêm hoặc sửa voucher; đóng lại với true khi đã lưu.
class VoucherFormPage extends StatefulWidget {
  const VoucherFormPage({super.key, required this.repository, this.voucher});

  final VoucherRepository repository;
  final Voucher? voucher;

  @override
  State<VoucherFormPage> createState() => _VoucherFormPageState();
}

class _VoucherFormPageState extends State<VoucherFormPage> with ActionRunner {
  /// Giới hạn của máy chủ (`VoucherRequest`).
  static const int _maxCode = 50;
  static const int _maxTitle = 150;
  static final RegExp _codePattern = RegExp(r'^[A-Z0-9]+$');

  final _formKey = GlobalKey<FormState>();
  late final Voucher? _old = widget.voucher;
  late final _code = TextEditingController(text: _old?.code);
  late final _title = TextEditingController(text: _old?.title);
  late final _description = TextEditingController(text: _old?.description);
  late final _value = _number(_old?.discountValue);
  late final _maxDiscount = _number(_old?.maxDiscountAmount);
  late final _minOrder = _number(_old?.minOrderAmount);
  late final _limit = _number(_old?.usageLimit);
  late final _perUser = _number(_old?.usageLimitPerUser ?? 1);
  late DiscountType _type = _old?.discountType ?? DiscountType.percentage;
  late DateTime? _startAt = _old?.startAt;
  late DateTime? _endAt = _old?.endAt;
  late bool _isActive = _old?.isActive ?? true;
  Map<String, String> _serverErrors = const {};

  static TextEditingController _number(int? value) =>
      TextEditingController(text: value?.toString());

  @override
  void dispose() {
    for (final controller in [
      _code,
      _title,
      _description,
      _value,
      _maxDiscount,
      _minOrder,
      _limit,
      _perUser,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _clearServerErrors([_]) {
    if (_serverErrors.isNotEmpty) setState(() => _serverErrors = const {});
  }

  static String? _validateCode(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Vui lòng nhập mã voucher';
    if (text.length > _maxCode) return 'Mã tối đa $_maxCode ký tự';
    return _codePattern.hasMatch(text.toUpperCase())
        ? null
        : 'Mã chỉ gồm chữ không dấu và số';
  }

  static String? _validateTitle(String? value) =>
      Validators.required(value, 'Vui lòng nhập tên voucher') ??
      (value!.trim().length > _maxTitle ? 'Tên tối đa $_maxTitle ký tự' : null);

  String? _validateValue(String? value) {
    final amount = int.tryParse(value ?? '');
    if (amount == null) return 'Vui lòng nhập mức giảm';
    if (amount <= 0) return 'Mức giảm phải lớn hơn 0';
    if (_type == DiscountType.percentage && amount > 100) {
      return 'Phần trăm giảm không được vượt quá 100';
    }
    return null;
  }

  String? _validateLimit(String? value) {
    final limit = int.tryParse(value ?? '');
    if (limit == null) return null;
    if (limit <= 0) return 'Số lượt phải lớn hơn 0';
    final used = _old?.usedCount ?? 0;
    return limit < used ? 'Không được ít hơn $used lượt đã dùng' : null;
  }

  String? _validatePerUser(String? value) {
    final perUser = int.tryParse(value ?? '');
    if (perUser == null || perUser <= 0) return 'Số lượt phải lớn hơn 0';
    final limit = int.tryParse(_limit.text);
    return limit != null && perUser > limit
        ? 'Không được nhiều hơn tổng số lượt'
        : null;
  }

  String? _validateEnd(DateTime? _) {
    final start = _startAt;
    final end = _endAt;
    if (end == null) return 'Vui lòng chọn ngày kết thúc';
    return start != null && !end.isAfter(start)
        ? 'Ngày kết thúc không được trước ngày bắt đầu'
        : null;
  }

  Future<void> _submit() async {
    _clearServerErrors();
    if (!_formKey.currentState!.validate()) return;
    final voucher = Voucher(
      id: _old?.id,
      restaurantId: _old?.restaurantId,
      restaurantName: _old?.restaurantName,
      code: _code.text.trim().toUpperCase(),
      title: _title.text.trim(),
      description: _description.text.trim(),
      discountType: _type,
      discountValue: int.parse(_value.text),
      // Mức trần chỉ có nghĩa khi giảm theo phần trăm.
      maxDiscountAmount: _type == DiscountType.percentage
          ? int.tryParse(_maxDiscount.text)
          : null,
      minOrderAmount: int.tryParse(_minOrder.text) ?? 0,
      usageLimit: int.tryParse(_limit.text),
      usageLimitPerUser: int.parse(_perUser.text),
      usedCount: _old?.usedCount ?? 0,
      startAt: _startAt!,
      endAt: _endAt!,
      isActive: _isActive,
    );
    final saved = await perform(() async {
      try {
        return await widget.repository.saveVoucher(voucher);
      } on ApiException catch (error) {
        if (mounted) setState(() => _serverErrors = error.fieldErrors);
        rethrow;
      }
    }, success: 'Đã lưu mã ${voucher.code}');
    if (saved != null && mounted) Navigator.of(context).pop(true);
  }

  Widget _numberField(
    String label,
    String hint,
    TextEditingController controller, [
    FormFieldValidator<String>? validator,
  ]) => AppTextField(
    label: label,
    hint: hint,
    controller: controller,
    validator: validator,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(9),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final isPercentage = _type == DiscountType.percentage;
    return DetailScaffold(
      title: _old == null ? 'Thêm voucher' : 'Sửa voucher',
      body: Form(
        key: _formKey,
        child: DetailBody(
          children: [
            SectionCard(
              title: 'Thông tin chung',
              child: FormColumn(
                children: [
                  AppTextField(
                    label: 'Mã voucher',
                    hint: 'Ví dụ: THANKYOU25',
                    controller: _code,
                    validator: _validateCode,
                    serverError: _serverErrors['code'],
                    onChanged: _clearServerErrors,
                  ),
                  AppTextField(
                    label: 'Tên voucher',
                    hint: 'Ví dụ: Tri ân khách hàng',
                    controller: _title,
                    validator: _validateTitle,
                  ),
                  AppTextField(
                    label: 'Mô tả (không bắt buộc)',
                    hint: 'Điều kiện áp dụng, ghi chú',
                    controller: _description,
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                    keyboardType: TextInputType.multiline,
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Mức giảm',
              child: FormColumn(
                children: [
                  SegmentedButton<DiscountType>(
                    showSelectedIcon: false,
                    segments: [
                      for (final type in DiscountType.values)
                        ButtonSegment(value: type, label: Text(type.label)),
                    ],
                    selected: {_type},
                    onSelectionChanged: (value) =>
                        setState(() => _type = value.first),
                  ),
                  _numberField(
                    isPercentage ? 'Phần trăm giảm (%)' : 'Số tiền giảm (đ)',
                    isPercentage ? 'Từ 1 đến 100' : 'Ví dụ: 25000',
                    _value,
                    _validateValue,
                  ),
                  if (isPercentage)
                    _numberField(
                      'Giảm tối đa (đ)',
                      'Để trống nếu không giới hạn',
                      _maxDiscount,
                    ),
                  _numberField('Đơn tối thiểu (đ)', '0', _minOrder),
                ],
              ),
            ),
            SectionCard(
              title: 'Thời gian và lượt dùng',
              child: FormColumn(
                children: [
                  FormPair(
                    DateField(
                      label: 'Ngày bắt đầu',
                      value: _startAt,
                      onPicked: (date) => _startAt = date,
                      validator: (value) =>
                          value == null ? 'Vui lòng chọn ngày bắt đầu' : null,
                    ),
                    DateField(
                      label: 'Ngày kết thúc',
                      value: _endAt,
                      // Voucher dùng được đến hết ngày kết thúc.
                      onPicked: (date) => _endAt = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        23,
                        59,
                        59,
                      ),
                      validator: _validateEnd,
                    ),
                  ),
                  FormPair(
                    _numberField(
                      'Tổng số lượt',
                      'Không giới hạn',
                      _limit,
                      _validateLimit,
                    ),
                    _numberField(
                      'Lượt mỗi khách',
                      '1',
                      _perUser,
                      _validatePerUser,
                    ),
                  ),
                  SwitchRow(
                    title: 'Kích hoạt voucher',
                    subtitle: 'Khách chỉ dùng được mã đang kích hoạt',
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
          label: 'Lưu voucher',
          isPrimary: true,
          onPressed: isBusy ? null : _submit,
        ),
      ],
    );
  }
}
