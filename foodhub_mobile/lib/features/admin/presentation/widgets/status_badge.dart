import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/app_badge.dart';
import '../../data/models/admin_order.dart';
import '../../data/models/admin_restaurant.dart';
import '../../data/models/admin_user.dart';
import '../../data/models/voucher.dart';

String customerStatusLabel(UserStatus status) => switch (status) {
  UserStatus.active => 'Đang hoạt động',
  UserStatus.inactive => 'Chưa kích hoạt',
  UserStatus.banned => 'Đã khóa',
};

String shipperStatusLabel(UserStatus status) => switch (status) {
  UserStatus.active => 'Đang hoạt động',
  UserStatus.inactive => 'Chờ duyệt',
  UserStatus.banned => 'Từ chối / Đã khóa',
};

String restaurantStatusLabel(RestaurantStatus status) => switch (status) {
  RestaurantStatus.pending => 'Chờ duyệt',
  RestaurantStatus.approved => 'Đang hoạt động',
  RestaurantStatus.suspended => 'Từ chối / Đã khóa',
  RestaurantStatus.closed => 'Ngừng kinh doanh',
};

class StatusBadge extends StatelessWidget {
  const StatusBadge._(this._label, this._tone);

  StatusBadge.customer(UserStatus status)
    : this._(customerStatusLabel(status), _userTone(status));

  StatusBadge.shipper(UserStatus status)
    : this._(shipperStatusLabel(status), _userTone(status));

  StatusBadge.restaurant(RestaurantStatus status)
    : this._(restaurantStatusLabel(status), switch (status) {
        RestaurantStatus.pending => BadgeTone.waiting,
        RestaurantStatus.approved => BadgeTone.good,
        RestaurantStatus.suspended => BadgeTone.bad,
        RestaurantStatus.closed => BadgeTone.neutral,
      });

  StatusBadge.order(OrderStatus status)
    : this._(status.label, switch (status) {
        OrderStatus.delivered => BadgeTone.good,
        OrderStatus.rejected || OrderStatus.cancelled => BadgeTone.bad,
        _ => BadgeTone.waiting,
      });

  StatusBadge.voucher(VoucherState state)
    : this._(state.label, switch (state) {
        VoucherState.running => BadgeTone.good,
        VoucherState.upcoming => BadgeTone.waiting,
        VoucherState.ended || VoucherState.disabled => BadgeTone.neutral,
      });

  const StatusBadge.needsRefund() : this._('Cần hoàn tiền', BadgeTone.bad);

  const StatusBadge.visibility({required bool isActive})
    : this._(
        isActive ? 'Đang hiển thị' : 'Đang ẩn',
        isActive ? BadgeTone.good : BadgeTone.neutral,
      );

  static BadgeTone _userTone(UserStatus status) => switch (status) {
    UserStatus.active => BadgeTone.good,
    UserStatus.inactive => BadgeTone.waiting,
    UserStatus.banned => BadgeTone.bad,
  };

  final String _label;
  final BadgeTone _tone;

  @override
  Widget build(BuildContext context) => AppBadge(_label, _tone);
}
