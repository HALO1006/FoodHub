import '../../../../shared/models/page_result.dart';
import '../models/admin_order.dart';
import '../models/admin_report.dart';
import '../models/admin_restaurant.dart';
import '../models/admin_user.dart';
import '../models/food_category.dart';
import '../models/voucher.dart';

// Chuyển đổi giữa dữ liệu của máy chủ và các lớp mà giao diện dùng.

const String _missing = 'Chưa có';

/// Thời điểm gửi lên máy chủ.
String instant(DateTime time) => time.toUtc().toIso8601String();

int _money(Object? value) => (value as num).round();

int? _moneyOrNull(Object? value) => value == null ? null : _money(value);

DateTime _time(Object? value) => DateTime.parse(value as String).toLocal();

String _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : _missing;

/// "08:00:00" thành "08:00".
String _clock(Object? value) =>
    value is String && value.length >= 5 ? value.substring(0, 5) : '';

PageResult<T> pageFromJson<T>(dynamic json, T Function(dynamic json) read) =>
    PageResult(
      content: [for (final item in json['content'] as List) read(item)],
      page: json['page'] as int,
      size: json['size'] as int,
      totalElements: json['totalElements'] as int,
    );

DashboardSummary dashboardFromJson(dynamic json) => DashboardSummary(
  customers: json['totalCustomers'] as int,
  restaurants: json['totalRestaurants'] as int,
  pendingRestaurants: json['pendingRestaurants'] as int,
  shippers: json['totalShippers'] as int,
  pendingShippers: json['pendingShippers'] as int,
  orders: json['totalOrders'] as int,
  ordersToday: json['ordersToday'] as int,
  revenue: _money(json['totalRevenue']),
  revenueToday: _money(json['revenueToday']),
  recentOrders: [
    for (final order in json['recentOrders'] as List) orderFromJson(order),
  ],
  newRestaurants: [
    for (final restaurant in json['newRestaurants'] as List)
      restaurantFromJson(restaurant),
  ],
);

AdminReport reportFromJson(ReportGroup group, dynamic json) {
  List<RankedPartner> ranking(String key) => [
    for (final partner in json[key] as List)
      RankedPartner(
        name: partner['name'] as String,
        orders: partner['orders'] as int,
        revenue: _money(partner['revenue']),
      ),
  ];
  return AdminReport(
    group: group,
    points: [
      for (final point in json['points'] as List)
        ReportPoint(
          // Chỉ có ngày, theo giờ Việt Nam.
          start: DateTime.parse(point['start'] as String),
          orders: point['orders'] as int,
          delivered: point['delivered'] as int,
          cancelled: point['cancelled'] as int,
          revenue: _money(point['revenue']),
        ),
    ],
    newCustomers: json['newCustomers'] as int,
    activeRestaurants: json['activeRestaurants'] as int,
    topRestaurants: ranking('topRestaurants'),
    topShippers: ranking('topShippers'),
  );
}

Customer customerFromJson(dynamic json) => Customer(
  id: json['id'] as String,
  fullName: json['fullName'] as String,
  email: json['email'] as String,
  phone: _text(json['phone']),
  status: UserStatus.fromCode(json['status']),
  createdAt: _time(json['createdAt']),
  orderCount: json['orderCount'] as int,
  totalSpent: _money(json['totalSpent']),
);

AdminRestaurant restaurantFromJson(dynamic json) {
  final restaurant = json['restaurant'];
  return AdminRestaurant(
    id: restaurant['id'] as String,
    name: restaurant['name'] as String,
    description: _text(restaurant['description']),
    phone: _text(restaurant['phone']),
    address: [
      for (final key in const ['addressLine', 'ward', 'district', 'city'])
        if (restaurant[key] case final String part when part.isNotEmpty) part,
    ].join(', '),
    openTime: _clock(restaurant['openTime']),
    closeTime: _clock(restaurant['closeTime']),
    ownerName: json['ownerName'] as String,
    ownerEmail: json['ownerEmail'] as String,
    ownerPhone: _text(json['ownerPhone']),
    status: RestaurantStatus.fromCode(restaurant['status']),
    ratingAvg: (restaurant['ratingAvg'] as num).toDouble(),
    ratingCount: restaurant['ratingCount'] as int,
    createdAt: _time(restaurant['createdAt']),
    statusReason: json['statusReason'] as String?,
  );
}

/// Trạng thái của hồ sơ và tài khoản gộp lại, theo cách gọi của máy chủ.
String shipperStateOf(UserStatus status) => switch (status) {
  UserStatus.inactive => 'PENDING',
  UserStatus.active => 'ACTIVE',
  UserStatus.banned => 'LOCKED',
};

