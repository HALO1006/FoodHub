import 'dart:math';

import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/order_item.dart';
import '../../../category/data/models/food_category.dart';
import '../../../voucher/data/models/voucher.dart';
import '../../../product/data/models/product.dart';
import '../models/restaurant_order.dart';
import '../models/restaurant_profile.dart';

/// Dữ liệu mẫu, luôn giống nhau với cùng một [now].
class RestaurantSampleData {
  RestaurantSampleData(this.now) {
    products = _products();
    orders = _orders();
    vouchers = _vouchers();
  }

  final DateTime now;
  final Random _random = Random(11);

  late final List<Product> products;

  /// Mới nhất trước.
  late final List<RestaurantOrder> orders;
  late final List<Voucher> vouchers;

  static const info = RestaurantInfo(
    name: 'Phở Thìn Lò Đúc',
    description: 'Phở bò gia truyền, nước dùng hầm xương 12 tiếng.',
    phone: '0908123456',
    addressLine: '19 Hai Bà Trưng',
    ward: 'Phường Bến Nghé',
    district: 'Quận 1',
    city: 'TP.HCM',
    openTime: '06:30',
    closeTime: '22:00',
  );

  static const rejectReason = 'Địa chỉ chưa đúng với giấy phép kinh doanh.';

  static const categories = [
    FoodCategory(id: 'pho', name: 'Phở'),
    FoodCategory(id: 'com', name: 'Cơm', displayOrder: 1),
    FoodCategory(id: 'them', name: 'Món thêm', displayOrder: 2),
    FoodCategory(id: 'nuoc', name: 'Đồ uống', displayOrder: 3),
  ];

  static const _customers = [
    ('Trần Minh Anh', '0901234567', '2 Hải Triều, Quận 1, TP.HCM'),
    ('Lê Quốc Bảo', '0912345678', '301 Điện Biên Phủ, Bình Thạnh, TP.HCM'),
    ('Phạm Thu Cúc', '0923456789', '56 Lê Văn Sỹ, Quận 3, TP.HCM'),
    ('Hoàng Văn Dũng', '0934567890', '12 Tôn Đản, Quận 4, TP.HCM'),
    ('Vũ Hải Đăng', '0945678901', '92 Quang Trung, Gò Vấp, TP.HCM'),
  ];

  static const _size = OptionGroup(
    id: 'size',
    name: 'Size',
    isRequired: true,
    minSelect: 1,
    options: [
      ProductOption(id: 'size-m', name: 'Tô vừa'),
      ProductOption(id: 'size-l', name: 'Tô lớn', extraPrice: 15000),
    ],
  );

  static const _topping = OptionGroup(
    id: 'topping',
    name: 'Topping',
    maxSelect: 3,
    options: [
      ProductOption(id: 'top-bo', name: 'Thêm thịt bò', extraPrice: 20000),
      ProductOption(id: 'top-trung', name: 'Trứng chần', extraPrice: 10000),
      ProductOption(id: 'top-quay', name: 'Quẩy giòn', extraPrice: 8000),
      ProductOption(
        id: 'top-tiet',
        name: 'Tiết luộc',
        extraPrice: 10000,
        isAvailable: false,
      ),
    ],
  );

  List<Product> _products() {
    var i = 0;
    Product item(
      String categoryId,
      String name,
      int price, {
      int? sale,
      bool isAvailable = true,
      String description = '',
      List<OptionGroup> groups = const [],
    }) {
      final category = categories.firstWhere((c) => c.id == categoryId);
      i++;
      return Product(
        id: 'product-$i',
        name: name,
        description: description,
        categoryId: categoryId,
        categoryName: category.name,
        basePrice: price,
        salePrice: sale,
        isAvailable: isAvailable,
        isFeatured: i <= 2,
        soldCount: 700 - i * 43,
        optionGroups: groups,
      );
    }

    const bowl = [_size, _topping];
    return [
      item(
        'pho',
        'Phở bò tái nạm',
        65000,
        description: 'Thịt bò tái tươi, nạm mềm và nước dùng trong.',
        groups: bowl,
      ),
      item('pho', 'Phở bò tái lăn', 70000, sale: 62000, groups: bowl),
      item('pho', 'Phở bò sốt vang', 75000, isAvailable: false, groups: bowl),
      item('pho', 'Phở gà ta', 60000, groups: bowl),
      item('com', 'Cơm tấm sườn bì', 55000, groups: const [_topping]),
      item('com', 'Cơm rang dưa bò', 60000),
      item('com', 'Cơm gà xối mỡ', 58000),
      item('them', 'Quẩy giòn', 10000),
      item('them', 'Gỏi cuốn tôm thịt', 35000),
      item('them', 'Nem rán Hà Nội', 45000, isAvailable: false),
      item('nuoc', 'Trà đào cam sả', 32000),
      item('nuoc', 'Trà tắc mật ong', 25000),
      item('nuoc', 'Nước sấu đá', 22000),
    ];
  }

