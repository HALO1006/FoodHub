import 'package:dio/dio.dart';

import '../../storage/session_store.dart';
import '../api_client.dart';

/// Gắn access token vào request; khi gặp 401 thì làm mới token và gửi lại một lần.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this._store, required this._plainDio});

  final SessionStore _store;

  /// Không gắn interceptor này, để việc làm mới token không lặp vô hạn.
  final Dio _plainDio;

  Future<bool>? _refreshing;

  static bool _isPublic(String path) =>
      path.startsWith('/auth/') && path != '/auth/logout';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final session = _store.current;
    if (session != null && !_isPublic(options.path)) {
      options.headers['Authorization'] = 'Bearer ${session.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final sent = options.headers['Authorization'];
    if (err.response?.statusCode != 401 || sent == null) {
      return handler.next(err);
    }
    // Request khác có thể đã làm mới token trong lúc chờ.
    final alreadyRenewed =
        _store.current != null &&
        sent != 'Bearer ${_store.current!.accessToken}';
    if (!alreadyRenewed && !await _refreshOnce()) return handler.next(err);

    final renewed = _store.current;
    if (renewed == null) return handler.next(err);
    options.headers['Authorization'] = 'Bearer ${renewed.accessToken}';
    try {
      handler.resolve(await _plainDio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Refresh token chỉ dùng được một lần, nên các request song song dùng chung một lần làm mới.
  Future<bool> _refreshOnce() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<bool> _refresh() async {
    final before = _store.current;
    if (before == null) return false;
    try {
      final response = await _plainDio.post<dynamic>(
        '/auth/refresh',
        data: {'refreshToken': before.refreshToken},
      );
      // Người dùng đã đăng xuất hoặc đổi tài khoản trong lúc chờ.
      if (_store.current?.refreshToken != before.refreshToken) return false;
      await _store.save(AuthSession.fromJson(response.data['data']));
      return true;
    } on DioException catch (e) {
      final rejected = ApiClient.toApiException(e).isSessionRejected;
      if (rejected && _store.current?.refreshToken == before.refreshToken) {
        await _store.clear();
      }
      return false;
    }
  }
}
