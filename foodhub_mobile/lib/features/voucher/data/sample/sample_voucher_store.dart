import '../../../../core/exceptions/api_exception.dart';
import '../../../../shared/models/page_result.dart';
import '../../../../shared/sample/sample_tools.dart';
import '../models/voucher.dart';

/// Các voucher mẫu trong bộ nhớ, dùng chung cho kho mẫu của quản trị viên và nhà hàng.
class SampleVoucherStore {
  SampleVoucherStore(this._vouchers);

  final List<Voucher> _vouchers;
  int _nextId = 0;

  static const _notFound = ApiException(
    code: 'VOUCHER_NOT_FOUND',
    message: 'Không tìm thấy voucher, có thể đã bị xóa.',
    statusCode: 404,
  );

  PageResult<Voucher> find({
    required String keyword,
    required VoucherState? state,
    required int page,
  }) {
    final now = DateTime.now();
    return samplePage(
      _vouchers.where(
        (v) =>
            (state == null || v.stateAt(now) == state) &&
            matchesKeyword(keyword, [v.code, v.title]),
      ),
      page,
    );
  }

  Voucher save(Voucher voucher) {
    if (_vouchers.any((v) => v.id != voucher.id && v.code == voucher.code)) {
      throw const ApiException(
        code: 'VOUCHER_CODE_EXISTS',
        message: 'Mã giảm giá đã tồn tại',
        statusCode: 409,
        fieldErrors: {'code': 'Mã giảm giá đã tồn tại'},
      );
    }
    if (voucher.id == null) {
      final created = voucher.copyWith(id: 'voucher-new-${_nextId++}');
      _vouchers.insert(0, created);
      return created;
    }
    return _vouchers[_indexOf(voucher.id!)] = voucher;
  }

  Voucher setActive(String id, {required bool isActive}) {
    final index = _indexOf(id);
    return _vouchers[index] = _vouchers[index].copyWith(isActive: isActive);
  }

  void delete(String id) => _vouchers.removeWhere((v) => v.id == id);

  int _indexOf(String id) {
    final index = _vouchers.indexWhere((v) => v.id == id);
    return index < 0 ? throw _notFound : index;
  }
}
