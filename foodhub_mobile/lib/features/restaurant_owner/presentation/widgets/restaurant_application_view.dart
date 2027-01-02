import 'package:material_ui/material_ui.dart';

import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/application_status_view.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/restaurant_profile.dart';
import '../../data/repositories/restaurant_owner_repository.dart';
import '../pages/restaurant_form_page.dart';

/// Trạng thái hồ sơ mở nhà hàng.
class RestaurantApplicationView extends StatelessWidget {
  const RestaurantApplicationView({
    super.key,
    required this.repository,
    required this.loader,
    required this.approvedMessage,
    required this.approvedAction,
    required this.onApproved,
  });

  final RestaurantOwnerRepository repository;
  final Loader<RestaurantProfile> loader;
  final String approvedMessage;
  final String approvedAction;
  final VoidCallback onApproved;

  Future<void> _openForm(BuildContext context, RestaurantInfo? info) async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RestaurantFormPage(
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
        LoadView<RestaurantProfile>(
          loader: loader,
          builder: (context, profile) => ApplicationStatusView(
            status: profile.status,
            rejectReason: profile.rejectReason,
            introIcon: Icons.storefront,
            introTitle: 'Mở nhà hàng trên FoodHub',
            introMessage: 'Điền thông tin nhà hàng. FoodHub sẽ duyệt hồ sơ trước khi bạn bán món.',
            pendingMessage:
                'Nhà hàng sẽ hiển thị với khách sau khi hồ sơ được duyệt.',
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
