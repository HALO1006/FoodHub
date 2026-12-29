import 'dart:math';

import '../../../../core/exceptions/api_exception.dart';
import '../models/admin_order.dart';
import '../models/admin_report.dart';
import '../models/admin_restaurant.dart';
import '../models/admin_user.dart';
import '../models/food_category.dart';
import '../../../../shared/models/page_result.dart';
import '../models/voucher.dart';
import '../repositories/admin_repository.dart';
import 'admin_sample_data.dart';

/// Kho dữ liệu mẫu trong bộ nhớ: thao tác có hiệu lực đến khi đóng khung quản trị.
class SampleAdminRepository implements AdminRepository {
  SampleAdminRepository({
    DateTime? now,
    this.latency = const Duration(milliseconds: 400),
  }) : _data = AdminSampleData(now ?? DateTime.now());

  static const int pageSize = 10;

  final Duration latency;
  final AdminSampleData _data;
  int _nextId = 0;

  Future<T> _reply<T>(T Function() body) => Future.delayed(latency, body);

  PageResult<T> _page<T>(Iterable<T> items, int page) {
    final all = items.toList();
    final start = min(page * pageSize, all.length);
    return PageResult(
      content: all.sublist(start, min(start + pageSize, all.length)),
      page: page,
      size: pageSize,
      totalElements: all.length,
    );
  }

  static bool _matches(String keyword, List<String> fields) {
    final normalized = keyword.trim().toLowerCase();
    return fields.any((field) => field.toLowerCase().contains(normalized));
  }