Shipper shipperFromJson(dynamic json) {
  final profile = json['profile'];
  final info = profile['info'];
  return Shipper(
    id: json['userId'] as String,
    fullName: info['fullName'] as String,
    email: json['email'] as String,
    phone: info['phone'] as String,
    status: UserStatus.values.firstWhere(
      (status) => shipperStateOf(status) == json['state'],
    ),
    createdAt: _time(json['submittedAt']),
    area: info['area'] as String,
    identityNumber: info['identityNumber'] as String,
    licenseNumber: _text(info['licenseNumber']),
    vehicleName: info['vehicleName'] as String,
    vehicleColor: info['vehicleColor'] as String,
    licensePlate: info['licensePlate'] as String,
    deliveryCount: profile['deliveryCount'] as int,
    // Khách chưa đánh giá được shipper.
    ratingAvg: 0,
    statusReason: json['statusReason'] as String?,
  );
}

AdminOrder orderFromJson(dynamic json) => AdminOrder(
  id: json['id'] as String,
  code: json['orderCode'] as String,
  restaurantName: json['restaurantName'] as String,
  customerName: json['customerName'] as String,
  status: OrderStatus.fromCode(json['status']),
  paymentMethod: PaymentMethod.fromCode(json['paymentMethod']),
  paymentStatus: PaymentStatus.fromCode(json['paymentStatus']),
  totalAmount: _money(json['totalAmount']),
  placedAt: _time(json['placedAt']),
);

AdminOrderDetail orderDetailFromJson(dynamic json) {
  final order = json['order'];
  return AdminOrderDetail(
    summary: orderFromJson(order['summary']),
    items: [
      for (final item in order['items'] as List)
        AdminOrderItem(
          name: item['productName'] as String,
          quantity: item['quantity'] as int,
          // Giá một phần đã gồm tùy chọn, để nhân số lượng ra đúng thành tiền.
          unitPrice: _money(item['unitPrice']) + _money(item['optionsPrice']),
          options: [
            for (final option in item['options'] as List)
              option['name'] as String,
          ],
        ),
    ],
    subtotalAmount: _money(order['subtotalAmount']),
    deliveryFee: _money(order['deliveryFee']),
    discountAmount: _money(order['discountAmount']),
    recipientName: order['recipientName'] as String,
    recipientPhone: order['recipientPhone'] as String,
    deliveryAddress: order['deliveryAddress'] as String,
    history: [
      for (final entry in json['history'] as List)
        OrderHistoryEntry(
          status: OrderStatus.fromCode(entry['toStatus']),
          changedAt: _time(entry['changedAt']),
          note: entry['note'] as String?,
        ),
    ],
    shipperName: json['shipperName'] as String?,
    customerNote: order['customerNote'] as String?,
    cancelReason: order['cancelReason'] as String?,
  );
}

FoodCategory categoryFromJson(dynamic json) => FoodCategory(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String? ?? '',
  imageUrl: json['imageUrl'] as String?,
  displayOrder: json['displayOrder'] as int,
  isActive: json['isActive'] as bool,
);

Map<String, Object?> categoryToJson(FoodCategory category) => {
  'name': category.name,
  'description': category.description,
  'imageUrl': category.imageUrl,
  'displayOrder': category.displayOrder,
  'isActive': category.isActive,
};

Voucher voucherFromJson(dynamic json) => Voucher(
  id: json['id'] as String,
  restaurantId: json['restaurantId'] as String?,
  restaurantName: json['restaurantName'] as String?,
  code: json['code'] as String,
  title: json['title'] as String,
  description: json['description'] as String? ?? '',
  discountType: DiscountType.fromCode(json['discountType']),
  discountValue: _money(json['discountValue']),
  maxDiscountAmount: _moneyOrNull(json['maxDiscountAmount']),
  minOrderAmount: _money(json['minOrderAmount']),
  usageLimit: json['usageLimit'] as int?,
  usageLimitPerUser: json['usageLimitPerUser'] as int,
  usedCount: json['usedCount'] as int,
  startAt: _time(json['startAt']),
  endAt: _time(json['endAt']),
  isActive: json['isActive'] as bool,
);

Map<String, Object?> voucherToJson(Voucher voucher) => {
  'restaurantId': voucher.restaurantId,
  'code': voucher.code,
  'title': voucher.title,
  'description': voucher.description,
  'discountType': voucher.discountType.code,
  'discountValue': voucher.discountValue,
  'maxDiscountAmount': voucher.maxDiscountAmount,
  'minOrderAmount': voucher.minOrderAmount,
  'usageLimit': voucher.usageLimit,
  'usageLimitPerUser': voucher.usageLimitPerUser,
  'startAt': instant(voucher.startAt),
  'endAt': instant(voucher.endAt),
  'isActive': voucher.isActive,
};
