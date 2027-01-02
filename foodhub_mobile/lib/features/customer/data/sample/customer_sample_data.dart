import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/delivery_route.dart';
import '../../../../shared/models/order_item.dart';
import '../../../address/data/models/address.dart';
import '../../../category/data/models/food_category.dart';
import '../../../notification/data/models/app_notification.dart';
import '../../../order/data/models/customer_order.dart';
import '../../../product/data/models/product.dart';
import '../../../profile/data/models/customer_profile.dart';
import '../../../restaurant/data/models/restaurant.dart';
import '../../../review/data/models/review.dart';
import '../../../voucher/data/models/voucher.dart';

/// Dữ liệu mẫu, luôn giống nhau với cùng một [now].
class CustomerSampleData {
  CustomerSampleData(this.now) {
    restaurants = [for (var i = 0; i < _places.length; i++) _restaurant(i)];
    products = _products();
    orders = _orders();
    notifications = _notifications();
  }

  final DateTime now;

  late final List<Restaurant> restaurants;
  late final List<Product> products;

  /// Mới nhất trước.
  late final List<CustomerOrder> orders;
  late final List<AppNotification> notifications;

  static const profile = CustomerProfile(
    fullName: 'Nguyễn Minh Khoa',
    email: 'khach@foodhub.vn',
    phone: '0901234567',
  );

  static const shipperName = 'Nguyễn Văn Hùng';
  static const shipperPhone = '0908123456';
  static const shipperPosition = GeoPoint(10.7752, 106.6992);
  static const restaurantPosition = GeoPoint(10.7790, 106.6950);
  static const customerPosition = GeoPoint(10.7716, 106.7043);

  static const categories = [
    FoodCategory(id: 'mon-nuoc', name: 'Món nước'),
    FoodCategory(id: 'com', name: 'Cơm', displayOrder: 1),
    FoodCategory(id: 'banh-mi', name: 'Bánh mì', displayOrder: 2),
    FoodCategory(id: 'burger', name: 'Burger', displayOrder: 3),
    FoodCategory(id: 'an-vat', name: 'Ăn vặt', displayOrder: 4),
    FoodCategory(id: 'do-uong', name: 'Đồ uống', displayOrder: 5),
  ];

  /// Tên, địa chỉ, sao, số đánh giá, km, đang mở, danh mục chính.
  static const _places = [
    ('Phở Thìn Lò Đúc', '19 Hai Bà Trưng, Quận 1', 4.8, 1428, 1.2, true, 0),
    ('Cơm Tấm Ba Ghiền', '84 Đặng Văn Ngữ, Phú Nhuận', 4.7, 250, 1.8, true, 1),
    ('Trà Sữa Mây Trắng', '155 Pasteur, Quận 3', 4.9, 410, 0.8, true, 5),
    ('Bánh Mì Huynh Hoa', '26 Lê Thị Riêng, Quận 1', 4.6, 980, 2.4, true, 2),
    ('Burger Góc Phố', '12 Nguyễn Trãi, Quận 5', 4.2, 133, 4.6, true, 3),
    ('Bún Bò Cô Ba', '40 Lý Tự Trọng, Quận 1', 4.4, 317, 1.5, false, 0),
    ('Ăn Vặt Sài Thành', '8 Hồ Con Rùa, Quận 3', 3.9, 86, 3.1, true, 4),
    (
      'Cơm Gà Xối Mỡ Tám',
      '231 Cách Mạng Tháng 8, Quận 3',
      4.1,
      205,
      6.3,
      true,
      1,
    ),
    ('Lẩu Nấm Thiên Nhiên', '77 Võ Văn Tần, Quận 3', 4.5, 164, 2.9, true, 0),
    ('Bánh Mì Chảo Cột Điện', '9 Hòa Hưng, Quận 10', 4.0, 72, 5.4, true, 2),
    ('Cà Phê Vỉa Hè', '3 Nguyễn Du, Quận 1', 4.3, 540, 0.9, true, 5),
    ('Bún Đậu Ngõ Nhỏ', '51 Phan Xích Long, Phú Nhuận', 4.6, 298, 3.7, true, 4),
  ];

