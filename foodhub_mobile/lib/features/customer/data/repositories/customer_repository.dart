import '../../../address/data/repositories/address_repository.dart';
import '../../../cart/data/repositories/cart_repository.dart';
import '../../../favorite/data/repositories/favorite_repository.dart';
import '../../../home/data/repositories/home_repository.dart';
import '../../../notification/data/repositories/notification_repository.dart';
import '../../../order/data/repositories/order_repository.dart';
import '../../../product/data/repositories/product_repository.dart';
import '../../../profile/data/repositories/profile_repository.dart';
import '../../../restaurant/data/repositories/restaurant_repository.dart';
import '../../../review/data/repositories/review_repository.dart';

/// Mọi dữ liệu mà giao diện khách hàng cần, gộp từ từng tính năng.
///
/// Giao diện chỉ biết lớp này. Hiện dùng `SampleCustomerRepository`; khi có API thì
/// viết một lớp khác rồi đổi tại `CustomerShell`, không phải sửa màn hình nào.
/// Lỗi trả về dưới dạng `ApiException`; `fieldErrors` được hiện ngay dưới ô nhập.
abstract interface class CustomerRepository
    implements
        HomeRepository,
        RestaurantRepository,
        ProductRepository,
        CartRepository,
        OrderRepository,
        ReviewRepository,
        FavoriteRepository,
        NotificationRepository,
        ProfileRepository,
        AddressRepository {}
