import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/order_item.dart';
import '../../../../shared/models/page_result.dart';
import '../../../../shared/sample/sample_route.dart';
import '../../../../shared/sample/sample_tools.dart';
import '../../../address/data/models/address.dart';
import '../../../cart/data/models/cart.dart';
import '../../../cart/data/repositories/cart_repository.dart';
import '../../../category/data/models/food_category.dart';
import '../../../delivery/data/models/order_tracking.dart';
import '../../../home/data/models/home_data.dart';
import '../../../notification/data/models/app_notification.dart';
import '../../../order/data/models/checkout.dart';
import '../../../order/data/models/customer_order.dart';
import '../../../product/data/models/product.dart';
import '../../../profile/data/models/customer_profile.dart';
import '../../../restaurant/data/models/restaurant.dart';
import '../../../review/data/models/review.dart';
import '../../../voucher/data/models/voucher.dart';
import '../repositories/customer_repository.dart';
import 'customer_sample_data.dart';

/// Kho dữ liệu mẫu trong bộ nhớ.
///
/// Thanh toán MoMo luôn chờ rồi thành công khi kiểm tra lại; VNPAY thất bại lần đầu
/// rồi thành công khi thử lại, để xem đủ các màn hình kết quả.
class SampleCustomerRepository implements CustomerRepository {
  SampleCustomerRepository({
    CustomerProfile? profile,
    DateTime? now,
    this.latency = const Duration(milliseconds: 400),
  }) : _data = CustomerSampleData(now ?? DateTime.now()),
       _profile = profile ?? CustomerSampleData.profile;

  final Duration latency;
  final CustomerSampleData _data;

  /// Gán false để xem giao diện khi tải lỗi.
  bool isOnline = true;

  /// Mật khẩu này luôn bị coi là sai, để xem lỗi khi đổi mật khẩu.
  static const String wrongPassword = 'saimatkhau1';

  CustomerProfile _profile;
  Cart _cart = const Cart();
  final List<Address> _addresses = [...CustomerSampleData.addresses];

  /// Đánh giá khách vừa gửi, theo nhà hàng.
  final Map<String, List<Review>> _newReviews = {};
  int _nextId = 0;

  Future<T> _reply<T>(T Function() body) => Future.delayed(latency, () {
    if (!isOnline) {
      throw const ApiException(
        code: ApiException.networkCode,
        message: 'Không có kết nối mạng, vui lòng kiểm tra lại.',
      );
    }
    return body();
  });

  static Never _notFound(String what) => throw ApiException(
    code: 'NOT_FOUND',
    message: 'Không tìm thấy $what.',
    statusCode: 404,
  );

  static int _indexWhere<T>(
    List<T> items,
    bool Function(T item) test,
    String what,
  ) {
    final index = items.indexWhere(test);
    return index < 0 ? _notFound(what) : index;
  }

  // Trang chủ, nhà hàng và món ăn

  @override
  Future<HomeData> home() => _reply(
    () => HomeData(
      promotions: _data.promotions,
      categories: CustomerSampleData.categories,
      featured: _data.restaurants
          .where((restaurant) => restaurant.ratingAvg >= 4.6)
          .toList(),
      suggested: _data.products
          .where((product) => product.isFeatured && product.isAvailable)
          .take(6)
          .toList(),
    ),
  );

  @override
  Future<List<FoodCategory>> categories() =>
      _reply(() => CustomerSampleData.categories);

  List<Product> _menuOf(String restaurantId) => _data.products
      .where((product) => product.restaurantId == restaurantId)
      .toList();

  @override
  Future<PageResult<Restaurant>> restaurants({
    String keyword = '',
    String? categoryId,
    double? minRating,
    double? maxDistanceKm,
    int page = 0,
  }) => _reply(
    () => samplePage(
      _data.restaurants.where((restaurant) {
        final menu = _menuOf(restaurant.id);
        return (minRating == null || restaurant.ratingAvg >= minRating) &&
            (maxDistanceKm == null ||
                (restaurant.distanceKm ?? 0) <= maxDistanceKm) &&
            (categoryId == null ||
                menu.any((product) => product.categoryId == categoryId)) &&
            matchesKeyword(keyword, [
              restaurant.name,
              for (final product in menu) product.name,
            ]);
      }),
      page,
    ),
  );

  int _restaurantIndex(String id) =>
      _indexWhere(_data.restaurants, (r) => r.id == id, 'nhà hàng');

