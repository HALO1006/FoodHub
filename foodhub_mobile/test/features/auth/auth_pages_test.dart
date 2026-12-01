import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/app/app.dart';
import 'package:foodhub_mobile/app/router.dart';
import 'package:foodhub_mobile/app/theme.dart';
import 'package:foodhub_mobile/features/auth/presentation/state/auth_scope.dart';

import '../../support/fake_backend.dart';

void setScreen(WidgetTester tester, [Size size = const Size(390, 1100)]) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Future<FakeBackend> startApp(
  WidgetTester tester,
  Reply Function(dynamic request) handler,
) async {
  setScreen(tester);
  final backend = FakeBackend(handler);
  await tester.pumpWidget(FoodHubApp(authController: backend.auth));
  await tester.pumpAndSettle();
  return backend;
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester, List<String> values) async {
  for (final (i, value) in values.indexed) {
    await tester.enterText(find.byType(TextFormField).at(i), value);
  }
}

const validRegistration = [
  ' Nguyễn Văn A ',
  '+84 901 234 567',
  'a@test.vn',
  '12345678',
  '12345678',
];

void main() {
  group('login', () {
    testWidgets('validates before calling the server', (tester) async {
      final backend = await startApp(tester, (_) => okReply(null));
      await fill(tester, ['abc', '']);
      await tapButton(tester, 'Đăng nhập');
      expect(find.text('Email không đúng định dạng'), findsOneWidget);
      expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('opens home, then logs out', (tester) async {
      final backend = await startApp(tester, (r) => okReply(sessionJson(1)));
      await fill(tester, [' a@test.vn ', 'secret']);
      await tapButton(tester, 'Đăng nhập');
      expect(find.text('Xin chào, Nguyễn Văn A'), findsOneWidget);
      expect(backend.requests.single.data, {
        'email': 'a@test.vn',
        'password': 'secret',
      });
      expect(backend.storage.value, contains('refresh1'));

      await tester.tap(find.byTooltip('Đăng xuất'));
      await tester.pumpAndSettle();
      expect(find.text('FoodHub Mobile'), findsOneWidget);
      expect(backend.storage.value, isNull);
      expect(backend.requests.last.data, {'refreshToken': 'refresh1'});
    });

    testWidgets('shows wrong credentials', (tester) async {
      final backend = await startApp(
        tester,
        (_) => errorReply(401, 'UNAUTHORIZED', 'x'),
      );
      await fill(tester, ['a@test.vn', 'wrong']);
      await tapButton(tester, 'Đăng nhập');
      expect(
        find.textContaining('Email hoặc mật khẩu không đúng'),
        findsOneWidget,
      );
      expect(backend.count('/auth/refresh'), 0);
    });

    testWidgets('shows a connection error and can retry', (tester) async {
      final backend = await startApp(tester, (_) => okReply(sessionJson(1)));
      backend.offline = true;
      await fill(tester, ['a@test.vn', 'secret']);
      await tapButton(tester, 'Đăng nhập');
      expect(find.textContaining('Không kết nối được máy chủ'), findsOneWidget);
      backend.offline = false;
      await tapButton(tester, 'Đăng nhập');
      expect(find.text('Xin chào, Nguyễn Văn A'), findsOneWidget);
    });
  });

  group('register', () {
    testWidgets('checks every field', (tester) async {
      final backend = await startApp(tester, (_) => okReply(null));
      await tapText(tester, 'Đăng ký ngay');
      await fill(tester, ['', '123', '', '1234567', '12345678']);
      await tapButton(tester, 'Đăng ký ngay');
      expect(find.text('Vui lòng nhập họ và tên'), findsOneWidget);
      expect(find.text('Số điện thoại không hợp lệ'), findsOneWidget);
      expect(find.text('Vui lòng nhập email'), findsOneWidget);
      expect(find.text('Mật khẩu phải có ít nhất 8 ký tự'), findsOneWidget);
      expect(find.text('Mật khẩu nhập lại không khớp'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('creates the account and logs in', (tester) async {
      final backend = await startApp(
        tester,
        (_) => okReply(sessionJson(1), 201),
      );
      await tapText(tester, 'Đăng ký ngay');
      await fill(tester, validRegistration);
      await tapButton(tester, 'Đăng ký ngay');
      expect(find.text('Xin chào, Nguyễn Văn A'), findsOneWidget);
      expect(backend.requests.single.data, {
        'fullName': 'Nguyễn Văn A',
        'phone': '0901234567',
        'email': 'a@test.vn',
        'password': '12345678',
      });
    });

    testWidgets('requires accepting the terms', (tester) async {
      final backend = await startApp(tester, (_) => okReply(null));
      await tapText(tester, 'Đăng ký ngay');
      await fill(tester, validRegistration);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tapButton(tester, 'Đăng ký ngay');
      expect(find.textContaining('Bạn cần đồng ý'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('shows a taken email under its field until edited', (
      tester,
    ) async {
      await startApp(
        tester,
        (_) => errorReply(409, 'EMAIL_EXISTS', 'Email đã được đăng ký'),
      );
      await tapText(tester, 'Đăng ký ngay');
      await fill(tester, validRegistration);
      await tapButton(tester, 'Đăng ký ngay');
      expect(find.text('Email đã được đăng ký'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(2), 'b@test.vn');
      await tester.pumpAndSettle();
      expect(find.text('Email đã được đăng ký'), findsNothing);
    });

    testWidgets('shows server validation errors under fields', (tester) async {
      await startApp(
        tester,
        (_) => errorReply(400, 'VALIDATION_ERROR', 'Dữ liệu không hợp lệ', {
          'password': 'độ dài phải từ 6 đến 100',
        }),
      );
      await tapText(tester, 'Đăng ký ngay');
      await fill(tester, validRegistration);
      await tapButton(tester, 'Đăng ký ngay');
      expect(find.text('độ dài phải từ 6 đến 100'), findsOneWidget);
    });
  });

  testWidgets('pages link to each other', (tester) async {
    await startApp(tester, (_) => okReply(null));
    await tapText(tester, 'Đăng ký ngay');
    expect(find.text('Tạo tài khoản mới'), findsOneWidget);
    await tapText(tester, 'Đăng nhập ngay');
    await tapText(tester, 'Quên mật khẩu?');
    expect(find.text('Gửi mã xác thực OTP'), findsOneWidget);
    await tapText(tester, 'Email');
    await tapText(tester, 'Gửi hướng dẫn');
    expect(find.text('Vui lòng nhập email'), findsOneWidget);
    await tapText(tester, 'Quay lại Đăng nhập');
    expect(find.text('Chào mừng trở lại!'), findsOneWidget);
  });

  for (final route in [
    AppRouter.login,
    AppRouter.register,
    AppRouter.forgotPassword,
  ]) {
    testWidgets('$route fits a small phone', (tester) async {
      setScreen(tester, const Size(320, 568));
      await tester.pumpWidget(
        AuthScope(
          controller: FakeBackend((_) => okReply(null)).auth,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            initialRoute: route,
            onGenerateRoute: AppRouter.onGenerateRoute,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