  /// Món theo từng danh mục: tên, mô tả, giá.
  static const _dishes = [
    [
      (
        'Phở bò tái nạm',
        'Bò tái mềm, nạm thơm, nước dùng hầm 12 tiếng.',
        65000,
      ),
      ('Phở bò tái lăn', 'Bò xào lăn với tỏi, đậm vị Hà Nội.', 70000),
      ('Bún bò giò heo', 'Nước dùng sả ớt, giò heo mềm.', 62000),
    ],
    [
      ('Cơm tấm sườn bì chả', 'Sườn nướng mật ong, bì và chả trứng.', 55000),
      ('Cơm gà xối mỡ', 'Da giòn, cơm chiên vàng.', 58000),
      ('Cơm rang dưa bò', 'Dưa chua xào bò, cơm rang tơi.', 60000),
    ],
    [
      ('Bánh mì đặc biệt', 'Pa tê, chả lụa, thịt nguội và bơ.', 45000),
      ('Bánh mì thịt nướng', 'Thịt nướng than, đồ chua.', 38000),
      ('Bánh mì chảo', 'Trứng, xúc xích, sốt cà chua.', 52000),
    ],
    [
      ('Burger bò phô mai', 'Bò nướng, phô mai tan chảy.', 79000),
      ('Burger gà giòn', 'Gà rán giòn, sốt mù tạt mật ong.', 69000),
      ('Khoai tây chiên', 'Chiên giòn, rắc muối biển.', 35000),
    ],
    [
      ('Bún đậu mắm tôm', 'Đậu rán, chả cốm, thịt luộc.', 65000),
      ('Nem rán', 'Năm cuốn, kèm rau sống.', 45000),
      ('Bánh tráng trộn', 'Khô bò, xoài xanh, trứng cút.', 30000),
    ],
    [
      ('Trà sữa trân châu', 'Trân châu đường đen nấu trong ngày.', 48000),
      ('Trà đào cam sả', 'Thanh mát, đào miếng giòn.', 35000),
      ('Cà phê sữa đá', 'Cà phê phin pha đậm.', 29000),
    ],
  ];

  static const _toppings = OptionGroup(
    id: 'topping',
    name: 'Topping',
    maxSelect: 2,
    options: [
      ProductOption(id: 'top-1', name: 'Trứng chần', extraPrice: 8000),
      ProductOption(id: 'top-2', name: 'Thêm thịt', extraPrice: 20000),
      ProductOption(id: 'top-3', name: 'Quẩy giòn', extraPrice: 5000),
      ProductOption(
        id: 'top-4',
        name: 'Tiết luộc',
        extraPrice: 6000,
        isAvailable: false,
      ),
    ],
  );

  static const _sizes = OptionGroup(
    id: 'size',
    name: 'Kích cỡ',
    isRequired: true,
    minSelect: 1,
    options: [
      ProductOption(id: 'size-m', name: 'Vừa'),
      ProductOption(id: 'size-l', name: 'Lớn', extraPrice: 15000),
    ],
  );

  static Restaurant _restaurant(int i) {
    final (name, address, rating, count, distance, isOpen, _) = _places[i];
    return Restaurant(
      id: 'restaurant-$i',
      name: name,
      description: 'Món ngon nấu trong ngày, giao nóng tận nơi.',
      address: '$address, TP.HCM',
      phone: '02838${220000 + i * 137}',
      openTime: isOpen ? '06:30' : '16:00',
      closeTime: '22:00',
      isOpen: isOpen,
      ratingAvg: rating,
      ratingCount: count,
      distanceKm: distance,
      isFavorite: i == 0 || i == 2,
    );
  }

  /// Mỗi nhà hàng bán món của danh mục chính và thêm đồ uống.
  List<Product> _products() => [
    for (final (i, restaurant) in restaurants.indexed)
      for (final category in {_places[i].$7, 5})
        for (final (k, (name, description, price)) in _dishes[category].indexed)
          Product(
            id: 'product-$i-$category-$k',
            restaurantId: restaurant.id,
            restaurantName: restaurant.name,
            name: name,
            description: description,
            categoryId: categories[category].id,
            categoryName: categories[category].name,
            basePrice: price,
            salePrice: k == 1 ? price - 6000 : null,
            isAvailable: k != 2 || i.isOdd,
            isFeatured: k == 0,
            soldCount: 900 - i * 47 - k * 130,
            optionGroups: category == 5
                ? const [_sizes]
                : const [_sizes, _toppings],
          ),
  ];

  List<Voucher> get promotions {
    Voucher build(
      String code,
      String title,
      DiscountType type,
      int value, {
      int? max,
      int min = 0,
      int endsIn = 14,
    }) => Voucher(
      id: 'voucher-$code',
      code: code,
      title: title,
      discountType: type,
      discountValue: value,
      maxDiscountAmount: max,
      minOrderAmount: min,
      startAt: now.subtract(const Duration(days: 5)),
      endAt: now.add(Duration(days: endsIn)),
    );
    return [
      build(
        'FOODHUBNEW',
        'Giảm 30% cho đơn đầu tiên',
        DiscountType.percentage,
        30,
        max: 40000,
      ),
      build(
        'GIAM20K',
        'Giảm 20.000đ cho đơn từ 120.000đ',
        DiscountType.fixedAmount,
        20000,
        min: 120000,
      ),
      build(
        'CUOITUAN',
        'Cuối tuần giảm 15%',
        DiscountType.percentage,
        15,
        max: 30000,
        min: 80000,
      ),
    ];
  }

