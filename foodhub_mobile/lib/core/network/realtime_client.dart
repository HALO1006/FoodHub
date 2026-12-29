import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Một kết nối đang mở; tách ra để test không cần mạng.
typedef RealtimeConnection = ({
  Future<void> ready,
  Stream<dynamic> stream,
  void Function(String message) send,
  void Function() close,
});

/// Nhận thông báo tức thời của máy chủ và tự kết nối lại khi rớt mạng.
///
/// Máy chủ gửi JSON có `type`: `DELIVERY_AVAILABLE`, `DELIVERY_GONE`, `DELIVERY_CHANGED` cho shipper;
/// `ORDER_STATUS`, `LOCATION` cho người đang theo dõi đơn bằng [follow]. `READY` báo vừa kết nối xong:
/// có thể đã lỡ thông báo trong lúc mất mạng nên hãy tải lại dữ liệu.
class RealtimeClient {
  RealtimeClient({
    required this._url,
    required this._token,
    required this._onLost,
    RealtimeConnection Function(Uri url)? connect,
  }) : _connect = connect ?? _connectWebSocket;

  final Uri _url;
  final String? Function() _token;

  /// Gọi khi kết nối kết thúc: gọi thử một API để làm mới token và biết còn mạng hay không.
  final Future<void> Function() _onLost;
  final RealtimeConnection Function(Uri url) _connect;

  /// Máy chủ báo còn sống mỗi 30 giây; im lặng lâu hơn thế này là đã rớt.
  static const Duration _silence = Duration(seconds: 75);
  static const Duration _connectTimeout = Duration(seconds: 10);

  final StreamController<Map<String, dynamic>> _messages =
      StreamController.broadcast();
  final Set<String> _followed = {};
  RealtimeConnection? _connection;
  bool _isReady = false;
  bool _isRunning = false;
  Timer? _timer;
  Completer<void>? _waiting;

  Stream<Map<String, dynamic>> get messages => _messages.stream;

  static RealtimeConnection _connectWebSocket(Uri url) {
    final channel = WebSocketChannel.connect(url);
    return (
      ready: channel.ready,
      stream: channel.stream,
      send: channel.sink.add,
      // Đóng một kết nối đã hỏng có thể báo lỗi; không còn gì để xử lý.
      close: () => channel.sink.close().ignore(),
    );
  }

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    unawaited(_run());
  }

  /// Theo dõi trạng thái và vị trí giao của một đơn; được giữ lại sau khi kết nối lại.
  void follow(String orderId) {
    if (_followed.add(orderId)) _sendIfReady('FOLLOW', orderId);
  }

  void unfollow(String orderId) {
    if (_followed.remove(orderId)) _sendIfReady('UNFOLLOW', orderId);
  }

  void _sendIfReady(String type, String orderId) {
    if (_isReady) {
      _connection?.send(jsonEncode({'type': type, 'orderId': orderId}));
    }
  }

  Future<void> _run() async {
    var failures = 0;
    while (_isRunning) {
      failures = await _session() ? 0 : failures + 1;
      if (!_isRunning) return;
      try {
        await _onLost();
      } catch (_) {
        // Vẫn mất mạng: chờ rồi thử lại.
      }
      if (!_isRunning) return;
      await _wait(Duration(seconds: min(1 << min(failures, 4), 10)));
    }
  }

  /// Giữ một kết nối đến khi nó kết thúc; trả về true nếu đã xác thực được.
  Future<bool> _session() async {
    final token = _token();
    if (token == null) return false;
    var wasReady = false;
    var isOpen = true;
    final connection = _connect(_url);
    _connection = connection;
    final subscription = connection.stream.listen(
      (data) {
        _restartTimer(_silence);
        final message = jsonDecode(data as String) as Map<String, dynamic>;
        if (message['type'] == 'READY') {
          wasReady = _isReady = true;
          for (final orderId in _followed) {
            _sendIfReady('FOLLOW', orderId);
          }
        }
        if (message['type'] != 'PING') _messages.add(message);
      },
      onError: (_) => _finishWaiting(),
      onDone: _finishWaiting,
    );
    connection.ready.then(
      (_) {
        if (!isOpen) return;
        connection.send(jsonEncode({'type': 'AUTH', 'token': token}));
      },
      onError: (_) => _finishWaiting(),
    );
    await _wait(_connectTimeout);
    isOpen = false;
    _isReady = false;
    _connection = null;
    unawaited(subscription.cancel());
    connection.close();
    return wasReady;
  }

  /// Chờ đến khi hết [duration], hoặc [_finishWaiting] được gọi trước.
  Future<void> _wait(Duration duration) {
    final waiting = _waiting = Completer<void>();
    if (_isRunning) {
      _restartTimer(duration);
    } else {
      waiting.complete();
    }
    return waiting.future;
  }

  void _restartTimer(Duration duration) {
    _timer?.cancel();
    _timer = Timer(duration, _finishWaiting);
  }

  void _finishWaiting() {
    _timer?.cancel();
    final waiting = _waiting;
    if (waiting != null && !waiting.isCompleted) waiting.complete();
  }

  void dispose() {
    _isRunning = false;
    _finishWaiting();
    _messages.close();
  }
}
