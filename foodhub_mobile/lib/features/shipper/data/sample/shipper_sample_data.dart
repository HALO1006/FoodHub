import 'dart:math';

import '../models/delivery.dart';
import '../models/delivery_route.dart';
import '../models/shipper_profile.dart';

/// Dữ liệu mẫu, luôn giống nhau với cùng một [now].
class ShipperSampleData {
  ShipperSampleData(this.now) {
    tasks = [for (var i = 0; i < 6; i++) _task(i)];
    history = _history();
  }

  final DateTime now;
  final Random _random = Random(5);

  late final List<Delivery> tasks;

  /// Mới nhất trước.
  late final List<Delivery> history;

  /// Đơn mà shipper khác luôn nhận trước, để xem thông báo "đã có người nhận".
  static const String takenTaskId = 'task-1';

  static const info = ShipperInfo(
    fullName: 'Nguyễn Văn Hùng',
    phone: '0908123456',
    identityNumber: '079012345678',
    area: 'Quận 1, TP.HCM',
    vehicleType: VehicleType.motorbike,
    vehicleName: 'Honda Wave Alpha',
    vehicleColor: 'Đỏ',
    licensePlate: '59-X1 123.45',
    licenseNumber: '790123456789',
  );

  static const rejectReason = 'Biển số xe không khớp với giấy đăng ký xe.';

  static const shipperPosition = GeoPoint(10.7712, 106.6980);

  static const _restaurants = [
    (
      'Phở Thìn Lò Đúc',
      '19 Hai Bà Trưng, Quận 1, TP.HCM',
      GeoPoint(10.7769, 106.7032),
    ),
    (
      'Cơm Tấm Ba Ghiền',
      '84 Đặng Văn Ngữ, Phú Nhuận, TP.HCM',
      GeoPoint(10.7935, 106.6702),
    ),
    (
      'Trà Sữa Mộc',
      '26 Lê Thị Riêng, Quận 1, TP.HCM',
      GeoPoint(10.7707, 106.6917),
    ),
    (
      'Bún Bò Huế Xưa',
      '148 Cách Mạng Tháng 8, Quận 3, TP.HCM',
      GeoPoint(10.7790, 106.6812),
    ),
  ];

  static const _customers = [
    (
      'Trần Minh Anh',
      'Tòa nhà Bitexco, 2 Hải Triều, Quận 1, TP.HCM',
      GeoPoint(10.7716, 106.7044),
    ),
    (
      'Lê Quốc Bảo',
      '301 Điện Biên Phủ, Bình Thạnh, TP.HCM',
      GeoPoint(10.7995, 106.7110),
    ),
    (
      'Phạm Thu Cúc',
      '56 Lê Văn Sỹ, Quận 3, TP.HCM',
      GeoPoint(10.7869, 106.6790),
    ),
    (
      'Hoàng Văn Dũng',
      '12 Tôn Đản, Quận 4, TP.HCM',
      GeoPoint(10.7600, 106.7056),
    ),
    (
      'Vũ Hải Đăng',
      '92 Quang Trung, Gò Vấp, TP.HCM',
      GeoPoint(10.8270, 106.6790),
    ),
  ];

  static const _dishes = [
    'Phở bò tái',
    'Quẩy giòn',
    'Cơm tấm sườn bì',
    'Trà sữa trân châu',
    'Bún bò Huế',
    'Gỏi cuốn tôm thịt',
  ];

  static (String, String, GeoPoint) _restaurantOf(int i) =>
      _restaurants[i % _restaurants.length];
  static (String, String, GeoPoint) _customerOf(int i) =>
      _customers[i % _customers.length];

  static String _phone(int seed) => '09${10000000 + seed * 7919 % 89999999}';

