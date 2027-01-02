import 'dart:math';

import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/order_item.dart';
import '../../../category/data/models/food_category.dart';
import '../../../voucher/data/models/voucher.dart';
import '../models/admin_order.dart';
import '../models/admin_restaurant.dart';
import '../models/admin_user.dart';

class SampleOrder {
  const SampleOrder(this.detail, {this.shipperId});

  final AdminOrderDetail detail;
  final String? shipperId;

  AdminOrder get summary => detail.summary;
}

/// Dữ liệu mẫu, luôn giống nhau với cùng một [now].
class AdminSampleData {
  AdminSampleData(this.now) {
    restaurants = _restaurants();
    shippers = _shippers();
    orders = _orders();
    customers = _customers();
    categories = _categories();
    vouchers = _vouchers();
  }

  final DateTime now;
  final Random _random = Random(6);

  late final List<Customer> customers;
  late final List<AdminRestaurant> restaurants;
  late final List<Shipper> shippers;

  /// Mới nhất trước.
  late final List<SampleOrder> orders;
  late final List<FoodCategory> categories;
  late final List<Voucher> vouchers;

  static const int _orderCount = 1200;

  static const _people = [
    'Trần Minh Anh',
    'Lê Quốc Bảo',
    'Phạm Thu Cúc',
    'Hoàng Văn Dũng',
    'Vũ Hải Đăng',
    'Đặng Thị Hà',
    'Bùi Gia Hân',
    'Đỗ Trung Hiếu',
    'Ngô Thanh Hương',
    'Dương Tuấn Kiệt',
    'Lý Mỹ Linh',
    'Phan Đức Long',
    'Trịnh Ngọc Mai',
    'Mai Hoàng Nam',
    'Hồ Bảo Ngọc',
    'Tô Hồng Nhung',
    'Đinh Văn Phúc',
    'Cao Minh Quân',
    'Lâm Như Quỳnh',
    'Tạ Quang Sơn',
    'Châu Thanh Tâm',
    'Hà Phương Thảo',
    'Kiều Anh Thư',
    'Lưu Đình Toàn',
    'Quách Bảo Trân',
    'Thái Minh Trí',
    'Võ Cẩm Tú',
    'Nguyễn Khánh Vy',
  ];

  static const _streets = [
    '12 Nguyễn Huệ, Quận 1',
    '84 Đặng Văn Ngữ, Phú Nhuận',
    '148 Cách Mạng Tháng 8, Quận 3',
    '25 Phan Xích Long, Phú Nhuận',
    '301 Điện Biên Phủ, Bình Thạnh',
    '7 Nguyễn Thị Thập, Quận 7',
    '56 Lê Văn Sỹ, Quận 3',
    '92 Quang Trung, Gò Vấp',
  ];

  static const _menu = [
    ('Phở bò tái', 55000),
    ('Bún bò Huế', 60000),
    ('Cơm tấm sườn bì', 52000),
    ('Bánh mì thịt nướng', 30000),
    ('Gỏi cuốn tôm thịt', 45000),
    ('Trà sữa trân châu', 42000),
    ('Bún chả Hà Nội', 58000),
    ('Trà đào cam sả', 35000),
  ];

  T _pick<T>(List<T> list) => list[_random.nextInt(list.length)];

  String _phone(int seed) => '09${(10000000 + seed * 731 % 89999999)}';

  String _address(int i) => '${_streets[i % _streets.length]}, TP.HCM';

