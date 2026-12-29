import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/realtime_client.dart';
import '../../../../shared/models/page_result.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../location/location_reporter.dart';
import '../location/location_source.dart';
import '../models/delivery.dart';
import '../models/delivery_route.dart';
import '../models/shipper_event.dart';
import '../models/shipper_profile.dart';
import '../models/shipper_stats.dart';
import '../repositories/shipper_repository.dart';
import 'shipper_json.dart';

/// Dữ liệu thật: gọi API, nhận thông báo qua WebSocket và gửi vị trí GPS khi đang có đơn.
class ApiShipperRepository implements ShipperRepository {
  ApiShipperRepository({
    required this._api,
    required String? Function() token,
    this._location = const GeolocatorSource(),
    RealtimeConnection Function(Uri url)? connect,
  }) {
    _realtime = RealtimeClient(
      url: AppConfig.realtimeUrl,
      token: token,
      onLost: _checkConnection,
      connect: connect,
    );
    _realtime.messages.listen(_onMessage);
    _reporter = LocationReporter(source: _location, send: _sendPosition);
    _reporter.positions.listen((_) => _emit(const Moved()));
  }

  /// Dùng phiên đang đăng nhập.
  factory ApiShipperRepository.of(AuthController auth) =>
      ApiShipperRepository(api: auth.api, token: () => auth.accessToken);

  static const int _pageSize = 10;

  /// Đường phố dài hơn đường thẳng khoảng chừng này trong nội thành.
  static const double _detour = 1.3;

  final ApiClient _api;
  final LocationSource _location;
  late final RealtimeClient _realtime;
  late final LocationReporter _reporter;
  final StreamController<ShipperEvent> _events = StreamController.broadcast();
  final ValueNotifier<bool> _isOnline = ValueNotifier(true);
  bool _wasConnected = false;
  bool _isDisposed = false;

  @override
  ValueListenable<bool> get isOnline => _isOnline;

  @override
  Stream<ShipperEvent> get events => _events.stream;

  void _emit(ShipperEvent event) {
    if (!_isDisposed) _events.add(event);
  }

  /// Mọi lời gọi đi qua đây để biết còn mạng hay không.
  Future<dynamic> _call(Future<dynamic> request) async {
    try {
      final data = await request;
      if (!_isDisposed) _isOnline.value = true;
      return data;
    } on ApiException catch (error) {
      if (!_isDisposed) {
        _isOnline.value = error.code != ApiException.networkCode;
      }
      rethrow;
    }
  }

  /// Token hết hạn thì lời gọi này cũng làm mới nó trước khi kết nối lại.
  Future<void> _checkConnection() => _call(_api.get('/users/me'));

  void _onMessage(Map<String, dynamic> message) {
    switch (message['type']) {
      case 'READY':
        if (!_isDisposed) _isOnline.value = true;
        if (_wasConnected) _emit(const Reconnected());
        _wasConnected = true;
        unawaited(_reporter.tick());
      case 'DELIVERY_AVAILABLE':
        _emit(TaskAdded(message['restaurantName'] as String));
      case 'DELIVERY_GONE':
        _emit(const TaskRemoved());
      case 'DELIVERY_CHANGED':
        final status = message['orderStatus'];
        _emit(
          DeliveryChanged(
            orderCode: message['orderCode'] as String,
            isReady: status == 'READY_FOR_PICKUP',
            isCancelled: status == 'CANCELLED',
          ),
        );
    }
  }

  Future<void> _sendPosition(String deliveryId, GeoPoint position) => _call(
    _api.post(
      '/shipper/deliveries/$deliveryId/location',
      body: {'latitude': position.latitude, 'longitude': position.longitude},
    ),
  );

  Object _infoBody(ShipperInfo info) => {
    'fullName': info.fullName,
    'phone': info.phone,
    'identityNumber': info.identityNumber,
    'area': info.area,
    'vehicleType': info.vehicleType.code,
    'vehicleName': info.vehicleName,
    'vehicleColor': info.vehicleColor,
    'licensePlate': info.licensePlate,
    'licenseNumber': info.licenseNumber,
    'avatarBase64': switch (info.avatarBytes) {
      final bytes? => base64Encode(bytes),
      null => null,
    },
  };

  @override
  Future<ShipperProfile> profile() async =>
      profileFromJson(await _call(_api.get('/shipper-profile')));

  @override
  Future<ShipperProfile> submitApplication(ShipperInfo info) async =>
      profileFromJson(
        await _call(_api.post('/shipper-profile', body: _infoBody(info))),
      );

  @override
  Future<ShipperProfile> updateProfile(ShipperInfo info) async =>
      profileFromJson(
        await _call(_api.put('/shipper-profile', body: _infoBody(info))),
      );