  @override
  Future<RestaurantDetail> restaurant(String id) => _reply(
    () => RestaurantDetail(
      restaurant: _data.restaurants[_restaurantIndex(id)],
      menu: _menuOf(id),
    ),
  );

  Product _product(String id) =>
      _data.products[_indexWhere(_data.products, (p) => p.id == id, 'món')];

  @override
  Future<Product> product(String id) => _reply(() => _product(id));

  // Giỏ hàng

  @override
  Future<Cart> cart() => _reply(() => _cart);

  void _openCartFor(String restaurantId, {required bool replaceCart}) {
    final restaurant = _data.restaurants[_restaurantIndex(restaurantId)];
    if (!restaurant.isOpen) {
      throw const ApiException(
        code: 'RESTAURANT_CLOSED',
        message: 'Nhà hàng đang đóng cửa, vui lòng quay lại sau.',
        statusCode: 409,
      );
    }
    final isOther = _cart.restaurantId != restaurantId;
    if (!_cart.isEmpty && isOther && !replaceCart) {
      throw const ApiException(
        code: CartRepository.conflictCode,
        message: 'Giỏ hàng đang có món của nhà hàng khác.',
        statusCode: 409,
      );
    }
    if (isOther) {
      _cart = Cart(
        restaurantId: restaurant.id,
        restaurantName: restaurant.name,
      );
    }
  }

  void _setItems(List<CartItem> items) => _cart = items.isEmpty
      ? const Cart()
      : Cart(
          restaurantId: _cart.restaurantId,
          restaurantName: _cart.restaurantName,
          items: items,
        );

  @override
  Future<Cart> addToCart(CartItemRequest request, {bool replaceCart = false}) =>
      _reply(() {
        final product = _product(request.productId);
        _openCartFor(product.restaurantId!, replaceCart: replaceCart);
        final options = [
          for (final group in product.optionGroups)
            for (final option in group.options)
              if (request.optionIds.contains(option.id)) option,
        ];
        _setItems([
          ..._cart.items,
          CartItem(
            id: 'item-${_nextId++}',
            productId: product.id!,
            name: product.name,
            photo: product.photo,
            unitPrice: options.fold(
              product.price,
              (sum, option) => sum + option.extraPrice,
            ),
            quantity: request.quantity,
            options: [for (final option in options) option.name],
            note: request.note,
          ),
        ]);
        return _cart;
      });

  @override
  Future<Cart> updateCartItem(String id, {int? quantity, String? note}) =>
      _reply(() {
        _setItems([
          for (final item in _cart.items)
            if (item.id != id)
              item
            else
              CartItem(
                id: item.id,
                productId: item.productId,
                name: item.name,
                photo: item.photo,
                unitPrice: item.unitPrice,
                quantity: quantity ?? item.quantity,
                options: item.options,
                note: note == null
                    ? item.note
                    : note.isEmpty
                    ? null
                    : note,
                isAvailable: item.isAvailable,
              ),
        ]);
        return _cart;
      });

  @override
  Future<Cart> removeCartItem(String id) => _reply(() {
    _setItems([
      for (final item in _cart.items)
        if (item.id != id) item,
    ]);
    return _cart;
  });

  // Đặt hàng và thanh toán

  int _discountOf(String? code) {
    if (code == null) return 0;
    final voucher = _data.promotions
        .where((voucher) => voucher.code == code.toUpperCase())
        .firstOrNull;
    if (voucher == null) {
      throw const ApiException(
        code: 'VOUCHER_NOT_FOUND',
        message: 'Mã giảm giá không tồn tại hoặc đã hết hạn.',
        statusCode: 404,
      );
    }
    if (_cart.subtotal < voucher.minOrderAmount) {
      throw ApiException(
        code: 'VOUCHER_MIN_ORDER',
        message:
            'Mã này áp dụng cho đơn từ ${Formatters.money(voucher.minOrderAmount)}.',
        statusCode: 409,
      );
    }
    final value = voucher.discountType == DiscountType.percentage
        ? _cart.subtotal * voucher.discountValue ~/ 100
        : voucher.discountValue;
    return value
        .clamp(0, voucher.maxDiscountAmount ?? value)
        .clamp(0, _cart.subtotal);
  }

  CheckoutQuote _quote(String? voucherCode) => CheckoutQuote(
    subtotalAmount: _cart.subtotal,
    deliveryFee: 18000,
    discountAmount: _discountOf(voucherCode),
  );

  @override
  Future<CheckoutQuote> quote({String? addressId, String? voucherCode}) =>
      _reply(() => _quote(voucherCode));

