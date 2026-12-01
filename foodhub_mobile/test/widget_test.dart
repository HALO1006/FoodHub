import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:foodhub_mobile/app/app.dart';

import 'support/fake_backend.dart';

void main() {
  testWidgets('a guest lands on login, with home behind it', (tester) async {
    final backend = FakeBackend((_) => okReply(null));
    await tester.pumpWidget(FoodHubApp(authController: backend.auth));
    await tester.pumpAndSettle();
    expect(find.text('Chào mừng trở lại!'), findsOneWidget);

    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('FoodHub Mobile'), findsOneWidget);
  });

  testWidgets('a saved session opens home directly', (tester) async {
    final backend = FakeBackend(
      (_) => okReply(userJson),
      stored: jsonEncode(sessionJson(1)),
    );
    await tester.pumpWidget(FoodHubApp(authController: backend.auth));
    await tester.pumpAndSettle();
    expect(find.text('Xin chào, Nguyễn Văn A'), findsOneWidget);
  });
}