  ShipperDashboard _dashboard(dynamic json) {
    final dashboard = dashboardFromJson(json);
    if (!_isDisposed) {
      // Đã được duyệt và đang ở trang chính: từ đây mới cần thông báo và vị trí.
      _realtime.start();
      _reporter.setActive([for (final d in dashboard.active) d.id]);
    }
    return dashboard;
  }

  @override
  Future<ShipperDashboard> dashboard() async =>
      _dashboard(await _call(_api.get('/shipper/me/dashboard')));

  @override
  Future<ShipperDashboard> setAccepting({required bool isAccepting}) async =>
      _dashboard(
        await _call(
          _api.put(
            '/shipper/me/availability',
            body: {'accepting': isAccepting},
          ),
        ),
      );

  @override
  Future<PageResult<Delivery>> availableTasks({int page = 0}) async =>
      deliveryPageFromJson(
        await _call(
          _api.get(
            '/shipper/me/tasks',
            query: {'page': page, 'size': _pageSize},
          ),
        ),
      );

  @override
  Future<Delivery> delivery(String id) async =>
      deliveryFromJson(await _call(_api.get('/shipper/deliveries/$id')));

  Future<Delivery> _act(String id, String action, {Object? body}) async {
    final delivery = deliveryFromJson(
      await _call(_api.post('/shipper/deliveries/$id/$action', body: body)),
    );
    if (_isDisposed) return delivery;
    if (delivery.status.isActive) {
      _reporter.add(id);
    } else {
      _reporter.remove(id);
    }
    return delivery;
  }

  @override
  Future<Delivery> accept(String id) async {
    final delivery = await _act(id, 'accept');
    // Khách cần thấy shipper kể cả khi shipper không mở bản đồ. Từ chối thì vẫn giao hàng được.
    unawaited(requestLocationPermission());
    return delivery;
  }

  @override
  Future<Delivery> pickUp(String id) => _act(id, 'pickup');

  @override
  Future<Delivery> complete(String id) => _act(id, 'complete');

  @override
  Future<Delivery> fail(String id, String reason) =>
      _act(id, 'failed', body: {'reason': reason});

  @override
  Future<PageResult<Delivery>> history({
    DeliveryStatus? status,
    DateTime? from,
    DateTime? to,
    int page = 0,
  }) async => deliveryPageFromJson(
    await _call(
      _api.get(
        '/shipper/me/deliveries/history',
        query: {
          'status': status?.code,
          'from': from?.toUtc().toIso8601String(),
          'to': to?.toUtc().toIso8601String(),
          'page': page,
          'size': _pageSize,
        },
      ),
    ),
  );

  @override
  Future<EarningsReport> earnings(EarningsPeriod period) async =>
      earningsFromJson(
        period,
        await _call(
          _api.get(
            '/shipper/me/earnings',
            query: {'period': period.name.toUpperCase()},
          ),
        ),
      );

  @override
  Future<bool> hasLocationPermission() => _location.hasPermission();

  @override
  Future<bool> requestLocationPermission() async {
    final isAllowed = await _location.requestPermission();
    if (isAllowed) unawaited(_reporter.tick());
    return isAllowed;
  }

  @override
  Future<DeliveryRoute> route(String deliveryId) async {
    final delivery = await this.delivery(deliveryId);
    final restaurant = delivery.pickup;
    final customer = delivery.dropoff;
    if (restaurant == null || customer == null) {
      throw const ApiException(
        code: 'NO_COORDINATES',
        message:
            'Địa chỉ của đơn này chưa có tọa độ nên không vẽ được bản đồ. '
            'Hãy dùng nút "Chỉ đường" ở trang chi tiết đơn.',
      );
    }
    final shipper = _reporter.last ?? await _location.current();
    if (shipper == null) {
      throw const ApiException(
        code: 'NO_POSITION',
        message:
            'Chưa xác định được vị trí của bạn. Hãy bật định vị (GPS) rồi thử lại.',
      );
    }
    // Đã lấy món thì chỉ còn chặng đến khách.
    final points = [
      shipper,
      if (delivery.status != DeliveryStatus.inTransit) restaurant,
      customer,
    ];
    var distance = 0.0;
    for (var i = 1; i < points.length; i++) {
      distance += points[i - 1].distanceTo(points[i]) * _detour;
    }
    return DeliveryRoute(
      shipper: shipper,
      restaurant: restaurant,
      customer: customer,
      points: points,
      distanceKm: distance,
      // Trung bình 20 km/h trong thành phố.
      duration: Duration(minutes: (distance * 3).ceil() + 1),
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    _realtime.dispose();
    _reporter.dispose();
    _events.close();
    _isOnline.dispose();
  }
}
