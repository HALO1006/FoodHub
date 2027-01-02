import '../../../../core/exceptions/api_exception.dart';
import '../../../../shared/enums/application_status.dart';
import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/page_result.dart';
import '../../../../shared/models/report_series.dart';
import '../../../../shared/sample/sample_tools.dart';
import '../../../category/data/models/food_category.dart';
import '../../../voucher/data/models/voucher.dart';
import '../../../voucher/data/sample/sample_voucher_store.dart';
import '../../../product/data/models/product.dart';
import '../models/restaurant_order.dart';
import '../models/restaurant_profile.dart';
import '../models/restaurant_stats.dart';
import '../repositories/restaurant_owner_repository.dart';
import 'restaurant_sample_data.dart';

/// Kho dữ liệu mẫu trong bộ nhớ. Hồ sơ gửi lần đầu bị từ chối, gửi lại thì được duyệt;
/// kết quả có khi bấm "Kiểm tra lại".
class SampleRestaurantOwnerRepository implements RestaurantOwnerRepository {
  SampleRestaurantOwnerRepository({
    ApplicationStatus application = _isNew
        ? ApplicationStatus.none
        : ApplicationStatus.approved,
    DateTime? now,
    this.latency = const Duration(milliseconds: 400),
  }) : _data = RestaurantSampleData(now ?? DateTime.now()),
       _profile = application == ApplicationStatus.none
           ? const RestaurantProfile(status: ApplicationStatus.none)
           : RestaurantProfile(
               status: application,
               info: RestaurantSampleData.info,
               ratingAvg: 4.8,
               ratingCount: 326,
             );

  /// Chạy với `--dart-define=SAMPLE_NEW_RESTAURANT=true` để bắt đầu từ phần đăng ký.
  static const bool _isNew = bool.fromEnvironment('SAMPLE_NEW_RESTAURANT');

  final Duration latency;
  final RestaurantSampleData _data;
  late final _vouchers = SampleVoucherStore(_data.vouchers);

  /// Gán false để xem giao diện khi tải lỗi.
  bool isOnline = true;

  RestaurantProfile _profile;
  int _submissions = 0;
  bool _hasShownPending = false;
  bool _isOpen = true;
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

  @override
  Future<RestaurantProfile> profile() => _reply(() {
    // Lần tải đầu sau khi gửi vẫn chờ duyệt, lần sau mới có kết quả.
    if (_profile.status != ApplicationStatus.pending) return _profile;
    if (!_hasShownPending) {
      _hasShownPending = true;
      return _profile;
    }
    final rejected = _submissions == 1;
    return _profile = RestaurantProfile(
      status: rejected
          ? ApplicationStatus.rejected
          : ApplicationStatus.approved,
      info: _profile.info,
      rejectReason: rejected ? RestaurantSampleData.rejectReason : null,
    );
  });

  @override
  Future<RestaurantProfile> submitApplication(RestaurantInfo info) =>
      _reply(() {
        _submissions++;
        _hasShownPending = false;
        return _profile = RestaurantProfile(
          status: ApplicationStatus.pending,
          info: info,
        );
      });

  @override
  Future<RestaurantProfile> updateProfile(RestaurantInfo info) => _reply(
    () => _profile = RestaurantProfile(
      status: _profile.status,
      info: info,
      ratingAvg: _profile.ratingAvg,
      ratingCount: _profile.ratingCount,
    ),
  );

  Iterable<RestaurantOrder> _withStatus(OrderStatus status) =>
      _data.orders.where((order) => order.status == status);

  @override
  Future<RestaurantDashboard> dashboard() => _reply(() {
    final today = ReportGroup.day.startOf(DateTime.now());
    final delivered = _withStatus(OrderStatus.delivered)
        .where((order) => !order.placedAt.isBefore(today));
    final pending = _withStatus(OrderStatus.pending).toList();
    return RestaurantDashboard(
      isOpen: _isOpen,
      pending: pending.length,
      preparing:
          _withStatus(OrderStatus.confirmed).length +
          _withStatus(OrderStatus.preparing).length,
      completedToday: delivered.length,
      revenueToday: delivered.fold(0, (sum, order) => sum + order.revenue),
      newOrders: pending.reversed.take(5).toList(),
    );
  });

  @override
  Future<bool> setOpen({required bool isOpen}) =>
      _reply(() => _isOpen = isOpen);

  @override
  Future<List<FoodCategory>> categories() =>
      _reply(() => RestaurantSampleData.categories);

  @override
  Future<PageResult<Product>> products({
    String keyword = '',
    String? categoryId,
    bool? isAvailable,
    int page = 0,
  }) => _reply(
    () => samplePage(
      _data.products.where(
        (product) =>
            (categoryId == null || product.categoryId == categoryId) &&
            (isAvailable == null || product.isAvailable == isAvailable) &&
            matchesKeyword(keyword, [product.name]),
      ),
      page,
    ),
  );

  int _productIndex(String id) {
    final index = _data.products.indexWhere((product) => product.id == id);
    if (index < 0) {
      throw const ApiException(
        code: 'PRODUCT_NOT_FOUND',
        message: 'Không tìm thấy món, có thể đã bị xóa.',
        statusCode: 404,
      );
    }
    return index;
  }

  @override
  Future<Product> product(String id) =>
      _reply(() => _data.products[_productIndex(id)]);

