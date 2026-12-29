import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/app/app.dart';

import 'support/fake_backend.dart';

void main() {
  testWidgets('a guest lands on the welcome page', (tester) async {
    final backend = FakeBackend((_) => okReply(null));
    await tester.pumpWidget(FoodHubApp(authController: backend.auth));
    await tester.pumpAndSettle();
    expect(find.text('Tạo tài khoản mới'), findsOneWidget);
    expect(find.text('Tiếp tục với Google'), findsOneWidget);
    expect(backend.requests, isEmpty);
  });

  testWidgets('a saved session opens the home of its role', (tester) async {
    final backend = FakeBackend(
      (request) => switch (request.path) {
        '/shipper-profile' => okReply({'status': 'APPROVED'}),
        '/shipper/me/dashboard' => okReply({
          'accepting': true,
          'active': <Object>[],
          'completedToday': 0,
          'earnedToday': 0,
        }),
        _ => okReply({
          ...userJson,
          'roles': ['SHIPPER'],
        }),
      },
      stored: jsonEncode(sessionJson(1)),
    );
    await tester.pumpWidget(FoodHubApp(authController: backend.auth));
    await tester.pumpAndSettle();
    expect(find.text('FoodHub Tài xế'), findsOneWidget);
    expect(find.widgetWithText(NavigationBar, 'Thu nhập'), findsOneWidget);
  });

  testWidgets('a customer can open the shipper sign-up', (tester) async {
    final backend = FakeBackend(
      (_) => okReply(userJson),
      stored: jsonEncode(sessionJson(1)),
    );
    await tester.pumpWidget(FoodHubApp(authController: backend.auth));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tài khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng ký làm Shipper'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng ký ngay'), findsOneWidget);
  });

  testWidgets('a rejected saved session opens the welcome page', (
    tester,
  ) async {
    final backend = FakeBackend(
      (_) => errorReply(401, 'UNAUTHORIZED', 'x'),
      stored: jsonEncode(sessionJson(1)),
    );
    await tester.pumpWidget(FoodHubApp(authController: backend.auth));
    await tester.pumpAndSettle();
    expect(find.text('Tạo tài khoản mới'), findsOneWidget);
    expect(backend.storage.value, isNull);
  });

  testWidgets('a session ended by the server returns to login with a notice', (
    tester,
  ) async {
    var rejected = false;
    final backend = FakeBackend(
      (_) =>
          rejected ? errorReply(401, 'UNAUTHORIZED', 'x') : okReply(userJson),
      stored: jsonEncode(sessionJson(1)),
    );
    await tester.pumpWidget(FoodHubApp(authController: backend.auth));
    await tester.pumpAndSettle();
    expect(find.text('Trang chủ'), findsOneWidget);

    rejected = true;
    await tester.runAsync(
      () => expectLater(backend.api.get('/cart'), throwsA(anything)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Phiên đăng nhập đã hết hạn'), findsOneWidget);
    expect(find.text('Chào mừng trở lại!'), findsOneWidget);
    // Không quay lại được trang cần đăng nhập.
    expect(find.byTooltip('Quay lại'), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Chào mừng trở lại!'), findsOneWidget);
  });

  testWidgets('logging out from the account tab returns to login', (
    tester,
  ) async {
    final backend = FakeBackend(
      (_) => okReply(userJson),
      stored: jsonEncode(sessionJson(1)),
    );
    await tester.pumpWidget(FoodHubApp(authController: backend.auth));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('a@test.vn'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Đăng xuất'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.text('Chào mừng trở lại!'), findsOneWidget);
    expect(backend.storage.value, isNull);
    // Back từ màn đăng nhập về màn chào mừng, không quay lại app.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Tạo tài khoản mới'), findsOneWidget);
    expect(backend.requests.last.path, '/auth/logout');
    expect(backend.requests.last.data, {'refreshToken': 'refresh1'});
    expect(backend.google.signOuts, 1);
  });
}