  Delivery _build(
    int seed, {
    required String id,
    required String orderCode,
    required DeliveryStatus status,
    required DateTime createdAt,
  }) {
    final restaurant = _restaurantOf(seed);
    final customer = _customerOf(seed);
    final distance = distanceBetween(restaurant.$3, customer.$3);
    return Delivery(
      id: id,
      orderCode: orderCode,
      status: status,
      restaurantName: restaurant.$1,
      restaurantPhone: _phone(seed + 40),
      pickupAddress: restaurant.$2,
      dropoffAddress: customer.$2,
      distanceKm: distance,
      deliveryFee: 15000 + (distance * 4).ceil() * 1000,
      cashToCollect: seed.isEven ? 85000 + seed % 7 * 12000 : 0,
      items: [
        for (var i = 0; i <= seed % 3; i++)
          DeliveryItem(
            _dishes[(seed + i) % _dishes.length],
            1 + (seed + i) % 2,
          ),
      ],
      createdAt: createdAt,
      customerNote: seed % 3 == 0
          ? 'Giao tại sảnh lễ tân, gọi trước 5 phút giúp mình.'
          : null,
    );
  }

  Delivery _task(int i) => _build(
    i,
    id: 'task-$i',
    orderCode: 'FH-${11300 + i}',
    status: DeliveryStatus.waitingShipper,
    createdAt: now.subtract(Duration(minutes: 3 + i * 4)),
  );

  List<Delivery> _history() {
    var at = now;
    return [
      for (var i = 0; i < 160; i++)
        () {
          at = at.subtract(
            Duration(minutes: 40 + _random.nextInt(i < 5 ? 50 : 2600)),
          );
          final failed = i % 14 == 5;
          return withContact(
            _build(
              i + 3,
              id: 'done-$i',
              orderCode: 'FH-${11200 - i}',
              status: failed
                  ? DeliveryStatus.cancelled
                  : DeliveryStatus.delivered,
              createdAt: at.subtract(const Duration(minutes: 40)),
            ),
          ).copyWith(
            finishedAt: at,
            failReason: failed ? 'Không liên lạc được với khách.' : null,
          );
        }(),
    ];
  }

  /// Thông tin người nhận, chỉ trả về cho shipper đã nhận đơn.
  static Delivery withContact(Delivery delivery) {
    final index = _customers.indexWhere(
      (customer) => customer.$2 == delivery.dropoffAddress,
    );
    return delivery.copyWith(
      recipientName: _customers[index].$1,
      recipientPhone: _phone(index),
    );
  }

  static DeliveryRoute routeOf(Delivery delivery) {
    final restaurant = _restaurants
        .firstWhere((r) => r.$2 == delivery.pickupAddress)
        .$3;
    final customer = _customers
        .firstWhere((c) => c.$2 == delivery.dropoffAddress)
        .$3;
    // Đã lấy món thì chỉ còn chặng đến khách.
    final stops = delivery.status == DeliveryStatus.inTransit
        ? [restaurant, customer]
        : [shipperPosition, restaurant, customer];
    final points = [stops.first];
    for (var i = 1; i < stops.length; i++) {
      points.addAll(_streets(stops[i - 1], stops[i]));
    }
    var distance = 0.0;
    for (var i = 1; i < points.length; i++) {
      distance += distanceBetween(points[i - 1], points[i]);
    }
    return DeliveryRoute(
      shipper: stops.first,
      restaurant: restaurant,
      customer: customer,
      points: points,
      distanceKm: distance,
      // Trung bình 20 km/h trong thành phố.
      duration: Duration(minutes: (distance * 3).ceil() + 1),
    );
  }

  /// Đi theo hai khúc cua như đường phố thay vì đường chim bay.
  static List<GeoPoint> _streets(GeoPoint from, GeoPoint to) {
    final middle = (from.longitude + to.longitude) / 2;
    return [GeoPoint(from.latitude, middle), GeoPoint(to.latitude, middle), to];
  }

  /// Khoảng cách đường thẳng theo km (công thức haversine).
  static double distanceBetween(GeoPoint a, GeoPoint b) {
    double radians(double degrees) => degrees * pi / 180;
    final dLat = radians(b.latitude - a.latitude);
    final dLng = radians(b.longitude - a.longitude);
    final h =
        pow(sin(dLat / 2), 2) +
        cos(radians(a.latitude)) *
            cos(radians(b.latitude)) *
            pow(sin(dLng / 2), 2);
    return 2 * 6371 * asin(sqrt(h));
  }
}
