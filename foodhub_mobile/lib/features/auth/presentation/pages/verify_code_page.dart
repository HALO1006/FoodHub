import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/password_reset.dart';
import '../state/auth_scope.dart';
import '../widgets/auth_parts.dart';
import '../widgets/auth_scaffold.dart';

/// Bước 2/3 khôi phục mật khẩu: nhập mã 6 chữ số đã gửi qua email.
class VerifyCodePage extends StatefulWidget {
  const VerifyCodePage({super.key, required this.args});

  final VerifyCodeArgs args;

  @override
  State<VerifyCodePage> createState() => _VerifyCodePageState();
}

class _VerifyCodePageState extends State<VerifyCodePage> {
  static const _length = 6;

  final _code = TextEditingController();
  final _focus = FocusNode();
  late ResetCodeRequest _request = widget.args.request;
  Timer? _timer;
  int _secondsLeft = 0;
  bool _loading = false;
  bool _resending = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _code.addListener(_onCodeChanged);
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _request.resendAfterSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) timer.cancel();
      setState(() => _secondsLeft--);
    });
  }

  void _onCodeChanged() {
    setState(() => _error = null);
    if (_code.text.length == _length) _submit();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (_code.text.length != _length) {
      setState(() => _error = 'Vui lòng nhập đủ 6 chữ số');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await AuthScope.read(context)
          .verifyResetCode(widget.args.identifier, _code.text);
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        AppRouter.resetPassword,
        arguments: ResetPasswordArgs(
          identifier: widget.args.identifier,
          token: token,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      _code.removeListener(_onCodeChanged);
      _code.clear();
      _code.addListener(_onCodeChanged);
      setState(() {
        _loading = false;
        _error = e.message;
      });
      _focus.requestFocus();
    }
  }

  Future<void> _resend() async {
    if (_resending || _secondsLeft > 0) return;
    setState(() {
      _resending = true;
      _error = null;
      _notice = null;
    });
    try {
      final request = await AuthScope.read(context)
          .requestResetCode(widget.args.identifier);
      if (!mounted) return;
      _request = request;
      setState(() {
        _resending = false;
        _notice = 'Đã gửi mã mới. Vui lòng kiểm tra email.';
      });
      _startCountdown();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _resending = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final devCode = _request.devCode;
    return AuthScaffold(
      title: 'Xác thực mã OTP',
      showAvatar: false,
      child: Column(
        children: [
          const SizedBox(height: 8),
          const AuthBadgeIcon(icon: Icons.mark_email_read_outlined),
          const SizedBox(height: 10),
          const AuthHeading(
            title: 'Xác thực mã OTP',
            subtitle: 'Nếu tài khoản tồn tại, mã xác thực 6 chữ số đã được gửi đến email đăng ký của tài khoản',
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  widget.args.identifier,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Đổi tài khoản',
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.primaryDark,
                ),
                onPressed: () => Navigator.maybePop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _CodeBoxes(
            controller: _code,
            focusNode: _focus,
            length: _length,
            enabled: !_loading,
          ),
          const SizedBox(height: 18),
          _ResendRow(
            secondsLeft: _secondsLeft,
            resending: _resending,
            onResend: _resend,
          ),
          const SizedBox(height: 18),
          if (devCode != null)
            _DevCodeNotice(code: devCode, onUse: () => _code.text = devCode),
          if (_notice != null) SuccessMessage(_notice!),
          if (_error != null) ErrorMessage(_error!),
          PrimaryButton(
            label: 'Xác nhận & Tiếp tục',
            isLoading: _loading,
            onPressed: _submit,
          ),
          const SizedBox(height: 16),
          const Text(
            'Không thấy email? Hãy kiểm tra thư mục Spam hoặc Quảng cáo.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Sáu ô hiển thị mã; một ô nhập trong suốt nằm trên cùng nhận bàn phím và tự điền mã.
class _CodeBoxes extends StatelessWidget {
  const _CodeBoxes({
    required this.controller,
    required this.focusNode,
    required this.length,
    required this.enabled,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ListenableBuilder(
          listenable: Listenable.merge([controller, focusNode]),
          builder: (context, _) {
            final text = controller.text;
            return Row(
              children: [
                for (var i = 0; i < length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _Box(
                      digit: i < text.length ? text[i] : null,
                      active:
                          focusNode.hasFocus &&
                          (i == text.length ||
                              (i == length - 1 && text.length == length)),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: enabled,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: length,
              showCursor: false,
              enableInteractiveSelection: false,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                counterText: '',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.digit, required this.active});

  final String? digit;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.9,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: digit == null && !active ? AppColors.field : Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.mutedDark,
            width: active ? 1.6 : 1,
          ),
          boxShadow: digit != null || active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          digit ?? '',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _ResendRow extends StatelessWidget {
  const _ResendRow({
    required this.secondsLeft,
    required this.resending,
    required this.onResend,
  });

  final int secondsLeft;
  final bool resending;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    if (secondsLeft > 0) {
      final time =
          '${(secondsLeft ~/ 60).toString().padLeft(2, '0')}:${(secondsLeft % 60).toString().padLeft(2, '0')}';
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.muted,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.schedule, size: 18, color: AppColors.primaryDark),
            const SizedBox(width: 6),
            Flexible(
              child: Text.rich(
                TextSpan(
                  text: 'Gửi lại mã sau ',
                  children: [
                    TextSpan(
                      text: time,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return TextButton.icon(
      onPressed: resending ? null : onResend,
      icon: resending
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.refresh, size: 18),
      label: const Text('Gửi lại mã'),
    );
  }
}

/// Máy chủ chạy chế độ phát triển (chưa cấu hình email) thì trả mã về để thử.
class _DevCodeNotice extends StatelessWidget {
  const _DevCodeNotice({required this.code, required this.onUse});

  final String code;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        children: [
          const Icon(Icons.developer_mode, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Chế độ phát triển: mã là $code',
              style: const TextStyle(fontSize: 13),
            ),
          ),
          TextButton(onPressed: onUse, child: const Text('Điền mã')),
        ],
      ),
    );
  }
}