  /// Thay phần tử đầu tiên khớp [test] và trả về giá trị mới.
  static T _update<T>(
    List<T> list,
    bool Function(T) test,
    T Function(T) change,
  ) {
    final index = list.indexWhere(test);
    if (index < 0) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Không tìm thấy dữ liệu, có thể đã bị xóa.',
        statusCode: 404,
      );
    }
    return list[index] = change(list[index]);
  }

  @override
  Future<DashboardSummary> dashboard() => _reply(() {
    final today = ReportGroup.day.startOf(_data.now);
    final orders = [for (final order in _data.orders) order.summary];
    int revenueOf(Iterable<AdminOrder> list) => list
        .where((order) => order.status == OrderStatus.delivered)
        .fold(0, (sum, order) => sum + order.totalAmount);
    final todayOrders = orders.where((o) => !o.placedAt.isBefore(today));
    final newest = [..._data.restaurants]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return DashboardSummary(
      customers: _data.customers.length,
      restaurants: _data.restaurants.length,
      pendingRestaurants: _data.restaurants.where((r) => r.isPending).length,
      shippers: _data.shippers.length,
      pendingShippers: _data.shippers.where((s) => s.isPending).length,
      orders: orders.length,
      ordersToday: todayOrders.length,
      revenue: revenueOf(orders),
      revenueToday: revenueOf(todayOrders),
      recentOrders: orders.take(5).toList(),
      newRestaurants: newest.take(5).toList(),
    );
  });

  @override
  Future<AdminReport> report({
    required DateTime from,
    required DateTime to,
    required ReportGroup group,
  }) => _reply(() {
    bool inRange(DateTime date) => !date.isBefore(from) && date.isBefore(to);
    final orders = _data.orders.where((o) => inRange(o.summary.placedAt));
    final buckets = <DateTime, List<AdminOrder>>{
      for (
        var start = group.startOf(from);
        start.isBefore(to);
        start = group.next(start)
      )
        start: [],
    };
    final restaurants = <String, List<AdminOrder>>{};
    final shippers = <String, List<AdminOrder>>{};
    for (final order in orders) {
      final summary = order.summary;
      buckets[group.startOf(summary.placedAt)]!.add(summary);
      restaurants.putIfAbsent(summary.restaurantName, () => []).add(summary);
      if (order.shipperId != null) {
        shippers.putIfAbsent(order.shipperId!, () => []).add(summary);
      }
    }
    int revenueOf(List<AdminOrder> list) => list
        .where((order) => order.status == OrderStatus.delivered)
        .fold(0, (sum, order) => sum + order.totalAmount);
    List<RankedPartner> top(
      Map<String, List<AdminOrder>> groups,
      String Function(String key) nameOf,
    ) {
      final ranked = [
        for (final MapEntry(:key, :value) in groups.entries)
          RankedPartner(
            name: nameOf(key),
            orders: value
                .where((order) => order.status == OrderStatus.delivered)
                .length,
            revenue: revenueOf(value),
          ),
      ]..sort((a, b) => b.revenue.compareTo(a.revenue));
      return ranked.take(5).toList();
    }

    return AdminReport(
      group: group,
      points: [
        for (final MapEntry(key: start, value: list) in buckets.entries)
          ReportPoint(
            start: start,
            orders: list.length,
            delivered: list
                .where((order) => order.status == OrderStatus.delivered)
                .length,
            cancelled: list
                .where((order) => order.status.isClosedUnfulfilled)
                .length,
            revenue: revenueOf(list),
          ),
      ],
      newCustomers: _data.customers.where((c) => inRange(c.createdAt)).length,
      activeRestaurants: restaurants.length,
      topRestaurants: top(restaurants, (name) => name),
      topShippers: top(
        shippers,
        (id) => _data.shippers.firstWhere((s) => s.id == id).fullName,
      ),
    );
  });

  @override
  Future<PageResult<Customer>> customers({
    String keyword = '',
    UserStatus? status,
    int page = 0,
  }) => _reply(
    () => _page(
      _data.customers.where(
        (c) =>
            (status == null || c.status == status) &&
            _matches(keyword, [c.fullName, c.email, c.phone]),
      ),
      page,
    ),
  );

  @override
  Future<Customer> setCustomerStatus(String id, UserStatus status) => _reply(
    () => _update(
      _data.customers,
      (c) => c.id == id,
      (c) => c.copyWith(status: status),
    ),
  );

  @override
  Future<PageResult<AdminRestaurant>> restaurants({
    String keyword = '',
    RestaurantStatus? status,
    int page = 0,
  }) => _reply(
    () => _page(
      _data.restaurants.where(
        (r) =>
            (status == null || r.status == status) &&
            _matches(keyword, [r.name, r.ownerName, r.address, r.phone]),
      ),
      page,
    ),
  );

  Future<AdminRestaurant> _setRestaurant(
    String id,
    RestaurantStatus status, [
    String? reason,
  ]) => _reply(
    () => _update(
      _data.restaurants,
      (r) => r.id == id,
      (r) => r.withStatus(status, reason),
    ),
  );

  @override
  Future<AdminRestaurant> approveRestaurant(String id) =>
      _setRestaurant(id, RestaurantStatus.approved);

  @override
  Future<AdminRestaurant> rejectRestaurant(String id, String reason) =>
      _setRestaurant(id, RestaurantStatus.suspended, reason);

  @override
  Future<AdminRestaurant> lockRestaurant(String id, String reason) =>
      _setRestaurant(id, RestaurantStatus.suspended, reason);

  @override
  Future<AdminRestaurant> unlockRestaurant(String id) =>
      _setRestaurant(id, RestaurantStatus.approved);

  @override
  Future<PageResult<Shipper>> shippers({
    String keyword = '',
    UserStatus? status,
    int page = 0,
  }) => _reply(
    () => _page(
      _data.shippers.where(
        (s) =>
            (status == null || s.status == status) &&
            _matches(keyword, [s.fullName, s.email, s.phone, s.licensePlate]),
      ),
      page,
    ),
  );

  Future<Shipper> _setShipper(String id, UserStatus status, [String? reason]) =>
      _reply(
        () => _update(
          _data.shippers,
          (s) => s.id == id,
          (s) => s.withStatus(status, reason),
        ),
      );

  @override
  Future<Shipper> approveShipper(String id) =>
      _setShipper(id, UserStatus.active);

  @override
  Future<Shipper> rejectShipper(String id, String reason) =>
      _setShipper(id, UserStatus.banned, reason);

  @override
  Future<Shipper> lockShipper(String id, String reason) =>
      _setShipper(id, UserStatus.banned, reason);

  @override
  Future<Shipper> unlockShipper(String id) =>
      _setShipper(id, UserStatus.active);

  @override
  Future<PageResult<AdminOrder>> orders({
    String keyword = '',
    OrderStatus? status,
    DateTime? from,
    DateTime? to,
    bool needsRefund = false,
    int page = 0,
  }) => _reply(
    () => _page(
      _data.orders
          .map((order) => order.summary)
          .where(
            (o) =>
                (status == null || o.status == status) &&
                (from == null || !o.placedAt.isBefore(from)) &&
                (to == null || o.placedAt.isBefore(to)) &&
                (!needsRefund || o.needsRefund) &&
                _matches(keyword, [o.code]),
          ),
      page,
    ),
  );

  @override
  Future<AdminOrderDetail> order(String id) => _reply(
    () => _update(_data.orders, (o) => o.summary.id == id, (o) => o).detail,
  );

  @override
  Future<AdminOrderDetail> markRefunded(String id) => _reply(
    () => _update(
      _data.orders,
      (o) => o.summary.id == id,
      (o) => SampleOrder(
        o.detail.withSummary(
          o.summary.copyWith(paymentStatus: PaymentStatus.refunded),
        ),
        shipperId: o.shipperId,
      ),
    ).detail,
  );

  @override
  Future<PageResult<FoodCategory>> categories({
    String keyword = '',
    int page = 0,
  }) => _reply(() {
    final sorted = [..._data.categories]
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return _page(sorted.where((c) => _matches(keyword, [c.name])), page);
  });

  @override
  Future<FoodCategory> saveCategory(FoodCategory category) => _reply(() {
    final name = category.name.toLowerCase();
    if (_data.categories.any(
      (c) => c.id != category.id && c.name.toLowerCase() == name,
    )) {
      throw const ApiException(
        code: 'CATEGORY_NAME_EXISTS',
        message: 'Tên danh mục đã tồn tại',
        statusCode: 409,
        fieldErrors: {'name': 'Tên danh mục đã tồn tại'},
      );
    }
    if (category.id == null) {
      final created = category.withId('category-new-${_nextId++}');
      _data.categories.add(created);
      return created;
    }
    return _update(
      _data.categories,
      (c) => c.id == category.id,
      (_) => category,
    );
  });

  @override
  Future<void> deleteCategory(String id) =>
      _reply(() => _data.categories.removeWhere((c) => c.id == id));

  @override
  Future<PageResult<Voucher>> vouchers({
    String keyword = '',
    VoucherState? state,
    int page = 0,
  }) => _reply(
    () => _page(
      _data.vouchers.where(
        (v) =>
            (state == null || v.stateAt(_data.now) == state) &&
            _matches(keyword, [v.code, v.title]),
      ),
      page,
    ),
  );

  @override
  Future<Voucher> saveVoucher(Voucher voucher) => _reply(() {
    if (_data.vouchers.any(
      (v) => v.id != voucher.id && v.code == voucher.code,
    )) {
      throw const ApiException(
        code: 'VOUCHER_CODE_EXISTS',
        message: 'Mã giảm giá đã tồn tại',
        statusCode: 409,
        fieldErrors: {'code': 'Mã giảm giá đã tồn tại'},
      );
    }
    if (voucher.id == null) {
      final created = voucher.copyWith(id: 'voucher-new-${_nextId++}');
      _data.vouchers.insert(0, created);
      return created;
    }
    return _update(_data.vouchers, (v) => v.id == voucher.id, (_) => voucher);
  });

  @override
  Future<Voucher> setVoucherActive(String id, {required bool isActive}) =>
      _reply(
        () => _update(
          _data.vouchers,
          (v) => v.id == id,
          (v) => v.copyWith(isActive: isActive),
        ),
      );

  @override
  Future<void> deleteVoucher(String id) =>
      _reply(() => _data.vouchers.removeWhere((v) => v.id == id));
}