  List<AdminRestaurant> _restaurants() {
    const names = [
      'Phở Thìn Lò Đúc',
      'Cơm Tấm Ba Ghiền',
      'Bún Bò Huế Xưa',
      'Pizza Nhà Gạch',
      'Trà Sữa Mộc',
      'Bánh Mì Cô Ba',
      'Bún Chả Phố Cổ',
      'Lẩu Nấm Thảo Nguyên',
      'Gà Rán Giòn Tan',
      'Chè Thái Dì Sáu',
      'Mì Quảng Bà Mua',
      'Hải Sản Bến Thuyền',
      'Cháo Lòng Út Hạnh',
      'Sushi Sakura',
      'Bánh Xèo Miền Tây',
      'Cà Phê Góc Phố',
    ];
    RestaurantStatus statusOf(int i) => switch (i) {
      < 4 => RestaurantStatus.pending,
      9 => RestaurantStatus.suspended,
      14 => RestaurantStatus.closed,
      _ => RestaurantStatus.approved,
    };
    return [
      for (final (i, name) in names.indexed)
        AdminRestaurant(
          id: 'restaurant-$i',
          name: name,
          description: 'Món ngon mỗi ngày, nguyên liệu tươi.',
          phone: _phone(i + 300),
          address: _address(i),
          openTime: '07:00',
          closeTime: '22:00',
          ownerName: _people[_people.length - 1 - i],
          ownerEmail: 'chuquan${i + 1}@example.com',
          ownerPhone: _phone(i + 400),
          status: statusOf(i),
          statusReason: statusOf(i) == RestaurantStatus.suspended
              ? 'Giấy chứng nhận an toàn thực phẩm đã hết hạn.'
              : null,
          ratingAvg: i < 4 ? 0 : 4 + (i * 7 % 10) / 10,
          ratingCount: i < 4 ? 0 : 40 + i * 37,
          createdAt: i < 4
              ? now.subtract(Duration(hours: 3 + i * 9))
              : now.subtract(Duration(days: 20 + i * i * 6)),
        ),
    ];
  }

  List<Shipper> _shippers() {
    const vehicles = ['Honda Wave Alpha', 'Yamaha Sirius', 'Honda Vision'];
    const colors = ['Đỏ', 'Đen', 'Xanh'];
    const areas = ['Quận 1', 'Bình Thạnh', 'Quận 7', 'Gò Vấp'];
    UserStatus statusOf(int i) => switch (i) {
      < 5 => UserStatus.inactive,
      11 => UserStatus.banned,
      _ => UserStatus.active,
    };
    return [
      for (var i = 0; i < 18; i++)
        Shipper(
          id: 'shipper-$i',
          fullName: _people[(i * 5 + 3) % _people.length],
          email: 'shipper${i + 1}@example.com',
          phone: _phone(i + 500),
          status: statusOf(i),
          statusReason: statusOf(i) == UserStatus.banned
              ? 'Nhiều lần hủy đơn sau khi đã lấy món.'
              : null,
          createdAt: i < 5
              ? now.subtract(Duration(hours: 2 + i * 7))
              : now.subtract(Duration(days: 15 + i * 23)),
          area: areas[i % areas.length],
          identityNumber: '0790${10000000 + i * 4321}',
          licenseNumber: '7901${20000000 + i * 8765}',
          vehicleName: vehicles[i % vehicles.length],
          vehicleColor: colors[(i + 1) % colors.length],
          licensePlate: '59-X${i % 9 + 1} ${10000 + i * 1379}',
          deliveryCount: i < 5 ? 0 : 60 + i * 31,
          ratingAvg: i < 5 ? 0 : 4.2 + (i * 3 % 8) / 10,
        ),
    ];
  }

  List<SampleOrder> _orders() {
    final open = [
      for (final r in restaurants)
        if (r.status == RestaurantStatus.approved) r,
    ];
    final riders = [
      for (final s in shippers)
        if (s.status == UserStatus.active) s,
    ];
    // Đơn gần đây dày hơn đơn cũ, trải trong khoảng bốn năm.
    final ages = [
      for (var i = 0; i < _orderCount; i++)
        i < 12
            ? 4 + i * 9
            : (120 + pow(_random.nextDouble(), 3) * 1400 * 1440).round(),
    ]..sort();
    return [
      for (final (i, minutes) in ages.indexed)
        _order(
          _orderCount - i,
          now.subtract(Duration(minutes: minutes)),
          i,
          _pick(open),
          _pick(riders),
        ),
    ];
  }

