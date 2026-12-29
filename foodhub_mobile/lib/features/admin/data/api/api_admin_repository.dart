import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/page_result.dart';
import '../models/admin_order.dart';
import '../models/admin_report.dart';
import '../models/admin_restaurant.dart';
import '../models/admin_user.dart';
import '../models/food_category.dart';
import '../models/voucher.dart';
import '../repositories/admin_repository.dart';
import 'admin_json.dart';

/// Dữ liệu thật từ API quản trị.
class ApiAdminRepository implements AdminRepository {
  const ApiAdminRepository(this._api);

  static const int _pageSize = 10;

  final ApiClient _api;

  Future<PageResult<T>> _page<T>(
    String path,
    T Function(dynamic json) read, {
    required String keyword,
    required int page,
    Map<String, Object?> filters = const {},
  }) async => pageFromJson(
    await _api.get(
      path,
      query: {
        'keyword': keyword.isEmpty ? null : keyword,
        'page': page,
        'size': _pageSize,
        ...filters,
      },
    ),
    read,
  );

  /// Máy chủ báo trùng bằng mã lỗi; đưa về đúng ô nhập để biểu mẫu tô đỏ.
  static Future<dynamic> _save(
    Future<dynamic> request, {
    required String duplicateCode,
    required String field,
  }) async {
    try {
      return await request;
    } on ApiException catch (error) {
      if (error.code != duplicateCode) rethrow;
      throw ApiException(
        code: error.code,
        message: error.message,
        statusCode: error.statusCode,
        fieldErrors: {field: error.message},
      );
    }
  }

  @override
  Future<DashboardSummary> dashboard() async =>
      dashboardFromJson(await _api.get('/admin/dashboard'));

  @override
  Future<AdminReport> report({
    required DateTime from,
    required DateTime to,
    required ReportGroup group,
  }) async => reportFromJson(
    group,
    await _api.get(
      '/admin/report',
      query: {
        'from': instant(from),
        'to': instant(to),
        'group': group.name.toUpperCase(),
      },
    ),
  );

  @override
  Future<PageResult<Customer>> customers({
    String keyword = '',
    UserStatus? status,
    int page = 0,
  }) => _page(
    '/admin/users',
    customerFromJson,
    keyword: keyword,
    page: page,
    filters: {'role': 'CUSTOMER', 'status': status?.code},
  );

  @override
  Future<Customer> setCustomerStatus(String id, UserStatus status) async =>
      customerFromJson(
        await _api.patch(
          '/admin/users/$id/status',
          body: {'status': status.code},
        ),
      );

  @override
  Future<PageResult<AdminRestaurant>> restaurants({
    String keyword = '',
    RestaurantStatus? status,
    int page = 0,
  }) => _page(
    '/admin/restaurants',
    restaurantFromJson,
    keyword: keyword,
    page: page,
    filters: {'status': status?.code},
  );

  Future<AdminRestaurant> _changeRestaurant(
    String id,
    String action, [
    String? reason,
  ]) async => restaurantFromJson(
    await _api.post(
      '/admin/restaurants/$id/$action',
      body: reason == null ? null : {'reason': reason},
    ),
  );

  @override
  Future<AdminRestaurant> approveRestaurant(String id) =>
      _changeRestaurant(id, 'approve');

  @override
  Future<AdminRestaurant> rejectRestaurant(String id, String reason) =>
      _changeRestaurant(id, 'reject', reason);

  @override
  Future<AdminRestaurant> lockRestaurant(String id, String reason) =>
      _changeRestaurant(id, 'lock', reason);

  @override
  Future<AdminRestaurant> unlockRestaurant(String id) =>
      _changeRestaurant(id, 'unlock');

  @override
  Future<PageResult<Shipper>> shippers({
    String keyword = '',
    UserStatus? status,
    int page = 0,
  }) => _page(
    '/admin/shippers',
    shipperFromJson,
    keyword: keyword,
    page: page,
    filters: {'status': status == null ? null : shipperStateOf(status)},
  );

  Future<Shipper> _changeShipper(
    String id,
    String action, [
    String? reason,
  ]) async => shipperFromJson(
    await _api.post(
      '/admin/shippers/$id/$action',
      body: reason == null ? null : {'reason': reason},
    ),
  );

  @override
  Future<Shipper> approveShipper(String id) => _changeShipper(id, 'approve');

  @override
  Future<Shipper> rejectShipper(String id, String reason) =>
      _changeShipper(id, 'reject', reason);

  @override
  Future<Shipper> lockShipper(String id, String reason) =>
      _changeShipper(id, 'lock', reason);

  @override
  Future<Shipper> unlockShipper(String id) => _changeShipper(id, 'unlock');

  @override
  Future<PageResult<AdminOrder>> orders({
    String keyword = '',
    OrderStatus? status,
    DateTime? from,
    DateTime? to,
    bool needsRefund = false,
    int page = 0,
  }) => _page(
    '/admin/orders',
    orderFromJson,
    keyword: keyword,
    page: page,
    filters: {
      'status': status?.code,
      'from': from == null ? null : instant(from),
      'to': to == null ? null : instant(to),
      'needsRefund': needsRefund,
    },
  );

  @override
  Future<AdminOrderDetail> order(String id) async =>
      orderDetailFromJson(await _api.get('/admin/orders/$id'));

  @override
  Future<AdminOrderDetail> markRefunded(String id) async =>
      orderDetailFromJson(await _api.post('/admin/orders/$id/refund'));

  @override
  Future<PageResult<FoodCategory>> categories({
    String keyword = '',
    int page = 0,
  }) => _page(
    '/admin/categories',
    categoryFromJson,
    keyword: keyword,
    page: page,
  );

  @override
  Future<FoodCategory> saveCategory(FoodCategory category) async {
    final id = category.id;
    final body = categoryToJson(category);
    return categoryFromJson(
      await _save(
        id == null
            ? _api.post('/categories', body: body)
            : _api.put('/categories/$id', body: body),
        duplicateCode: 'CATEGORY_EXISTS',
        field: 'name',
      ),
    );
  }

  @override
  Future<void> deleteCategory(String id) => _api.delete('/categories/$id');

  @override
  Future<PageResult<Voucher>> vouchers({
    String keyword = '',
    VoucherState? state,
    int page = 0,
  }) => _page(
    '/admin/vouchers',
    voucherFromJson,
    keyword: keyword,
    page: page,
    filters: {'state': state?.name.toUpperCase()},
  );

  @override
  Future<Voucher> saveVoucher(Voucher voucher) async {
    final id = voucher.id;
    final body = voucherToJson(voucher);
    return voucherFromJson(
      await _save(
        id == null
            ? _api.post('/admin/vouchers', body: body)
            : _api.put('/admin/vouchers/$id', body: body),
        duplicateCode: 'VOUCHER_CODE_EXISTS',
        field: 'code',
      ),
    );
  }

  @override
  Future<Voucher> setVoucherActive(String id, {required bool isActive}) async =>
      voucherFromJson(
        await _api.patch(
          '/admin/vouchers/$id/active',
          body: {'active': isActive},
        ),
      );

  @override
  Future<void> deleteVoucher(String id) => _api.delete('/admin/vouchers/$id');
}
