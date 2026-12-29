import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';

import '../models/delivery_route.dart';

/// Vị trí của máy.
abstract interface class LocationSource {
  Future<bool> hasPermission();

  /// Hỏi người dùng nếu cần; trả về true khi được phép.
  Future<bool> requestPermission();

  /// Null khi GPS đang tắt hoặc chưa bắt được vị trí.
  Future<GeoPoint?> current();

  /// Báo lỗi hoặc kết thúc khi GPS bị tắt giữa chừng; gọi lại để theo dõi tiếp.
  Stream<GeoPoint> watch();

  /// Android không cho bắt đầu theo dõi vị trí khi app đang chạy nền.
  bool get canStart;
}

class GeolocatorSource implements LocationSource {
  const GeolocatorSource();

  static bool _isAllowed(LocationPermission permission) =>
      permission == LocationPermission.always ||
      permission == LocationPermission.whileInUse;

  static GeoPoint _point(Position position) =>
      GeoPoint(position.latitude, position.longitude);

  @override
  bool get canStart {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  @override
  Future<bool> hasPermission() async =>
      _isAllowed(await Geolocator.checkPermission());

  @override
  Future<bool> requestPermission() async =>
      await hasPermission() ||
      _isAllowed(await Geolocator.requestPermission());

  @override
  Future<GeoPoint?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      return _point(
        await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            timeLimit: Duration(seconds: 15),
          ),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<GeoPoint> watch() {
    const accuracy = LocationAccuracy.high;
    const distanceFilter = 10;
    return Geolocator.getPositionStream(
      locationSettings:
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          // Có thông báo thường trực thì vị trí vẫn được gửi khi shipper mở app bản đồ.
          ? AndroidSettings(
              accuracy: accuracy,
              distanceFilter: distanceFilter,
              intervalDuration: const Duration(seconds: 5),
              foregroundNotificationConfig: const ForegroundNotificationConfig(
                notificationTitle: 'FoodHub đang chia sẻ vị trí',
                notificationText: 'Khách thấy bạn đến đâu trong lúc giao hàng.',
              ),
            )
          : const LocationSettings(
              accuracy: accuracy,
              distanceFilter: distanceFilter,
            ),
    ).map(_point);
  }
}
