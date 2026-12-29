import '../models/admin_order.dart';
import '../models/admin_report.dart';
import '../models/admin_restaurant.dart';
import '../models/admin_user.dart';
import '../models/food_category.dart';
import '../../../../shared/models/page_result.dart';
import '../models/voucher.dart';

/// Mọi dữ liệu mà giao diện quản trị cần.
///
/// Giao diện chỉ biết lớp này. Hiện dùng `SampleAdminRepository`; khi có API thì viết
/// một lớp khác gọi máy chủ và đổi tại `AdminShell`, không phải sửa màn hình nào.
/// Lỗi trả về dưới dạng `ApiException`; `fieldErrors` được hiện ngay dưới ô nhập.
abstract interface class AdminRepository {
  Future<DashboardSummary> dashboard();

  /// Các đơn đặt từ [from] đến trước [to].
  Future<AdminReport> report({
    required DateTime from,
    required DateTime to,
    required ReportGroup group,
  });

  Future<PageResult<Customer>> customers({
    String keyword = '',
    UserStatus? status,
    int page = 0,
  });
  Future<Customer> setCustomerStatus(String id, UserStatus status);

  Future<PageResult<AdminRestaurant>> restaurants({
    String keyword = '',
    RestaurantStatus? status,
    int page = 0,
  });
  Future<AdminRestaurant> approveRestaurant(String id);
  Future<AdminRestaurant> rejectRestaurant(String id, String reason);
  Future<AdminRestaurant> lockRestaurant(String id, String reason);
  Future<AdminRestaurant> unlockRestaurant(String id);

  Future<PageResult<Shipper>> shippers({
    String keyword = '',
    UserStatus? status,
    int page = 0,
  });
  Future<Shipper> approveShipper(String id);
  Future<Shipper> rejectShipper(String id, String reason);
  Future<Shipper> lockShipper(String id, String reason);
  Future<Shipper> unlockShipper(String id);

  /// Các đơn đặt từ [from] đến trước [to]; [keyword] tìm theo mã đơn.
  Future<PageResult<AdminOrder>> orders({
    String keyword = '',
    OrderStatus? status,
    DateTime? from,
    DateTime? to,
    bool needsRefund = false,
    int page = 0,
  });
  Future<AdminOrderDetail> order(String id);
  Future<AdminOrderDetail> markRefunded(String id);

  Future<PageResult<FoodCategory>> categories({
    String keyword = '',
    int page = 0,
  });

  /// Tạo mới khi `id` là null, ngược lại thì cập nhật.
  Future<FoodCategory> saveCategory(FoodCategory category);
  Future<void> deleteCategory(String id);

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
