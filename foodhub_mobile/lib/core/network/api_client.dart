import 'package:dio/dio.dart';

import '../exceptions/api_exception.dart';

/// Gọi API FoodHub: lấy phần `data` của response và đổi lỗi thành [ApiException].
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  static Dio createDio(String baseUrl) => Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );

  /// Tham số null trong [query] được bỏ qua.
  Future<dynamic> get(String path, {Map<String, Object?> query = const {}}) =>
      _send(
        () => _dio.get<dynamic>(
          path,
          queryParameters: {
            for (final MapEntry(:key, :value) in query.entries) key: ?value,
          },
        ),
      );

  Future<dynamic> put(String path, {Object? body}) =>
      _send(() => _dio.put<dynamic>(path, data: body));

  Future<dynamic> post(String path, {Object? body}) =>
      _send(() => _dio.post<dynamic>(path, data: body));

  Future<dynamic> patch(String path, {Object? body}) =>
      _send(() => _dio.patch<dynamic>(path, data: body));

  Future<dynamic> delete(String path) =>
      _send(() => _dio.delete<dynamic>(path));

  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final body = (await request()).data;
      return body is Map ? body['data'] : null;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  static ApiException toApiException(DioException e) {
    final response = e.response;
    if (response == null) {
      return const ApiException(
        code: ApiException.networkCode,
        message:
            'Không kết nối được máy chủ. Vui lòng kiểm tra mạng và thử lại.',
      );
    }
    final body = response.data;
    if (body is! Map) {
      return ApiException(
        code: 'UNKNOWN',
        message: 'Máy chủ gặp sự cố, vui lòng thử lại sau.',
        statusCode: response.statusCode,
      );
    }
    final details = body['data'];
    return ApiException(
      code: body['errorCode']?.toString() ?? 'UNKNOWN',
      message: body['message']?.toString() ?? 'Đã có lỗi xảy ra.',
      statusCode: response.statusCode,
      fieldErrors: details is Map
          ? details.map((key, value) => MapEntry('$key', '$value'))
          : const {},
    );
  }
}
