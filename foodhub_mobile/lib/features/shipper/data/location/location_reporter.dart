import 'dart:async';

import '../../../../core/exceptions/api_exception.dart';
import '../models/delivery_route.dart';
import 'location_source.dart';

/// Gửi vị trí của shipper định kỳ, chỉ khi đang có đơn.
class LocationReporter {
  LocationReporter({
    required this._source,
    required this._send,
    this._interval = const Duration(seconds: 10),
  });

  final LocationSource _source;
  final Future<void> Function(String deliveryId, GeoPoint position) _send;
  final Duration _interval;

  final StreamController<GeoPoint> _positions = StreamController.broadcast();

  /// Các đơn đang giao.
  final Set<String> _active = {};

  /// Đơn chưa nhận được vị trí mới nhất; giữ lại để gửi tiếp khi có mạng.
  final Set<String> _unsent = {};
  Timer? _timer;
  StreamSubscription<GeoPoint>? _subscription;
  GeoPoint? _last;
  bool _isBusy = false;

  Stream<GeoPoint> get positions => _positions.stream;

  /// Vị trí gần nhất; null khi không theo dõi.
  GeoPoint? get last => _last;

  void setActive(Iterable<String> deliveryIds) {
    final next = deliveryIds.toSet();
    _unsent
      ..removeWhere((id) => !next.contains(id))
      ..addAll(next.difference(_active));
    _active
      ..clear()
      ..addAll(next);
    if (next.isEmpty) {
      _stop();
    } else {
      _timer ??= Timer.periodic(_interval, (_) => tick());
      unawaited(tick());
    }
  }

  void add(String deliveryId) => setActive({..._active, deliveryId});

  void remove(String deliveryId) =>
      setActive(_active.where((id) => id != deliveryId));

  /// Theo dõi lại nếu vừa có quyền hoặc GPS vừa bật, rồi gửi những gì chưa gửi được.
  Future<void> tick() async {
    if (_isBusy || _active.isEmpty) return;
    _isBusy = true;
    try {
      await _watch();
      final position = _last;
      if (position == null) return;
      for (final id in _unsent.toList()) {
        try {
          await _send(id, position);
          // Vị trí mới hơn có thể đến trong lúc gửi.
          if (identical(position, _last)) _unsent.remove(id);
        } on ApiException catch (error) {
          // Đơn không còn thuộc về shipper này. Lỗi khác (mất mạng) thì lần sau gửi lại.
          if (const [403, 404, 409].contains(error.statusCode)) {
            _active.remove(id);
            _unsent.remove(id);
          }
        }
      }
    } finally {
      _isBusy = false;
    }
    if (_active.isEmpty) _stop();
  }

  Future<void> _watch() async {
    if (_subscription != null || !_source.canStart) return;
    if (!await _source.hasPermission()) return;
    // Đơn có thể đã giao xong trong lúc chờ.
    if (_active.isEmpty || _subscription != null) return;
    _subscription = _source.watch().listen(
      (position) {
        _last = position;
        _unsent.addAll(_active);
        _positions.add(position);
      },
      onError: (_) => _unwatch(),
      onDone: _unwatch,
    );
  }

  void _unwatch() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _last = null;
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _unwatch();
  }

  void dispose() {
    _active.clear();
    _unsent.clear();
    _stop();
    _positions.close();
  }
}