  @override
  Future<CustomerOrder> placeOrder(CheckoutRequest request) => _reply(() {
    if (_cart.isEmpty) {
      throw const ApiException(
        code: 'CART_EMPTY',
        message: 'Giỏ hàng đang trống.',
        statusCode: 409,
      );
    }
    final address =
        _addresses[_indexWhere(
          _addresses,
          (a) => a.id == request.addressId,
          'địa chỉ',
        )];
    final quote = _quote(request.voucherCode);
    final order = CustomerOrder(
      id: 'order-new-${_nextId++}',
      code: 'FH-${89300 + _nextId}',
      status: OrderStatus.pending,
      restaurantId: _cart.restaurantId!,
      restaurantName: _cart.restaurantName!,
      items: [
        for (final item in _cart.items)
          OrderItem(
            name: item.name,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
            options: item.options,
            note: item.note,
          ),
      ],
      deliveryFee: quote.deliveryFee,
      discountAmount: quote.discountAmount,
      paymentMethod: request.paymentMethod,
      paymentStatus: switch (request.paymentMethod) {
        PaymentMethod.cod => PaymentStatus.unpaid,
        PaymentMethod.momo => PaymentStatus.pending,
        PaymentMethod.vnpay => PaymentStatus.failed,
      },
      recipientName: address.recipientName,
      recipientPhone: address.recipientPhone,
      deliveryAddress: address.full,
      placedAt: DateTime.now(),
      customerNote: request.customerNote,
    );
    _data.orders.insert(0, order);
    _cart = const Cart();
    return order;
  });

  int _orderIndex(String id) =>
      _indexWhere(_data.orders, (order) => order.id == id, 'đơn hàng');

  CustomerOrder _markPaid(String id) {
    final index = _orderIndex(id);
    return _data.orders[index] = _data.orders[index].copyWith(
      paymentStatus: PaymentStatus.paid,
    );
  }

  @override
  Future<CustomerOrder> checkPayment(String orderId) =>
      _reply(() => _markPaid(orderId));

  @override
  Future<CustomerOrder> retryPayment(String orderId) =>
      _reply(() => _markPaid(orderId));

  // Đơn hàng

  @override
  Future<PageResult<CustomerOrder>> orders({
    String keyword = '',
    OrderStatus? status,
    DateTime? from,
    DateTime? to,
    int page = 0,
  }) => _reply(
    () => samplePage(
      _data.orders.where(
        (order) =>
            (status == null || order.status == status) &&
            (from == null || !order.placedAt.isBefore(from)) &&
            (to == null || order.placedAt.isBefore(to)) &&
            matchesKeyword(keyword, [order.code, order.restaurantName]),
      ),
      page,
    ),
  );

  @override
  Future<CustomerOrder> order(String id) =>
      _reply(() => _data.orders[_orderIndex(id)]);

  @override
  Future<OrderTracking?> tracking(String orderId) => _reply(() {
    final order = _data.orders[_orderIndex(orderId)];
    if (!order.isOnTheWay && order.status != OrderStatus.delivered) return null;
    return OrderTracking(
      shipperName: CustomerSampleData.shipperName,
      shipperPhone: CustomerSampleData.shipperPhone,
      route: order.isOnTheWay
          ? sampleRoute(
              const [
                CustomerSampleData.shipperPosition,
                CustomerSampleData.customerPosition,
              ],
              restaurant: CustomerSampleData.restaurantPosition,
              customer: CustomerSampleData.customerPosition,
            )
          : null,
    );
  });

  @override
  Future<CustomerOrder> cancelOrder(String id, String reason) => _reply(() {
    final index = _orderIndex(id);
    final order = _data.orders[index];
    if (!order.canCancel) {
      throw const ApiException(
        code: 'INVALID_ORDER_STATUS',
        message: 'Đơn hàng không còn hủy được.',
        statusCode: 409,
      );
    }
    return _data.orders[index] = order.copyWith(
      status: OrderStatus.cancelled,
      cancelReason: reason,
      paymentStatus: order.paymentStatus == PaymentStatus.paid
          ? PaymentStatus.refunded
          : null,
    );
  });

