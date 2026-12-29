import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:foodhub_mobile/core/exceptions/api_exception.dart';
import 'package:foodhub_mobile/features/shipper/data/api/api_shipper_repository.dart';
import 'package:foodhub_mobile/features/shipper/data/location/location_reporter.dart';
import 'package:foodhub_mobile/features/shipper/data/location/location_source.dart';
import 'package:foodhub_mobile/features/shipper/data/models/delivery.dart';
import 'package:foodhub_mobile/features/shipper/data/models/delivery_route.dart';
import 'package:foodhub_mobile/features/shipper/data/models/shipper_event.dart';
import 'package:foodhub_mobile/features/shipper/data/models/shipper_profile.dart';
import 'package:foodhub_mobile/features/shipper/data/models/shipper_stats.dart';

import '../../support/fake_backend.dart';

const _here = GeoPoint(10.775, 106.7);

class FakeLocation implements LocationSource {
  bool isAllowed = true;
  int watches = 0;
  int requests = 0;
  StreamController<GeoPoint> positions = StreamController.broadcast();

  @override
  bool canStart = true;

  @override
  Future<bool> hasPermission() async => isAllowed;

  @override
  Future<bool> requestPermission() async {
    requests++;
    return isAllowed;
  }

  @override
  Future<GeoPoint?> current() async => isAllowed ? _here : null;

  @override
  Stream<GeoPoint> watch() {
    watches++;
    return positions.stream;
  }
}

Map<String, Object?> deliveryJson(String status, {bool hasPoints = true}) => {
  'id': 'd1',
  'orderCode': 'FH1',
  'status': status,
  'restaurantName': 'Phở',
  'restaurantPhone': null,
  'pickupAddress': '1 Pasteur',
  'dropoffAddress': '2 Hải Triều',
  'recipientName': 'Minh Anh',
  'recipientPhone': '0901234567',
  'deliveryFee': 15000.0,
  'cashToCollect': 75000.0,
  'distanceKm': hasPoints ? 1.2 : null,
  'pickupLocation': hasPoints ? {'latitude': 10.7789, 'longitude': 106.699} : null,
  'dropoffLocation': hasPoints ? {'latitude': 10.7717, 'longitude': 106.7044} : null,
  'items': [
    {'name': 'Phở bò', 'quantity': 2},
  ],
  'createdAt': '2026-12-29T03:00:00Z',
};

const infoJson = {
  'fullName': 'Hùng',
  'phone': '0908123456',
  'identityNumber': '079012345678',
  'area': 'Quận 1',
  'vehicleType': 'ELECTRIC',
  'vehicleName': 'Klara',
  'vehicleColor': 'Đỏ',
  'licensePlate': '59-X1 123.45',
  'licenseNumber': null,
  'avatarUrl': '/shipper-avatars/u1?v=1',
};

/// Cho các Future đang chờ chạy xong.
Future<void> settle() => Future.delayed(const Duration(milliseconds: 20));