  SampleOrder _order(
    int number,
    DateTime placedAt,
    int recency,
    AdminRestaurant restaurant,
    Shipper shipper,
  ) {
    const active = [
      OrderStatus.pending,
      OrderStatus.confirmed,
      OrderStatus.preparing,
      OrderStatus.readyForPickup,
      OrderStatus.pickedUp,
      OrderStatus.delivering,
    ];
    final roll = _random.nextInt(100);
    final status = recency < active.length
        ? active[recency]
        : roll < 88
        ? OrderStatus.delivered
        : roll < 95
        ? OrderStatus.cancelled
        : OrderStatus.rejected;
    final method = _pick(PaymentMethod.values);
    final online = method != PaymentMethod.cod;
    final paymentStatus = switch (status) {
      OrderStatus.delivered => PaymentStatus.paid,
      OrderStatus.cancelled || OrderStatus.rejected when online =>
        // Đơn hủy lâu rồi thì đã được hoàn tiền.
        now.difference(placedAt).inDays > 30
            ? PaymentStatus.refunded
            : PaymentStatus.paid,
      _ => online ? PaymentStatus.paid : PaymentStatus.unpaid,
    };
    final first = _random.nextInt(_menu.length);
    final items = [
      for (var i = 0; i <= _random.nextInt(3); i++)
        OrderItem(
          name: _menu[(first + i) % _menu.length].$1,
          unitPrice: _menu[(first + i) % _menu.length].$2,
          quantity: 1 + _random.nextInt(2),
          options: i == 0 ? const ['Phần lớn'] : const [],
        ),
    ];
    final subtotal = items.fold(0, (sum, item) => sum + item.lineTotal);
    final discount = number % 4 == 0 ? 15000 : 0;
    const fee = 18000;
    final customer = number * 5 % _people.length;
    final reason = switch (status) {
      OrderStatus.cancelled => 'Khách đổi ý, không muốn đặt nữa.',
      OrderStatus.rejected => 'Nhà hàng đã hết món.',
      _ => null,
    };
    final steps = switch (status) {
      OrderStatus.delivered => [...active, OrderStatus.delivered],
      OrderStatus.cancelled ||
      OrderStatus.rejected => [OrderStatus.pending, status],
      _ => active.sublist(0, active.indexOf(status) + 1),
    };
    // Các bước của đơn đang xử lý không được nằm ở tương lai.
    final stepSeconds = status == OrderStatus.delivered
        ? 360
        : now.difference(placedAt).inSeconds ~/ (steps.length + 1);
    final hasShipper =
        status == OrderStatus.pickedUp ||
        status == OrderStatus.delivering ||
        status == OrderStatus.delivered;
    return SampleOrder(
      AdminOrderDetail(
        summary: AdminOrder(
          id: 'order-$number',
          code: 'FH-${10000 + number}',
          restaurantName: restaurant.name,
          customerName: _people[customer],
          status: status,
          paymentMethod: method,
          paymentStatus: paymentStatus,
          totalAmount: subtotal + fee - discount,
          placedAt: placedAt,
        ),
        items: items,
        subtotalAmount: subtotal,
        deliveryFee: fee,
        discountAmount: discount,
        recipientName: _people[customer],
        recipientPhone: _phone(customer),
        deliveryAddress: _address(customer),
        shipperName: hasShipper ? shipper.fullName : null,
        customerNote: number % 5 == 0 ? 'Gọi trước khi giao giúp mình.' : null,
        cancelReason: reason,
        history: [
          for (final (i, step) in steps.indexed)
            OrderHistoryEntry(
              status: step,
              changedAt: placedAt.add(
                Duration(seconds: min(i * stepSeconds, i * 360)),
              ),
              note: step == status ? reason : null,
            ),
        ],
      ),
      shipperId: hasShipper ? shipper.id : null,
    );
  }

