import 'package:flutter/foundation.dart';

import '../../../../shared/models/page_result.dart';
import '../models/delivery.dart';
import '../models/delivery_route.dart';
import '../models/shipper_event.dart';
import '../models/shipper_profile.dart';
import '../models/shipper_stats.dart';

/// Mọi dữ liệu mà giao diện Shipper cần, gồm cả quyền vị trí và tình trạng mạng.
///
/// Giao diện chỉ biết lớp này. App dùng `ApiShipperRepository`; test dùng `SampleShipperRepository`.
/// Lỗi trả về dưới dạng `ApiException`; `fieldErrors` được hiện ngay dưới ô nhập.
abstract interface class ShipperRepository {
  /// False thì mọi màn hình hiện thanh báo mất kết nối.
  ValueListenable<bool> get isOnline;

  /// Những thay đổi không do shipper bấm: đơn mới, đơn bị hủy, vị trí thay đổi.
  Stream<ShipperEvent> get events;

  Future<ShipperProfile> profile();
  Future<ShipperProfile> submitApplication(ShipperInfo info);
  Future<ShipperProfile> updateProfile(ShipperInfo info);

  Future<ShipperDashboard> dashboard();
  Future<ShipperDashboard> setAccepting({required bool isAccepting});

  /// Các đơn đang chờ shipper nhận.
  Future<PageResult<Delivery>> availableTasks({int page = 0});
  Future<Delivery> delivery(String id);

  /// Lỗi có mã [Delivery.takenCode] khi đơn đã có người nhận.
  Future<Delivery> accept(String id);
  Future<Delivery> pickUp(String id);
  Future<Delivery> complete(String id);

  /// Chưa lấy món thì đơn quay lại danh sách chờ; đã lấy món thì đơn bị hủy.
  Future<Delivery> fail(String id, String reason);

  /// Các đơn đã kết thúc từ [from] đến trước [to].
  Future<PageResult<Delivery>> history({
    DeliveryStatus? status,
    DateTime? from,
    DateTime? to,
    int page = 0,
  });
  Future<EarningsReport> earnings(EarningsPeriod period);

  Future<bool> hasLocationPermission();

  /// Trả về true khi người dùng đồng ý.
  Future<bool> requestLocationPermission();
  Future<DeliveryRoute> route(String deliveryId);

  /// Ngừng nhận thông báo và ngừng gửi vị trí.
  void dispose();
}