  static const _openStatuses = [
    OrderStatus.pending,
    OrderStatus.pending,
    OrderStatus.pending,
    OrderStatus.confirmed,
    OrderStatus.preparing,
    OrderStatus.preparing,
    OrderStatus.readyForPickup,
    OrderStatus.delivering,
  ];

  List<RestaurantOrder> _orders() {
    var at = now;
    return [
      for (var i = 0; i < 220; i++)
        () {
          at = at.subtract(
            Duration(minutes: 2 + _random.nextInt(i < 14 ? 14 : 700)),
          );
          return _order(i, at);
        }(),
    ];
  }

  RestaurantOrder _order(int i, DateTime at) {
    final status = i < _openStatuses.length
        ? _openStatuses[i]
        : i % 17 == 4
        ? OrderStatus.rejected
        : i % 19 == 6
        ? OrderStatus.cancelled
        : OrderStatus.delivered;
    final (name, phone, address) = _customers[i % _customers.length];
    final isCod = i % 3 == 0;
    return RestaurantOrder(
      id: 'order-$i',
      code: 'FH-${21500 - i}',
      status: status,
      customerName: name,
      customerPhone: phone,
      deliveryAddress: address,
      items: [
        for (var k = 0; k <= i % 3; k++) _item(products[(i * 2 + k * 5) % 13]),
      ],
      deliveryFee: 15000 + i % 4 * 3000,
      discountAmount: i % 6 == 1 ? 10000 : 0,
      paymentMethod: isCod
          ? PaymentMethod.cod
          : i.isEven
          ? PaymentMethod.momo
          : PaymentMethod.vnpay,
      paymentStatus: isCod && status != OrderStatus.delivered
          ? PaymentStatus.unpaid
          : PaymentStatus.paid,
      placedAt: at,
      customerNote: i % 4 == 0 ? 'Cho mình xin thêm ớt và chanh.' : null,
      cancelReason: switch (status) {
        OrderStatus.rejected => 'Quán đã hết nguyên liệu.',
        OrderStatus.cancelled => 'Khách đổi ý.',
        _ => null,
      },
    );
  }

  static OrderItem _item(Product product) {
    // Chọn tùy chọn cuối cùng còn bán của mỗi nhóm.
    final chosen = [
      for (final group in product.optionGroups)
        group.options.lastWhere((option) => option.isAvailable),
    ];
    return OrderItem(
      name: product.name,
      quantity: product.basePrice < 40000 ? 2 : 1,
      unitPrice:
          product.price +
          chosen.fold(0, (sum, option) => sum + option.extraPrice),
      options: [for (final option in chosen) option.name],
      note: product.id == 'product-1' ? 'Nhiều hành, để riêng nước béo' : null,
    );
  }

  List<Voucher> _vouchers() {
    Voucher build(
      String code,
      String title,
      int percent, {
      required int startsIn,
      required int endsIn,
      int used = 0,
      bool isActive = true,
    }) => Voucher(
      id: 'voucher-$code',
      restaurantName: info.name,
      code: code,
      title: title,
      discountType: DiscountType.percentage,
      discountValue: percent,
      maxDiscountAmount: 30000,
      minOrderAmount: 100000,
      usageLimit: 200,
      usedCount: used,
      startAt: now.add(Duration(days: startsIn)),
      endAt: now.add(Duration(days: endsIn)),
      isActive: isActive,
    );
    return [
      build(
        'PHONGON20',
        'Giảm 20% cho đơn từ 100.000đ',
        20,
        startsIn: -10,
        endsIn: 20,
        used: 74,
      ),
      build('TRUAVUI10', 'Bữa trưa vui vẻ', 10, startsIn: 3, endsIn: 33),
      build(
        'CUOITUAN15',
        'Ưu đãi cuối tuần',
        15,
        startsIn: -20,
        endsIn: 10,
        used: 31,
        isActive: false,
      ),
      build(
        'KHAITRUONG',
        'Mừng khai trương',
        30,
        startsIn: -90,
        endsIn: -60,
        used: 188,
      ),
    ];
  }
}