  List<Customer> _customers() {
    return [
      for (final (i, name) in _people.indexed)
        () {
          final own = [
            for (final order in orders)
              if (order.summary.customerName == name) order.summary,
          ];
          return Customer(
            id: 'customer-$i',
            fullName: name,
            email: 'khach${i + 1}@example.com',
            phone: _phone(i),
            status: i % 9 == 4
                ? UserStatus.banned
                : i % 13 == 7
                ? UserStatus.inactive
                : UserStatus.active,
            createdAt: own.last.placedAt.subtract(const Duration(days: 1)),
            orderCount: own.length,
            totalSpent: own
                .where((order) => order.status == OrderStatus.delivered)
                .fold(0, (sum, order) => sum + order.totalAmount),
          );
        }(),
    ];
  }

  List<FoodCategory> _categories() {
    const names = [
      'Phở & Bún',
      'Cơm',
      'Bánh mì',
      'Trà sữa',
      'Pizza',
      'Gà rán',
      'Lẩu & Nướng',
      'Hải sản',
      'Món chay',
      'Tráng miệng',
      'Cà phê',
      'Đồ ăn vặt',
    ];
    return [
      for (final (i, name) in names.indexed)
        FoodCategory(
          id: 'category-$i',
          name: name,
          description: 'Các món thuộc nhóm $name',
          displayOrder: i + 1,
          isActive: i != 8,
        ),
    ];
  }

  List<Voucher> _vouchers() {
    DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);
    DateTime endOf(int offset) =>
        day(offset + 1).subtract(const Duration(seconds: 1));
    Voucher percent(
      String code,
      String title,
      int value, {
      required int from,
      required int to,
      int used = 0,
      int? limit,
      bool isActive = true,
    }) => Voucher(
      id: 'voucher-$code',
      code: code,
      title: title,
      discountType: DiscountType.percentage,
      discountValue: value,
      maxDiscountAmount: 50000,
      minOrderAmount: 80000,
      usageLimit: limit,
      usedCount: used,
      startAt: day(from),
      endAt: endOf(to),
      isActive: isActive,
    );
    return [
      Voucher(
        id: 'voucher-THANKYOU25',
        code: 'THANKYOU25',
        title: 'Tri ân khách hàng thân thiết',
        discountType: DiscountType.fixedAmount,
        discountValue: 25000,
        minOrderAmount: 60000,
        usageLimit: 5000,
        usedCount: 3420,
        startAt: day(-15),
        endAt: endOf(15),
      ),
      percent(
        'TANTHU50',
        'Chào mừng khách hàng mới',
        50,
        from: -60,
        to: 120,
        used: 812,
      ),
      Voucher(
        id: 'voucher-TRASUA10',
        restaurantId: 'restaurant-4',
        restaurantName: 'Trà Sữa Mộc',
        code: 'TRASUA10',
        title: 'Ưu đãi riêng của Trà Sữa Mộc',
        discountType: DiscountType.fixedAmount,
        discountValue: 10000,
        minOrderAmount: 50000,
        usageLimit: 300,
        usedCount: 276,
        startAt: day(-5),
        endAt: endOf(10),
      ),
      percent('TET2027', 'Đón Tết cùng FoodHub', 20, from: 20, to: 45),
      percent('CUOITUAN', 'Cuối tuần vui vẻ', 15, from: 3, to: 5, limit: 1000),
      percent(
        'TRUAVUI',
        'Giờ trưa rộn ràng',
        10,
        from: -20,
        to: 25,
        used: 95,
        isActive: false,
      ),
      percent(
        'HETLUOT',
        'Đã phát hết lượt',
        30,
        from: -10,
        to: 10,
        used: 200,
        limit: 200,
      ),
      percent('GIANGSINH', 'Mừng Giáng sinh', 25, from: -12, to: -2, used: 640),
    ];
  }
}
