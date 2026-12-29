import '../../../../core/config/app_config.dart';
import '../../../../shared/models/page_result.dart';
import '../models/delivery.dart';
import '../models/delivery_route.dart';
import '../models/shipper_profile.dart';
import '../models/shipper_stats.dart';

// Đọc dữ liệu của máy chủ thành các lớp mà giao diện dùng.

typedef _Json = Map<String, dynamic>;

int _money(Object? value) => (value as num).round();

DateTime _time(Object? value) => DateTime.parse(value as String).toLocal();

GeoPoint? _point(Object? value) => value is _Json
    ? GeoPoint(
        (value['latitude'] as num).toDouble(),
        (value['longitude'] as num).toDouble(),
      )
    : null;

Delivery deliveryFromJson(dynamic json) => _delivery(json as _Json);

Delivery _delivery(_Json json) => Delivery(
  id: json['id'] as String,
  orderCode: json['orderCode'] as String,
  status: DeliveryStatus.fromCode(json['status']),
  restaurantName: json['restaurantName'] as String,
  restaurantPhone: json['restaurantPhone'] as String? ?? '',
  pickupAddress: json['pickupAddress'] as String,
  dropoffAddress: json['dropoffAddress'] as String,
  distanceKm: (json['distanceKm'] as num?)?.toDouble(),
  deliveryFee: _money(json['deliveryFee']),
  cashToCollect: _money(json['cashToCollect']),
  items: [
    for (final item in json['items'] as List)
      DeliveryItem(item['name'] as String, item['quantity'] as int),
  ],
  createdAt: _time(json['createdAt']),
  recipientName: json['recipientName'] as String?,
  recipientPhone: json['recipientPhone'] as String?,
  customerNote: json['customerNote'] as String?,
  finishedAt: json['finishedAt'] == null ? null : _time(json['finishedAt']),
  failReason: json['failReason'] as String?,
  pickup: _point(json['pickupLocation']),
  dropoff: _point(json['dropoffLocation']),
);

PageResult<Delivery> deliveryPageFromJson(dynamic json) => PageResult(
  content: [
    for (final delivery in json['content'] as List) deliveryFromJson(delivery),
  ],
  page: json['page'] as int,
  size: json['size'] as int,
  totalElements: json['totalElements'] as int,
);

ShipperDashboard dashboardFromJson(dynamic json) => ShipperDashboard(
  isAccepting: json['accepting'] as bool,
  active: [
    for (final delivery in json['active'] as List) deliveryFromJson(delivery),
  ],
  completedToday: json['completedToday'] as int,
  earnedToday: _money(json['earnedToday']),
);

EarningsReport earningsFromJson(EarningsPeriod period, dynamic json) =>
    EarningsReport(
      period: period,
      points: [
        for (final point in json['points'] as List)
          EarningsPoint(
            // Chỉ có ngày, theo giờ Việt Nam.
            start: DateTime.parse(point['start'] as String),
            deliveries: point['deliveries'] as int,
            amount: _money(point['amount']),
          ),
      ],
    );

ShipperProfile profileFromJson(dynamic json) {
  final info = json['info'];
  return ShipperProfile(
    status: ApplicationStatus.fromCode(json['status']),
    info: info is _Json ? _info(info) : null,
    rejectReason: json['rejectReason'] as String?,
    deliveryCount: json['deliveryCount'] as int? ?? 0,
  );
}

ShipperInfo _info(_Json json) {
  final avatar = json['avatarUrl'] as String?;
  return ShipperInfo(
    fullName: json['fullName'] as String,
    phone: json['phone'] as String,
    identityNumber: json['identityNumber'] as String,
    area: json['area'] as String,
    vehicleType: VehicleType.fromCode(json['vehicleType']),
    vehicleName: json['vehicleName'] as String,
    vehicleColor: json['vehicleColor'] as String,
    licensePlate: json['licensePlate'] as String,
    licenseNumber: json['licenseNumber'] as String? ?? '',
    // Ảnh tải lên FoodHub là đường dẫn tương đối, ảnh của Google hay GitHub là địa chỉ đầy đủ.
    avatarUrl: avatar != null && avatar.startsWith('/')
        ? '${AppConfig.apiBaseUrl}$avatar'
        : avatar,
  );
}
