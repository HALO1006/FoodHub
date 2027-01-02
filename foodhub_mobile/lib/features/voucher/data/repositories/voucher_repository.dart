import '../../../../shared/models/page_result.dart';
import '../models/voucher.dart';

/// Dữ liệu của màn hình voucher. Quản trị viên thấy mọi voucher, chủ nhà hàng chỉ thấy của mình.
abstract interface class VoucherRepository {
  Future<PageResult<Voucher>> vouchers({
    String keyword = '',
    VoucherState? state,
    int page = 0,
  });

  /// Tạo mới khi `id` là null, ngược lại thì cập nhật.
  Future<Voucher> saveVoucher(Voucher voucher);
  Future<Voucher> setVoucherActive(String id, {required bool isActive});
  Future<void> deleteVoucher(String id);
}