  @override
  Future<Cart> reorder(String id, {bool replaceCart = false}) => _reply(() {
    final order = _data.orders[_orderIndex(id)];
    _openCartFor(order.restaurantId, replaceCart: replaceCart);
    final menu = _menuOf(order.restaurantId);
    _setItems([
      ..._cart.items,
      for (final item in order.items)
        for (final product in menu.where((p) => p.name == item.name))
          CartItem(
            id: 'item-${_nextId++}',
            productId: product.id!,
            name: product.name,
            photo: product.photo,
            unitPrice: item.unitPrice,
            quantity: item.quantity,
            options: item.options,
            note: item.note,
          ),
    ]);
    return _cart;
  });

  // Đánh giá, yêu thích, thông báo

  @override
  Future<PageResult<Review>> reviews(String restaurantId, {int page = 0}) =>
      _reply(
        () =>
            samplePage([...?_newReviews[restaurantId], ..._data.reviews], page),
      );

  @override
  Future<Review> submitReview(
    String orderId, {
    required int rating,
    required String comment,
  }) => _reply(() {
    final index = _orderIndex(orderId);
    final order = _data.orders[index];
    if (!order.canReview) {
      throw const ApiException(
        code: 'REVIEW_NOT_ALLOWED',
        message: 'Đơn này đã được đánh giá hoặc chưa giao xong.',
        statusCode: 409,
      );
    }
    _data.orders[index] = order.copyWith(isReviewed: true);
    final review = Review(
      id: 'review-new-${_nextId++}',
      customerName: _profile.fullName,
      rating: rating,
      comment: comment,
      createdAt: DateTime.now(),
    );
    _newReviews.putIfAbsent(order.restaurantId, () => []).insert(0, review);
    return review;
  });

  @override
  Future<PageResult<Restaurant>> favorites({int page = 0}) => _reply(
    () => samplePage(_data.restaurants.where((r) => r.isFavorite), page),
  );

  @override
  Future<void> setFavorite(String restaurantId, {required bool isFavorite}) =>
      _reply(() {
        final index = _restaurantIndex(restaurantId);
        _data.restaurants[index] = _data.restaurants[index].copyWith(
          isFavorite: isFavorite,
        );
      });

  @override
  Future<int> unreadCount() =>
      _reply(() => _data.notifications.where((n) => !n.isRead).length);

  @override
  Future<PageResult<AppNotification>> notifications({
    bool unreadOnly = false,
    int page = 0,
  }) => _reply(
    () => samplePage(
      _data.notifications.where((n) => !unreadOnly || !n.isRead),
      page,
    ),
  );

  void _markReadWhere(bool Function(AppNotification notification) test) {
    final list = _data.notifications;
    for (final (i, notification) in list.indexed.toList()) {
      if (test(notification)) list[i] = notification.asRead();
    }
  }

  @override
  Future<void> markRead(String id) =>
      _reply(() => _markReadWhere((n) => n.id == id));

  @override
  Future<void> markAllRead() => _reply(() => _markReadWhere((_) => true));

  // Hồ sơ và địa chỉ

  @override
  Future<CustomerProfile> profile() => _reply(() => _profile);

  @override
  Future<CustomerProfile> updateProfile(CustomerProfile profile) =>
      _reply(() => _profile = profile);

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _reply(() {
    if (currentPassword == wrongPassword) {
      throw const ApiException(
        code: 'INVALID_PASSWORD',
        message: 'Mật khẩu hiện tại không đúng.',
        statusCode: 400,
        fieldErrors: {'currentPassword': 'Mật khẩu hiện tại không đúng'},
      );
    }
  });

  @override
  Future<List<Address>> addresses() => _reply(() => [..._addresses]);

  @override
  Future<Address> saveAddress(Address address) => _reply(() {
    // Luôn có đúng một địa chỉ mặc định.
    final saved = address.copyWith(
      id: address.id ?? 'address-new-${_nextId++}',
      isDefault:
          address.isDefault ||
          !_addresses.any((a) => a.id != address.id && a.isDefault),
    );
    if (saved.isDefault) {
      for (final (i, old) in _addresses.indexed.toList()) {
        _addresses[i] = old.copyWith(isDefault: false);
      }
    }
    if (address.id == null) {
      _addresses.add(saved);
    } else {
      _addresses[_indexWhere(
            _addresses,
            (a) => a.id == address.id,
            'địa chỉ',
          )] =
          saved;
    }
    return saved;
  });

  @override
  Future<void> deleteAddress(String id) => _reply(() {
    final removed = _addresses.removeAt(
      _indexWhere(_addresses, (a) => a.id == id, 'địa chỉ'),
    );
    if (removed.isDefault && _addresses.isNotEmpty) {
      _addresses[0] = _addresses[0].copyWith(isDefault: true);
    }
  });
}
