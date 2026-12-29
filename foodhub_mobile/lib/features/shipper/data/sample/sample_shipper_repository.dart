import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../shared/models/page_result.dart';
import '../models/delivery.dart';
import '../models/delivery_route.dart';
import '../models/shipper_event.dart';
import '../models/shipper_profile.dart';
import '../models/shipper_stats.dart';
import '../repositories/shipper_repository.dart';
import 'shipper_sample_data.dart';

/// Kho dữ liệu mẫu trong bộ nhớ, để xem được mọi trạng thái của giao diện:
/// - Quyền vị trí lúc đầu chưa có.
/// - Hồ sơ gửi lần đầu bị từ chối, gửi lại thì được duyệt. Kết quả có khi bấm "Kiểm tra lại".
/// - Đơn [ShipperSampleData.takenTaskId] luôn có người khác nhận trước.
class SampleShipperRepository implements ShipperRepository {
  SampleShipperRepository({
    ApplicationStatus application = ApplicationStatus.approved,
    DateTime? now,
    this.latency = const Duration(milliseconds: 400),
  }) : _data = ShipperSampleData(now ?? DateTime.now()),
       _profile = application == ApplicationStatus.none
           ? const ShipperProfile(status: ApplicationStatus.none)
           : ShipperProfile(
               status: application,
               info: ShipperSampleData.info,
               deliveryCount: 148,
               ratingAvg: 4.9,
             );

  static const int pageSize = 10;

  final Duration latency;
  final ShipperSampleData _data;

  /// Gán false để xem giao diện khi mất mạng.
  @override
  final ValueNotifier<bool> isOnline = ValueNotifier(true);

  @override
  Stream<ShipperEvent> get events => const Stream.empty();

  ShipperProfile _profile;
  int _submissions = 0;
  bool _hasShownPending = false;
  bool _isAccepting = true;
  bool _hasLocation = false;
  final List<Delivery> _active = [];

  Future<T> _reply<T>(T Function() body) => Future.delayed(latency, () {
    if (!isOnline.value) {
      throw const ApiException(
        code: ApiException.networkCode,
        message: 'Không có kết nối mạng, vui lòng kiểm tra lại.',
      );
    }
    return body();
  });

  PageResult<T> _page<T>(Iterable<T> items, int page) {
    final all = items.toList();
    final start = min(page * pageSize, all.length);
    return PageResult(
      content: all.sublist(start, min(start + pageSize, all.length)),
      page: page,
      size: pageSize,
      totalElements: all.length,
    );
  }

  @override
  Future<ShipperProfile> profile() => _reply(() {
    // Lần tải đầu sau khi gửi vẫn chờ duyệt, lần sau mới có kết quả.
    final current = _profile;
    if (current.status == ApplicationStatus.pending && !_hasShownPending) {
      _hasShownPending = true;
    } else if (current.status == ApplicationStatus.pending) {
      final rejected = _submissions == 1;
      _profile = ShipperProfile(
        status: rejected
            ? ApplicationStatus.rejected
            : ApplicationStatus.approved,
        info: current.info,
        rejectReason: rejected ? ShipperSampleData.rejectReason : null,
      );
    }
    return _profile;
  });

  @override
  Future<ShipperProfile> submitApplication(ShipperInfo info) => _reply(() {
    _submissions++;
    _hasShownPending = false;
    return _profile = ShipperProfile(
      status: ApplicationStatus.pending,
      info: info,
    );
  });

  @override
  Future<ShipperProfile> updateProfile(ShipperInfo info) => _reply(
    () => _profile = ShipperProfile(
      status: _profile.status,
      info: info,
      deliveryCount: _profile.deliveryCount,
      ratingAvg: _profile.ratingAvg,
    ),
  );

  Iterable<Delivery> _deliveredSince(DateTime from) => _data.history.where(
    (d) =>
        d.status == DeliveryStatus.delivered && !d.finishedAt!.isBefore(from),
  );

  static int _earned(Iterable<Delivery> deliveries) =>
      deliveries.fold(0, (sum, delivery) => sum + delivery.deliveryFee);

  ShipperDashboard _dashboard() {
    final today = _deliveredSince(EarningsPeriod.day.startOf(DateTime.now()));
    return ShipperDashboard(
      isAccepting: _isAccepting,
      active: [..._active],
      completedToday: today.length,
      earnedToday: _earned(today),
    );
  }

  @override
  Future<ShipperDashboard> dashboard() => _reply(_dashboard);

