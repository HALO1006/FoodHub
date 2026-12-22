import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:foodhub_mobile/features/auth/data/github_auth.dart';

/// Đăng nhập với trình duyệt giả; [answer] nhận địa chỉ GitHub và trả về địa chỉ gọi lại app.
Future<GithubAuthorization?> login(
  String Function(Uri url) answer, {
  String clientId = 'client',
}) => GithubOAuth(
  clientId: clientId,
  browser: (url, scheme) async {
    expect(scheme, 'foodhub');
    return answer(Uri.parse(url));
  },
).requestCode();

String callback(Map<String, String> query) =>
    Uri.parse(GithubOAuth.redirectUri).replace(queryParameters: query)
        .toString();

void main() {
  test('asks GitHub with PKCE and returns the code', () async {
    late Map<String, String> asked;
    final result = await login((url) {
      asked = url.queryParameters;
      expect(url.host, 'github.com');
      return callback({'code': 'c1', 'state': asked['state']!});
    });
    expect(asked['client_id'], 'client');
    expect(asked['redirect_uri'], 'foodhub://oauth/github');
    expect(asked['code_challenge_method'], 'S256');
    expect(result!.code, 'c1');
    expect(result.codeVerifier, hasLength(43));
    expect(
      asked['code_challenge'],
      base64Url
          .encode(sha256.convert(ascii.encode(result.codeVerifier)).bytes)
          .replaceAll('=', ''),
    );
  });

  test('refuses an answer with another state', () {
    expect(
      login((_) => callback({'code': 'c1', 'state': 'other'})),
      throwsA(isA<GithubAuthException>()),
    );
  });

  test('is null when the user cancels or denies access', () async {
    expect(
      await login((_) => throw PlatformException(code: 'CANCELED')),
      isNull,
    );
    expect(await login((_) => callback({'error': 'access_denied'})), isNull);
  });

  test('reports a missing client ID and a wrong OAuth App', () {
    expect(
      login((_) => '', clientId: ''),
      throwsA(isA<GithubAuthException>()),
    );
    expect(
      login((_) => callback({'error': 'redirect_uri_mismatch'})),
      throwsA(isA<GithubAuthException>()),
    );
  });
}