  @override
  Future<Product> saveProduct(Product product) => _reply(() {
    final category = RestaurantSampleData.categories
        .where((category) => category.id == product.categoryId)
        .firstOrNull;
    final saved = product.copyWith(
      id: product.id ?? 'product-new-${_nextId++}',
      categoryName: category?.name,
    );
    if (product.id == null) {
      _data.products.insert(0, saved);
    } else {
      _data.products[_productIndex(product.id!)] = saved;
    }
    return saved;
  });

  @override
  Future<Product> setProductAvailable(String id, {required bool isAvailable}) =>
      _reply(() {
        final index = _productIndex(id);
        return _data.products[index] = _data.products[index].copyWith(
          isAvailable: isAvailable,
        );
      });

  @override
  Future<void> deleteProduct(String id) =>
      _reply(() => _data.products.removeAt(_productIndex(id)));

  @override
  Future<PageResult<RestaurantOrder>> orders({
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
            matchesKeyword(keyword, [order.code, order.customerName]),
      ),
      page,
    ),
  );

  int _orderIndex(String id) {
    final index = _data.orders.indexWhere((order) => order.id == id);
    if (index < 0) {
      throw const ApiException(
        code: 'ORDER_NOT_FOUND',
        message: 'Không tìm thấy đơn hàng',
        statusCode: 404,
      );
    }
    return index;
  }

  @override
  Future<RestaurantOrder> order(String id) =>
      _reply(() => _data.orders[_orderIndex(id)]);

  Future<RestaurantOrder> _move(
    String id, {
    required OrderStatus from,
    required OrderStatus to,
    String? reason,
  }) => _reply(() {
    final index = _orderIndex(id);
    final order = _data.orders[index];
    if (order.status != from) {
      throw const ApiException(
        code: 'INVALID_ORDER_STATUS',
        message: 'Đơn đã đổi trạng thái, vui lòng tải lại.',
        statusCode: 409,
      );
    }
    return _data.orders[index] = order.withStatus(to, reason);
  });

  @override
  Future<RestaurantOrder> confirmOrder(String id) =>
      _move(id, from: OrderStatus.pending, to: OrderStatus.confirmed);

  @override
  Future<RestaurantOrder> rejectOrder(String id, String reason) => _move(
    id,
    from: OrderStatus.pending,
    to: OrderStatus.rejected,
    reason: reason,
  );

  @override
  Future<RestaurantOrder> startPreparing(String id) =>
      _move(id, from: OrderStatus.confirmed, to: OrderStatus.preparing);

  @override
  Future<RestaurantOrder> markReady(String id) =>
      _move(id, from: OrderStatus.preparing, to: OrderStatus.readyForPickup);

  @override
  Future<RestaurantReport> report({
    required DateTime from,
    required DateTime to,
    required ReportGroup group,
  }) => _reply(() {
    final buckets = {
      for (
        var start = group.startOf(from);
        start.isBefore(to);
        start = group.next(start)
      )
        start: <RestaurantOrder>[],
    };
    final sold = <String, (int, int)>{};
    for (final order in _data.orders) {
      if (order.placedAt.isBefore(from) || !order.placedAt.isBefore(to)) {
        continue;
      }
      buckets[group.startOf(order.placedAt)]!.add(order);
      if (order.status != OrderStatus.delivered) continue;
      for (final item in order.items) {
        final (quantity, revenue) = sold[item.name] ?? (0, 0);
        sold[item.name] = (quantity + item.quantity, revenue + item.lineTotal);
      }
    }
    final top = [
      for (final MapEntry(key: name, value: (quantity, revenue))
          in sold.entries)
        TopProduct(name: name, quantity: quantity, revenue: revenue),
    ]..sort((a, b) => b.quantity.compareTo(a.quantity));
    return RestaurantReport(
      group: group,
      points: [
        for (final MapEntry(key: start, value: orders) in buckets.entries)
          () {
            final delivered = orders.where(
              (order) => order.status == OrderStatus.delivered,
            );
            return ReportPoint(
              start: start,
              orders: orders.length,
              delivered: delivered.length,
              cancelled: orders
                  .where((order) => order.status.isClosedUnfulfilled)
                  .length,
              revenue: delivered.fold(0, (sum, order) => sum + order.revenue),
            );
          }(),
      ],
      topProducts: top.take(5).toList(),
    );
  });

  @override
  Future<PageResult<Voucher>> vouchers({
    String keyword = '',
    VoucherState? state,
    int page = 0,
  }) =>
      _reply(() => _vouchers.find(keyword: keyword, state: state, page: page));

  /// Máy chủ tự gắn voucher với nhà hàng của người đang đăng nhập.
  @override
  Future<Voucher> saveVoucher(Voucher voucher) => _reply(
    () => _vouchers.save(
      Voucher(
        id: voucher.id,
        restaurantName: RestaurantSampleData.info.name,
        code: voucher.code,
        title: voucher.title,
        description: voucher.description,
        discountType: voucher.discountType,
        discountValue: voucher.discountValue,
        maxDiscountAmount: voucher.maxDiscountAmount,
        minOrderAmount: voucher.minOrderAmount,
        usageLimit: voucher.usageLimit,
        usageLimitPerUser: voucher.usageLimitPerUser,
        usedCount: voucher.usedCount,
        startAt: voucher.startAt,
        endAt: voucher.endAt,
        isActive: voucher.isActive,
      ),
    ),
  );

  @override
  Future<Voucher> setVoucherActive(String id, {required bool isActive}) =>
      _reply(() => _vouchers.setActive(id, isActive: isActive));

  @override
  Future<void> deleteVoucher(String id) => _reply(() => _vouchers.delete(id));
}