void main() {
  late FakeLocation location;
  late FakeBackend backend;
  late ApiShipperRepository repository;
  late StreamController<dynamic> socket;
  final sent = <Map<String, dynamic>>[];

  void start(Reply Function(RequestOptions request) handler) {
    location = FakeLocation();
    backend = FakeBackend(handler);
    socket = StreamController();
    sent.clear();
    repository = ApiShipperRepository(
      api: backend.api,
      token: () => 'token',
      location: location,
      connect: (_) => (
        ready: Future<void>.value(),
        stream: socket.stream,
        send: (message) =>
            sent.add(jsonDecode(message) as Map<String, dynamic>),
        close: () {},
      ),
    );
    addTearDown(repository.dispose);
  }

  Reply dashboardReply(List<Object> active) => okReply({
    'accepting': true,
    'active': active,
    'completedToday': 2,
    'earnedToday': 30000.0,
  });

  test('gửi hồ sơ kèm ảnh và đọc lại ảnh từ máy chủ', () async {
    start(
      (_) => okReply({
        'status': 'PENDING',
        'info': infoJson,
        'rejectReason': null,
        'deliveryCount': 0,
      }, 201),
    );
    final profile = await repository.submitApplication(
      ShipperInfo(
        fullName: 'Hùng',
        phone: '0908123456',
        identityNumber: '079012345678',
        area: 'Quận 1',
        vehicleType: VehicleType.electric,
        vehicleName: 'Klara',
        vehicleColor: 'Đỏ',
        licensePlate: '59-X1 123.45',
        licenseNumber: '',
        avatarBytes: Uint8List.fromList([1, 2, 3]),
      ),
    );
    final request = backend.requests.single;
    expect((request.method, request.path), ('POST', '/shipper-profile'));
    expect(request.data['vehicleType'], 'ELECTRIC');
    expect(request.data['avatarBase64'], base64Encode([1, 2, 3]));
    expect(profile.status, ApplicationStatus.pending);
    expect(profile.info!.licenseNumber, '');
    expect(profile.info!.avatarUrl, endsWith('/api/v1/shipper-avatars/u1?v=1'));
  });

  test('đọc đơn, lịch sử và thu nhập', () async {
    start(
      (request) => switch (request.path) {
        '/shipper/me/earnings' => okReply({
          'period': 'WEEK',
          'points': [
            {'start': '2026-12-28', 'deliveries': 2, 'amount': 30000.0},
          ],
        }),
        _ => okReply({
          'content': [deliveryJson('DELIVERED', hasPoints: false)],
          'page': 0,
          'size': 10,
          'totalElements': 1,
        }),
      },
    );
    final from = DateTime(2026, 12);
    final page = await repository.history(
      status: DeliveryStatus.delivered,
      from: from,
    );
    final query = backend.requests.single.queryParameters;
    expect(query['status'], 'DELIVERED');
    expect(query['from'], from.toUtc().toIso8601String());
    expect(query.containsKey('to'), isFalse);
    final delivery = page.content.single;
    expect(delivery.cashToCollect, 75000);
    expect(delivery.distanceKm, isNull);
    expect(delivery.restaurantPhone, '');
    expect(delivery.createdAt.isUtc, isFalse);

    final report = await repository.earnings(EarningsPeriod.week);
    expect(report.current.start, DateTime(2026, 12, 28));
    expect(report.current.amount, 30000);
  });

  test('mất mạng rồi có lại thì cập nhật tình trạng kết nối', () async {
    start((_) => okReply({'status': 'NONE'}));
    backend.offline = true;
    await expectLater(repository.profile(), throwsA(isA<ApiException>()));
    expect(repository.isOnline.value, isFalse);
    backend.offline = false;
    expect((await repository.profile()).status, ApplicationStatus.none);
    expect(repository.isOnline.value, isTrue);
  });

  test('chỉ gửi vị trí khi đang có đơn', () async {
    var status = 'IN_TRANSIT';
    start(
      (request) => switch (request.path) {
        '/shipper/me/dashboard' => dashboardReply([
          if (status == 'IN_TRANSIT') deliveryJson(status),
        ]),
        _ => okReply(deliveryJson(status)),
      },
    );
    const locationPath = '/shipper/deliveries/d1/location';
    await repository.dashboard();
    await settle();
    expect(location.watches, 1);
    location.positions.add(_here);
    await settle();
    await repository.requestLocationPermission();
    await settle();
    expect(backend.count(locationPath), 1);
    expect(
      backend.requests.lastWhere((r) => r.path == locationPath).data,
      {'latitude': 10.775, 'longitude': 106.7},
    );

    status = 'DELIVERED';
    await repository.complete('d1');
    expect(location.positions.hasListener, isFalse);
    location.positions.add(_here);
    await settle();
    expect(backend.count(locationPath), 1);
  });

  test('nhận đơn thì xin quyền vị trí, bị từ chối vẫn giao được', () async {
    start((_) => okReply(deliveryJson('ASSIGNED')));
    location.isAllowed = false;
    final delivery = await repository.accept('d1');
    await settle();
    expect(delivery.status, DeliveryStatus.assigned);
    expect(location.requests, 1);
    expect(location.watches, 0);
  });

  test('vẽ tuyến qua nhà hàng khi chưa lấy món, đi thẳng khi đã lấy', () async {
    var status = 'ASSIGNED';
    start((_) => okReply(deliveryJson(status)));
    expect((await repository.route('d1')).points, hasLength(3));
    status = 'IN_TRANSIT';
    final route = await repository.route('d1');
    expect(route.points, hasLength(2));
    expect(route.distanceKm, inInclusiveRange(0.5, 2));

    location.isAllowed = false;
    await expectLater(
      repository.route('d1'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'NO_POSITION')),
    );
  });

  test('chuyển thông báo của máy chủ thành sự kiện', () async {
    start((_) => dashboardReply(const []));
    final events = <ShipperEvent>[];
    repository.events.listen(events.add);
    await repository.dashboard();
    await settle();
    expect(sent.single, {'type': 'AUTH', 'token': 'token'});

    for (final message in [
      {'type': 'READY'},
      {'type': 'PING'},
      {'type': 'DELIVERY_AVAILABLE', 'deliveryId': 'd1', 'restaurantName': 'P'},
      {'type': 'DELIVERY_GONE', 'deliveryId': 'd1'},
      {
        'type': 'DELIVERY_CHANGED',
        'orderCode': 'FH1',
        'orderStatus': 'CANCELLED',
      },
    ]) {
      socket.add(jsonEncode(message));
    }
    await settle();
    expect(events, hasLength(3));
    expect((events[0] as TaskAdded).restaurantName, 'P');
    expect(events[1], isA<TaskRemoved>());
    expect((events[2] as DeliveryChanged).isCancelled, isTrue);
  });

  group('LocationReporter', () {
    late List<String> attempts;
    late Object? failure;
    late LocationReporter reporter;

    setUp(() {
      attempts = [];
      failure = null;
      location = FakeLocation();
      reporter = LocationReporter(
        source: location,
        interval: const Duration(hours: 1),
        send: (id, _) async {
          attempts.add(id);
          if (failure != null) throw failure!;
        },
      );
      addTearDown(reporter.dispose);
    });

    test('mất mạng thì giữ lại và gửi tiếp khi có mạng', () async {
      reporter.setActive(['d1']);
      await settle();
      location.positions.add(_here);
      await settle();
      failure = const ApiException(
        code: ApiException.networkCode,
        message: 'x',
      );
      await reporter.tick();
      failure = null;
      await reporter.tick();
      expect(attempts, ['d1', 'd1']);
      // Đã gửi xong và chưa di chuyển thì không gửi lại.
      await reporter.tick();
      expect(attempts, hasLength(2));
    });

    test('GPS bị tắt giữa chừng thì theo dõi lại', () async {
      reporter.setActive(['d1']);
      await settle();
      location.positions.addError('off');
      await settle();
      expect(reporter.last, isNull);
      await reporter.tick();
      expect(location.watches, 2);
    });

    test('ngừng gửi khi đơn không còn thuộc về mình', () async {
      failure = const ApiException(
        code: 'FORBIDDEN',
        message: 'x',
        statusCode: 403,
      );
      reporter.setActive(['d1']);
      await settle();
      location.positions.add(_here);
      await settle();
      await reporter.tick();
      await reporter.tick();
      expect(attempts, hasLength(1));
      expect(location.positions.hasListener, isFalse);
    });
  });
}
