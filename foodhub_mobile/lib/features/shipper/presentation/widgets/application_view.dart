import 'package:material_ui/material_ui.dart';

import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/application_status_view.dart';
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
          builder: (context, profile) => ApplicationStatusView(
            status: profile.status,
            rejectReason: profile.rejectReason,
            introIcon: Icons.two_wheeler,
            introTitle: 'Trở thành Shipper FoodHub',
            introMessage: 'Điền thông tin cá nhân và thông tin xe. FoodHub sẽ duyệt hồ sơ trước khi bạn nhận đơn.',
            pendingMessage:
                'Bạn có thể nhận đơn ngay sau khi hồ sơ được duyệt.',
            approvedMessage: approvedMessage,
            approvedAction: approvedAction,
            onApply: () => _openForm(context, profile.info),
            onRefresh: loader.load,
            onApproved: onApproved,
          ),
        ),
      ],
    );
  }
}