  static const addresses = [
    Address(
      id: 'address-1',
      label: 'Nhà',
      recipientName: 'Nguyễn Minh Khoa',
      recipientPhone: '0901234567',
      streetAddress: '2 Lê Lợi',
      ward: 'Phường Bến Nghé',
      district: 'Quận 1',
      city: 'TP.HCM',
      note: 'Gọi trước khi đến',
      isDefault: true,
    ),
    Address(
      id: 'address-2',
      label: 'Văn phòng',
      recipientName: 'Nguyễn Minh Khoa',
      recipientPhone: '0901234567',
      streetAddress: 'Tầng 12, 2 Hải Triều',
      district: 'Quận 1',
      city: 'TP.HCM',
    ),
  ];

  static const _activeStatuses = [
    OrderStatus.delivering,
    OrderStatus.pending,
    OrderStatus.preparing,
  ];

  List<CustomerOrder> _orders() => [
    for (var i = 0; i < 26; i++)
      () {
        final status = i < _activeStatuses.length
            ? _activeStatuses[i]
            : i % 8 == 5
            ? OrderStatus.cancelled
            : i % 11 == 6
            ? OrderStatus.rejected
            : OrderStatus.delivered;
        final restaurant = restaurants[i % restaurants.length];
        final menu = products
            .where((product) => product.restaurantId == restaurant.id)
            .toList();
        final address = addresses[i % 2];
        return CustomerOrder(
          id: 'order-$i',
          code: 'FH-${89241 - i * 3}',
          status: status,
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
          items: [
            for (var k = 0; k <= i % 2; k++)
              OrderItem(
                name: menu[k].name,
                quantity: 1 + (i + k) % 2,
                unitPrice: menu[k].price + 15000,
                options: const ['Lớn'],
                note: i == 0 && k == 0 ? 'Để riêng nước dùng' : null,
              ),
          ],
          deliveryFee: 15000 + i % 3 * 3000,
          discountAmount: i % 4 == 0 ? 10000 : 0,
          paymentMethod: PaymentMethod.values[i % 3],
          paymentStatus: status == OrderStatus.cancelled
              ? (i % 3 == 0 ? PaymentStatus.unpaid : PaymentStatus.refunded)
              : i % 3 == 0 && status != OrderStatus.delivered
              ? PaymentStatus.unpaid
              : PaymentStatus.paid,
          recipientName: address.recipientName,
          recipientPhone: address.recipientPhone,
          deliveryAddress: address.full,
          placedAt: now.subtract(Duration(minutes: 18 + i * 9, days: i * 2)),
          customerNote: i == 0 ? 'Để ở quầy lễ tân giúp mình.' : null,
          cancelReason: switch (status) {
            OrderStatus.cancelled => 'Mình đổi ý.',
            OrderStatus.rejected => 'Quán đã hết món.',
            _ => null,
          },
          isReviewed: i % 2 == 0,
        );
      }(),
  ];

  static const _comments = [
    (
      'Trần Thu Hà',
      5,
      'Món ngon, giao nhanh, còn nóng.',
      'Cảm ơn bạn đã ủng hộ quán!',
    ),
    ('Lê Quốc Bảo', 4, 'Phần ăn vừa đủ, sẽ đặt lại.', null),
    ('Phạm Hải Yến', 5, '', null),
    (
      'Hoàng Dũng',
      3,
      'Hơi mặn so với mình.',
      'Quán sẽ điều chỉnh, mong bạn thông cảm.',
    ),
  ];

  /// Đánh giá mẫu, giống nhau cho mọi nhà hàng.
  List<Review> get reviews => [
    for (var i = 0; i < 12; i++)
      () {
        final (name, rating, comment, reply) = _comments[i % _comments.length];
        return Review(
          id: 'review-$i',
          customerName: name,
          rating: rating,
          comment: comment,
          reply: reply,
          createdAt: now.subtract(Duration(days: i * 3 + 1)),
        );
      }(),
  ];

  List<AppNotification> _notifications() => [
    AppNotification(
      id: 'notification-0',
      title: 'Shipper đang giao món đến bạn',
      body: 'Đơn ${orders[0].code} sẽ đến trong ít phút.',
      createdAt: now.subtract(const Duration(minutes: 4)),
      orderId: orders[0].id,
    ),
    AppNotification(
      id: 'notification-1',
      title: 'Nhà hàng đang chuẩn bị món',
      body: '${orders[2].restaurantName} đang làm đơn ${orders[2].code}.',
      createdAt: now.subtract(const Duration(minutes: 26)),
      orderId: orders[2].id,
    ),
    AppNotification(
      id: 'notification-2',
      title: 'Ưu đãi cuối tuần',
      body: 'Nhập mã CUOITUAN để được giảm 15%.',
      createdAt: now.subtract(const Duration(hours: 20)),
      isRead: true,
    ),
    for (final order
        in orders.where((o) => o.status == OrderStatus.delivered).take(10))
      AppNotification(
        id: 'notification-${order.id}',
        title: 'Đơn hàng đã giao',
        body: 'Đơn ${order.code} đã giao xong. Chúc bạn ngon miệng!',
        createdAt: order.placedAt.add(const Duration(minutes: 40)),
        isRead: true,
        orderId: order.id,
      ),
  ];
}
