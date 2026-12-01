import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';

void main() {
  final stored = jsonEncode(sessionJson(1));
  final unauthorized = errorReply(401, 'UNAUTHORIZED', 'x');

  test('restore without a saved session calls nothing', () async {
    final backend = FakeBackend((_) => okReply(null));
    await backend.auth.restore();
    expect(backend.auth.isLoggedIn, isFalse);
    expect(backend.requests, isEmpty);
  });

  test(
    'restore renews an expired access token and stores the new pair',
    () async {
      final backend = FakeBackend((r) {
        if (r.path == '/auth/refresh') return okReply(sessionJson(2));
        return r.headers['Authorization'] == 'Bearer access2'
            ? okReply(userJson)
            : unauthorized;
      }, stored: stored);
      await backend.auth.restore();
      expect(backend.auth.user!.fullName, 'Nguyễn Văn A');
      expect(backend.storage.value, contains('refresh2'));
    },
  );

  test('parallel 401s share one refresh', () async {
    final backend = FakeBackend((r) {
      if (r.path == '/auth/refresh') return okReply(sessionJson(2));
      return r.headers['Authorization'] == 'Bearer access2'
          ? okReply(userJson)
          : unauthorized;
    }, stored: stored);
    await backend.store.load();
    await Future.wait([
      for (var i = 0; i < 5; i++) backend.api.get('/users/me'),
    ]);
    expect(backend.count('/auth/refresh'), 1);
  });

  test('a rejected refresh token ends the session', () async {
    final backend = FakeBackend((_) => unauthorized, stored: stored);
    await backend.auth.restore();
    expect(backend.auth.isLoggedIn, isFalse);
    expect(backend.storage.value, isNull);
    expect(backend.count('/auth/refresh'), 1);
  });

  test('being offline keeps the session', () async {
    final backend = FakeBackend((_) => okReply(null), stored: stored)
      ..offline = true;
    await backend.auth.restore();
    expect(backend.auth.isLoggedIn, isTrue);
    expect(backend.storage.value, stored);
  });

  test('a failing server during refresh keeps the saved session', () async {
    final backend = FakeBackend(
      (r) => r.path == '/auth/refresh'
          ? errorReply(500, 'INTERNAL_ERROR', 'x')
          : unauthorized,
      stored: stored,
    );
    await backend.store.load();
    await expectLater(backend.api.get('/cart'), throwsA(anything));
    expect(backend.auth.isLoggedIn, isTrue);
  });

  test('logout clears the device even when offline', () async {
    final backend = FakeBackend((_) => okReply(null), stored: stored);
    await backend.store.load();
    backend.offline = true;
    await backend.auth.logout();
    expect(backend.auth.isLoggedIn, isFalse);
    expect(backend.storage.value, isNull);
  });

  test('corrupted storage is discarded', () async {
    final backend = FakeBackend((_) => okReply(null), stored: 'not json');
    await backend.auth.restore();
    expect(backend.auth.isLoggedIn, isFalse);
    expect(backend.storage.value, isNull);
  });
}
