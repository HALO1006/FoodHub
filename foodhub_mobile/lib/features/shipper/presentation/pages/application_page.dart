import 'package:material_ui/material_ui.dart';

import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../data/models/shipper_profile.dart';
import '../../data/repositories/shipper_repository.dart';
import '../widgets/application_view.dart';
import '../widgets/offline_banner.dart';

/// Đăng ký làm Shipper, mở từ tab tài khoản của khách hàng.
class ApplicationPage extends StatefulWidget {
  const ApplicationPage({super.key, required this.repository});

  final ShipperRepository repository;

  @override
  State<ApplicationPage> createState() => _ApplicationPageState();
}

class _ApplicationPageState extends State<ApplicationPage> {
  late final _profile = DataLoader<ShipperProfile>(widget.repository.profile)
    ..load();

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Đăng ký Shipper',
      body: OfflineBanner(
        isOnline: widget.repository.isOnline,
        child: ApplicationView(
          repository: widget.repository,
          loader: _profile,
          approvedMessage:
              'Đăng xuất rồi đăng nhập lại để mở giao diện Shipper.',
          approvedAction: 'Đã hiểu',
          onApproved: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}
