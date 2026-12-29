import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/shipper_profile.dart';
import '../../data/repositories/shipper_repository.dart';
import '../pages/shipper_form_page.dart';

/// Trạng thái hồ sơ đăng ký và việc cần làm tiếp theo.
class ApplicationView extends StatelessWidget {
  const ApplicationView({
    super.key,
    required this.repository,
    required this.loader,
    required this.approvedMessage,
    required this.approvedAction,
    required this.onApproved,
  });

  final ShipperRepository repository;
  final Loader<ShipperProfile> loader;
  final String approvedMessage;
  final String approvedAction;
  final VoidCallback onApproved;

  Future<void> _openForm(BuildContext context, ShipperInfo? info) async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ShipperFormPage(
          repository: repository,
          isApplication: true,
          info: info,
        ),
      ),
    );
    if (sent == true) await loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: loader.load,
      children: [
        LoadView<ShipperProfile>(
          loader: loader,
          builder: (context, profile) => switch (profile.status) {
            ApplicationStatus.none => _Status(
              icon: Icons.two_wheeler,
              title: 'Trở thành Shipper FoodHub',
              message: 'Điền thông tin cá nhân và thông tin xe. FoodHub sẽ duyệt hồ sơ trước khi bạn nhận đơn.',
              action: 'Đăng ký ngay',
              onAction: () => _openForm(context, null),
            ),
            ApplicationStatus.pending => _Status(
              icon: Icons.hourglass_top,
              title: 'Hồ sơ đang chờ duyệt',
              message: 'Bạn có thể nhận đơn ngay sau khi hồ sơ được duyệt.',
              action: 'Kiểm tra lại',
              onAction: loader.load,
            ),
            ApplicationStatus.rejected => _Status(
              icon: Icons.assignment_late_outlined,
              title: 'Hồ sơ bị từ chối',
              message: 'Lý do: ${profile.rejectReason ?? 'Không có'}',
              isError: true,
              action: 'Sửa và gửi lại',
              onAction: () => _openForm(context, profile.info),
            ),
            ApplicationStatus.approved => _Status(
              icon: Icons.verified_outlined,
              title: 'Hồ sơ đã được duyệt',
              message: approvedMessage,
              action: approvedAction,
              onAction: onApproved,
            ),
          },
        ),
      ],
    );
  }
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
