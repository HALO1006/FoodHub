import '../../../../core/network/api_client.dart';

class VoucherRepository {
  const VoucherRepository(this._api);

  final ApiClient _api;

  /// Số tiền được giảm cho giỏ hàng; máy chủ báo lỗi nếu mã không áp dụng được.
  Future<num> discountFor(
    String code, {
    required String restaurantId,
    required num amount,
  }) async {
    final data = await _api.post(
      '/vouchers/validate',
      body: {'code': code, 'restaurantId': restaurantId, 'orderAmount': amount},
    );
    return data['discountAmount'] as num;
  }
}
