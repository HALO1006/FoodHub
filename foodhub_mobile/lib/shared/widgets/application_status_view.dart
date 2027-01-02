import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../enums/application_status.dart';
import 'app_parts.dart';

/// Trạng thái hồ sơ đăng ký và việc cần làm tiếp theo.
class ApplicationStatusView extends StatelessWidget {
  const ApplicationStatusView({
    super.key,
    required this.status,
    required this.rejectReason,
    required this.introIcon,
    required this.introTitle,
    required this.introMessage,
    required this.pendingMessage,
    required this.approvedMessage,
    required this.approvedAction,
    required this.onApply,
    required this.onRefresh,
    required this.onApproved,
  });

  final ApplicationStatus status;
  final String? rejectReason;
  final IconData introIcon;
  final String introTitle;
  final String introMessage;
  final String pendingMessage;
  final String approvedMessage;
  final String approvedAction;

  /// Mở biểu mẫu để gửi lần đầu hoặc sửa và gửi lại.
  final VoidCallback onApply;
  final VoidCallback onRefresh;
  final VoidCallback onApproved;

  @override
  Widget build(BuildContext context) => switch (status) {
    ApplicationStatus.none => _Status(
      icon: introIcon,
      title: introTitle,
      message: introMessage,
      action: 'Đăng ký ngay',
      onAction: onApply,
    ),
    ApplicationStatus.pending => _Status(
      icon: Icons.hourglass_top,
      title: 'Hồ sơ đang chờ duyệt',
      message: pendingMessage,
      action: 'Kiểm tra lại',
      onAction: onRefresh,
    ),
    ApplicationStatus.rejected => _Status(
      icon: Icons.assignment_late_outlined,
      title: 'Hồ sơ bị từ chối',
      message: 'Lý do: ${rejectReason ?? 'Không có'}',
      isError: true,
      action: 'Sửa và gửi lại',
      onAction: onApply,
    ),
    ApplicationStatus.approved => _Status(
      icon: Icons.verified_outlined,
      title: 'Hồ sơ đã được duyệt',
      message: approvedMessage,
      action: approvedAction,
      onAction: onApproved,
    ),
  };
}

class _Status extends StatelessWidget {
  const _Status({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
    required this.onAction,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String action;
  final VoidCallback onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: isError
                    ? AppColors.errorSoft
                    : AppColors.primarySoft,
                child: Icon(
                  icon,
                  size: 38,
                  color: isError ? AppColors.error : AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: action,
                isPrimary: true,
                isLarge: true,
                onPressed: onAction,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
