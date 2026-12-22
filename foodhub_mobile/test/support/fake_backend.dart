import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:foodhub_mobile/core/network/api_client.dart';
import 'package:foodhub_mobile/core/network/interceptors/auth_interceptor.dart';
import 'package:foodhub_mobile/core/storage/session_store.dart';
import 'package:foodhub_mobile/features/auth/data/github_auth.dart';
import 'package:foodhub_mobile/features/auth/data/google_auth.dart';
import 'package:foodhub_mobile/features/auth/data/repositories/auth_repository.dart';
import 'package:foodhub_mobile/features/auth/presentation/state/auth_controller.dart';

class MemoryStorage implements SecretStorage {
  MemoryStorage([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> delete() async => value = null;
}

/// Google giả: [idToken] null nghĩa là người dùng hủy, [error] mô phỏng lỗi cấu hình.
class FakeGoogleAuth implements GoogleAuth {
  String? idToken = 'google-id-token';
  GoogleAuthException? error;
  int signOuts = 0;

  @override
  Future<String?> requestIdToken() async {
    if (error != null) throw error!;
    return idToken;
  }

  @override
  Future<void> signOut() async => signOuts++;
}

/// GitHub giả: [authorization] null nghĩa là người dùng hủy.
class FakeGithubAuth implements GithubAuth {
  GithubAuthorization? authorization = (
    code: 'github-code',
    codeVerifier: 'verifier',
  );
  GithubAuthException? error;

  @override
  Future<GithubAuthorization?> requestCode() async {
    if (error != null) throw error!;
    return authorization;
  }
}

typedef Reply = (int status, Object? body);

/// Máy chủ giả: [handler] trả lời từng request, [offline] mô phỏng mất mạng.
class FakeBackend implements HttpClientAdapter {
  FakeBackend(this.handler, {String? stored}) : storage = MemoryStorage(stored);

  Reply Function(RequestOptions request) handler;
  bool offline = false;
  final MemoryStorage storage;
  final List<RequestOptions> requests = [];

  late final SessionStore store = SessionStore(storage);
  late final ApiClient api = () {
    final dio = ApiClient.createDio('http://test')..httpClientAdapter = this;
    final plain = ApiClient.createDio('http://test')..httpClientAdapter = this;
    dio.interceptors.add(AuthInterceptor(store: store, plainDio: plain));
    return ApiClient(dio);
  }();
  final FakeGoogleAuth google = FakeGoogleAuth();
  final FakeGithubAuth github = FakeGithubAuth();
  late final AuthController auth = AuthController(
    store: store,
    repository: AuthRepository(api),
    googleAuth: google,
    githubAuth: github,
  );

  int count(String path) => requests.where((r) => r.path == path).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final (status, body) = handler(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const Map<String, dynamic> userJson = {
  'id': 'u1',
  'email': 'a@test.vn',
  'fullName': 'Nguyễn Văn A',
  'phone': '0901234567',
  'roles': ['CUSTOMER'],
};

Map<String, dynamic> sessionJson(
  int n, [
  List<String> roles = const ['CUSTOMER'],
]) => {
  'accessToken': 'access$n',
  'refreshToken': 'refresh$n',
  'user': {...userJson, 'roles': roles},
};

Reply okReply(Object? data, [int status = 200]) =>
    (status, {'success': true, 'message': 'Thành công', 'data': data});

Reply errorReply(int status, String code, String message, [Object? data]) => (
  status,
  {'success': false, 'errorCode': code, 'message': message, 'data': ?data},
);