  @override
  Future<ShipperDashboard> setAccepting({required bool isAccepting}) =>
      _reply(() {
        _isAccepting = isAccepting;
        return _dashboard();
      });

  @override
  Future<PageResult<Delivery>> availableTasks({int page = 0}) =>
      _reply(() => _page(_data.tasks, page));

  Delivery _find(String id) =>
      [..._active, ..._data.tasks, ..._data.history].firstWhere(
        (delivery) => delivery.id == id,
        orElse: () => throw const ApiException(
          code: 'DELIVERY_NOT_FOUND',
          message: 'Không tìm thấy đơn giao hàng',
          statusCode: 404,
        ),
      );

  @override
  Future<Delivery> delivery(String id) => _reply(() => _find(id));

  @override
  Future<Delivery> accept(String id) => _reply(() {
    final index = _data.tasks.indexWhere((task) => task.id == id);
    final taken = index < 0 || id == ShipperSampleData.takenTaskId;
    final task = index < 0 ? null : _data.tasks.removeAt(index);
    if (taken) {
      throw const ApiException(
        code: Delivery.takenCode,
        message: 'Đơn đã có người nhận',
        statusCode: 409,
      );
    }
    final accepted = ShipperSampleData.withContact(task!)
        .copyWith(status: DeliveryStatus.assigned);
    _active.add(accepted);
    return accepted;
  });

  int _activeIndex(String id, DeliveryStatus expected) {
    final index = _active.indexWhere(
      (delivery) => delivery.id == id && delivery.status == expected,
    );
    if (index < 0) {
      throw const ApiException(
        code: 'INVALID_DELIVERY_STATUS',
        message: 'Đơn đã đổi trạng thái, vui lòng tải lại.',
        statusCode: 409,
      );
    }
    return index;
  }

  Delivery _finish(int index, DeliveryStatus status, [String? reason]) {
    final finished = _active
        .removeAt(index)
        .copyWith(
          status: status,
          finishedAt: DateTime.now(),
          failReason: reason,
        );
    _data.history.insert(0, finished);
    return finished;
  }

  @override
  Future<Delivery> pickUp(String id) => _reply(() {
    final index = _activeIndex(id, DeliveryStatus.assigned);
    return _active[index] = _active[index].copyWith(
      status: DeliveryStatus.inTransit,
    );
  });

  @override
  Future<Delivery> complete(String id) => _reply(
    () => _finish(
      _activeIndex(id, DeliveryStatus.inTransit),
      DeliveryStatus.delivered,
    ),
  );

  @override
  Future<Delivery> fail(String id, String reason) => _reply(() {
    final current = _find(id);
    final index = _activeIndex(id, current.status);
    if (current.status == DeliveryStatus.inTransit) {
      return _finish(index, DeliveryStatus.cancelled, reason);
    }
    _active.removeAt(index);
    final returned = current.copyWith(status: DeliveryStatus.waitingShipper);
    _data.tasks.add(returned);
    return returned;
  });

  @override
  Future<PageResult<Delivery>> history({
    DeliveryStatus? status,
    DateTime? from,
    DateTime? to,
    int page = 0,
  }) => _reply(
    () => _page(
      _data.history.where(
        (d) =>
            (status == null || d.status == status) &&
            (from == null || !d.finishedAt!.isBefore(from)) &&
            (to == null || d.finishedAt!.isBefore(to)),
      ),
      page,
    ),
  );

  @override
  Future<EarningsReport> earnings(EarningsPeriod period) => _reply(() {
    final current = period.startOf(DateTime.now());
    final count = period == EarningsPeriod.month ? 6 : 7;
    return EarningsReport(
      period: period,
      points: [
        for (var i = count - 1; i >= 0; i--)
          () {
            final start = period.before(current, i);
            final end = period.before(current, i - 1);
            final done = _deliveredSince(start)
                .where((d) => d.finishedAt!.isBefore(end));
            return EarningsPoint(
              start: start,
              deliveries: done.length,
              amount: _earned(done),
            );
          }(),
      ],
    );
  });

  @override
  Future<bool> hasLocationPermission() async => _hasLocation;

  @override
  Future<bool> requestLocationPermission() async => _hasLocation = true;

  @override
  Future<DeliveryRoute> route(String deliveryId) =>
      _reply(() => ShipperSampleData.routeOf(_find(deliveryId)));

  @override
  void dispose() {}
}
