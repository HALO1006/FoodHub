import '../../../../shared/enums/order_status.dart';
import '../../../../shared/models/page_result.dart';
import '../../../../shared/models/report_series.dart';
import '../../../category/data/models/food_category.dart';
import '../../../voucher/data/repositories/voucher_repository.dart';
import '../../../product/data/models/product.dart';
import '../models/restaurant_order.dart';
import '../models/restaurant_profile.dart';
import '../models/restaurant_stats.dart';

/// Mọi dữ liệu mà giao diện nhà hàng cần, gồm cả khuyến mãi ([VoucherRepository]).
///
/// Giao diện chỉ biết lớp này. Hiện dùng `SampleRestaurantOwnerRepository`; khi có API thì
/// viết một lớp khác rồi đổi tại `RestaurantShell`, không phải sửa màn hình nào.
/// Lỗi trả về dưới dạng `ApiException`; `fieldErrors` được hiện ngay dưới ô nhập.
abstract interface class RestaurantOwnerRepository
    implements VoucherRepository {
  Future<RestaurantProfile> profile();
  Future<RestaurantProfile> submitApplication(RestaurantInfo info);
  Future<RestaurantProfile> updateProfile(RestaurantInfo info);

  Future<RestaurantDashboard> dashboard();
  Future<bool> setOpen({required bool isOpen});

  Future<List<FoodCategory>> categories();
  Future<PageResult<Product>> products({
    String keyword = '',
    String? categoryId,
    bool? isAvailable,
    int page = 0,
  });

  /// Món kèm các nhóm tùy chọn.
  Future<Product> product(String id);

  /// Tạo mới khi `id` là null, ngược lại thì cập nhật cả món lẫn nhóm tùy chọn.
  Future<Product> saveProduct(Product product);
  Future<Product> setProductAvailable(String id, {required bool isAvailable});
  Future<void> deleteProduct(String id);

  /// Tìm theo mã đơn hoặc tên khách, các đơn đặt từ [from] đến trước [to].
  Future<PageResult<RestaurantOrder>> orders({
    String keyword = '',
    OrderStatus? status,
    DateTime? from,
    DateTime? to,
    int page = 0,
  });
  Future<RestaurantOrder> order(String id);
  Future<RestaurantOrder> confirmOrder(String id);
  Future<RestaurantOrder> rejectOrder(String id, String reason);
  Future<RestaurantOrder> startPreparing(String id);
  Future<RestaurantOrder> markReady(String id);

  Future<RestaurantReport> report({
    required DateTime from,
    required DateTime to,
    required ReportGroup group,
  });
}
