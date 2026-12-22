import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/app/app.dart';
import 'package:foodhub_mobile/app/router.dart';
import 'package:foodhub_mobile/app/theme.dart';
import 'package:foodhub_mobile/features/auth/data/github_auth.dart';
import 'package:foodhub_mobile/features/auth/data/google_auth.dart';
import 'package:foodhub_mobile/features/auth/data/models/password_reset.dart';
import 'package:foodhub_mobile/features/auth/presentation/pages/reset_password_page.dart';
import 'package:foodhub_mobile/features/auth/presentation/pages/verify_code_page.dart';
import 'package:foodhub_mobile/features/auth/presentation/state/auth_scope.dart';

import '../../support/fake_backend.dart';

void setScreen(WidgetTester tester, [Size size = const Size(390, 1300)]) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// Mở app khi chưa đăng nhập (trang chào mừng); [toLogin] đi tiếp đến trang đăng nhập.
Future<FakeBackend> startApp(
  WidgetTester tester,
  Reply Function(RequestOptions request) handler, {
  bool toLogin = true,
}) async {
  setScreen(tester);
  final backend = FakeBackend(handler);
  await tester.pumpWidget(FoodHubApp(authController: backend.auth));
  await tester.pumpAndSettle();
  if (toLogin) await tapButton(tester, 'Đăng nhập');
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
  'A@Test.vn',
  'secret123',
  'secret123',
];

void main() {
  group('login', () {
    testWidgets('validates before calling the server', (tester) async {
      final backend = await startApp(tester, (_) => okReply(null));
      await fill(tester, ['abc', '']);
      await tapButton(tester, 'Đăng nhập');
      expect(
        find.text('Email hoặc số điện thoại không hợp lệ'),
        findsOneWidget,
      );
      expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('logs in with a phone number and opens the customer home', (
      tester,
    ) async {
      final backend = await startApp(tester, (_) => okReply(sessionJson(1)));
      await fill(tester, [' +84 901 234 567 ', 'secret']);
      await tapButton(tester, 'Đăng nhập');
      expect(find.text('Xin chào, Nguyễn Văn A'), findsWidgets);
      expect(find.text('Yêu thích'), findsOneWidget);
      expect(backend.requests.single.data, {
        'identifier': '0901234567',
        'password': 'secret',
      });
      expect(backend.storage.value, contains('refresh1'));
    });

    for (final (role, title) in [
      ('RESTAURANT', 'FoodHub Nhà hàng'),
      ('SHIPPER', 'FoodHub Tài xế'),
      ('ADMIN', 'FoodHub Quản trị'),
    ]) {
      testWidgets('opens the $role home', (tester) async {
        await startApp(tester, (_) => okReply(sessionJson(1, [role])));
        await fill(tester, ['a@test.vn', 'secret']);
        await tapButton(tester, 'Đăng nhập');
        expect(find.text(title), findsOneWidget);
      });
    }

    testWidgets('shows wrong credentials', (tester) async {
      final backend = await startApp(
        tester,
        (_) => errorReply(401, 'INVALID_CREDENTIALS', 'x'),
      );
      await fill(tester, ['a@test.vn', 'wrong']);
      await tapButton(tester, 'Đăng nhập');
      expect(
        find.text('Email/số điện thoại hoặc mật khẩu không đúng.'),
        findsOneWidget,
      );
      expect(backend.count('/auth/refresh'), 0);
    });

    testWidgets('shows a locked account', (tester) async {
      await startApp(
        tester,
        (_) => errorReply(
          403,
          'ACCOUNT_LOCKED',
          'Tài khoản đã bị khóa. Vui lòng liên hệ CSKH để được hỗ trợ',
        ),
      );
      await fill(tester, ['a@test.vn', 'secret']);
      await tapButton(tester, 'Đăng nhập');
      expect(find.textContaining('Tài khoản đã bị khóa'), findsOneWidget);
    });

    testWidgets('shows a connection error and can retry', (tester) async {
      final backend = await startApp(tester, (_) => okReply(sessionJson(1)));
      backend.offline = true;
      await fill(tester, ['a@test.vn', 'secret']);
      await tapButton(tester, 'Đăng nhập');
      expect(find.textContaining('Không kết nối được máy chủ'), findsOneWidget);
      backend.offline = false;
      await tapButton(tester, 'Đăng nhập');
      expect(find.text('Xin chào, Nguyễn Văn A'), findsWidgets);
    });

    testWidgets('does not open a page of another role', (tester) async {
      await startApp(tester, (_) => okReply(sessionJson(1)));
      await fill(tester, ['a@test.vn', 'secret']);
      await tapButton(tester, 'Đăng nhập');
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pushNamed(AppRouter.adminHome);
      await tester.pumpAndSettle();
      expect(find.text('Bạn không có quyền truy cập'), findsOneWidget);
      expect(find.text('FoodHub Quản trị'), findsNothing);
      await tapButton(tester, 'Về trang của tôi');
      expect(find.text('Yêu thích'), findsOneWidget);
    });
  });

  group('google', () {
    testWidgets('sends the ID token and opens the home', (tester) async {
      final backend = await startApp(tester, (_) => okReply(sessionJson(1)));
      await tapText(tester, 'Tiếp tục với Google');
      expect(backend.requests.single.path, '/auth/google');
      expect(backend.requests.single.data, {'idToken': 'google-id-token'});
      expect(find.text('Yêu thích'), findsOneWidget);
    });

    testWidgets('works from the welcome page too', (tester) async {
      final backend = await startApp(
        tester,
        (_) => okReply(sessionJson(1, ['SHIPPER'])),
        toLogin: false,
      );
      await tapText(tester, 'Tiếp tục với Google');
      expect(backend.count('/auth/google'), 1);
      expect(find.text('FoodHub Tài xế'), findsOneWidget);
    });

    testWidgets('does nothing when the user cancels', (tester) async {
      final backend = await startApp(tester, (_) => okReply(sessionJson(1)));
      backend.google.idToken = null;
      await tapText(tester, 'Tiếp tục với Google');
      expect(backend.requests, isEmpty);
      expect(find.text('Chào mừng trở lại!'), findsOneWidget);
    });

    testWidgets('shows a configuration problem', (tester) async {
      final backend = await startApp(tester, (_) => okReply(null));
      backend.google.error = const GoogleAuthException('Chưa cấu hình Google');
      await tapText(tester, 'Tiếp tục với Google');
      expect(find.text('Chưa cấu hình Google'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('shows a rejection and forgets the Google account', (
      tester,
    ) async {
      final backend = await startApp(
        tester,
        (_) => errorReply(
          401,
          'GOOGLE_TOKEN_INVALID',
          'Phiên đăng nhập Google không hợp lệ',
        ),
      );
      await tapText(tester, 'Tiếp tục với Google');
      expect(find.text('Phiên đăng nhập Google không hợp lệ'), findsOneWidget);
      expect(backend.google.signOuts, 1);
      expect(backend.storage.value, isNull);
    });
  });

  group('github', () {
    testWidgets('sends the code and opens the home', (tester) async {
      final backend = await startApp(tester, (_) => okReply(sessionJson(1)));
      await tapText(tester, 'Tiếp tục với GitHub');
      expect(backend.requests.single.path, '/auth/github');
      expect(backend.requests.single.data, {
        'code': 'github-code',
        'codeVerifier': 'verifier',
      });
      expect(find.text('Yêu thích'), findsOneWidget);
    });

    testWidgets('does nothing when the user cancels', (tester) async {
      final backend = await startApp(tester, (_) => okReply(sessionJson(1)));
      backend.github.authorization = null;
      await tapText(tester, 'Tiếp tục với GitHub');
      expect(backend.requests, isEmpty);
      expect(find.text('Chào mừng trở lại!'), findsOneWidget);
    });

    testWidgets('shows a configuration problem', (tester) async {
      final backend = await startApp(tester, (_) => okReply(null));
      backend.github.error = const GithubAuthException('Chưa cấu hình GitHub');
      await tapText(tester, 'Tiếp tục với GitHub');
      expect(find.text('Chưa cấu hình GitHub'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });
  });

  group('legal pages', () {
    testWidgets('open from the welcome page', (tester) async {
      await startApp(tester, (_) => okReply(null), toLogin: false);
      await tester.tapOnText(find.textRange.ofSubstring('Chính sách bảo mật'));
      await tester.pumpAndSettle();
      expect(find.text('1. Thông tin được thu thập'), findsOneWidget);
    });

    testWidgets('open from the form and keep what was typed', (tester) async {
      await startApp(tester, (_) => okReply(null));
      await tapText(tester, 'Đăng ký ngay');
      await fill(tester, validRegistration);
      final terms = find.textRange.ofSubstring('Điều khoản dịch vụ');
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tapOnText(terms);
      await tester.pumpAndSettle();
      expect(find.text('1. Phạm vi'), findsOneWidget);

      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      expect(find.text('A@Test.vn'), findsOneWidget);
    });
  });

  group('register', () {
    testWidgets('checks every field', (tester) async {
      final backend = await startApp(tester, (_) => okReply(null));
      await tapText(tester, 'Đăng ký ngay');
      await fill(tester, ['', '123', '', 'abcdefgh', '12345678']);
      await tapButton(tester, 'Đăng ký ngay');
      expect(find.text('Vui lòng nhập họ và tên'), findsOneWidget);
      expect(find.text('Số điện thoại không hợp lệ'), findsOneWidget);
      expect(find.text('Vui lòng nhập email'), findsOneWidget);
      expect(find.text('Mật khẩu phải có cả chữ và số'), findsOneWidget);
      expect(find.text('Mật khẩu nhập lại không khớp'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('shows the password strength', (tester) async {
      await startApp(tester, (_) => okReply(null));
      await tapText(tester, 'Đăng ký ngay');
      expect(find.text('Độ mạnh mật khẩu'), findsNothing);
      await tester.enterText(find.byType(TextFormField).at(3), 'abc');
      await tester.pump();
      expect(find.text('Yếu'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(3), 'Secret123!abc');
      await tester.pump();
      expect(find.text('Rất mạnh'), findsOneWidget);
    });

    testWidgets('creates the account, then asks to log in', (tester) async {
      final backend = await startApp(
        tester,
        (_) => okReply(sessionJson(1), 201),
      );
      await tapText(tester, 'Đăng ký ngay');
      await fill(tester, validRegistration);
      await tapButton(tester, 'Đăng ký ngay');
      expect(backend.requests.single.data, {
        'fullName': 'Nguyễn Văn A',
        'phone': '0901234567',
        'email': 'a@test.vn',
        'password': 'secret123',
      });
      expect(find.textContaining('Đăng ký thành công'), findsOneWidget);
      expect(find.text('Chào mừng trở lại!'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'a@test.vn'), findsOneWidget);
      expect(backend.storage.value, isNull);
      // Quay lại thì về trang chào mừng, không về trang đăng ký.
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      expect(find.text('Tạo tài khoản mới'), findsOneWidget);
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
          'password': 'Mật khẩu phải có từ 8 đến 100 ký tự',
        }),
      );
      await tapText(tester, 'Đăng ký ngay');
      await fill(tester, validRegistration);
      await tapButton(tester, 'Đăng ký ngay');
      expect(find.text('Mật khẩu phải có từ 8 đến 100 ký tự'), findsOneWidget);
    });
  });

  group('forgot password', () {
    Reply recovery(RequestOptions r) => switch (r.path) {
      '/auth/forgot-password' => okReply({
        'message': 'Đã gửi',
        'codeValidSeconds': 600,
        'resendAfterSeconds': 60,
        'devCode': '123456',
      }),
      '/auth/verify-reset-code' when r.data['code'] == '123456' => okReply({
        'resetToken': 'reset-token',
        'expiresInSeconds': 900,
      }),
      '/auth/verify-reset-code' => errorReply(
        400,
        'RESET_CODE_INVALID',
        'Mã xác thực không đúng. Bạn còn 4 lần thử',
      ),
      '/auth/reset-password' => okReply(null),
      _ => errorReply(404, 'ENDPOINT_NOT_FOUND', 'x'),
    };

    testWidgets('goes from the code to a new password, then to login', (
      tester,
    ) async {
      final backend = await startApp(tester, recovery);
      await tapText(tester, 'Quên mật khẩu?');
      await tester.enterText(find.byType(TextFormField), ' A@Test.vn ');
      await tapButton(tester, 'Gửi mã xác thực');
      expect(backend.requests.last.data, {'identifier': 'a@test.vn'});
      expect(find.text('Xác thực mã OTP'), findsWidgets);
      expect(find.text('Chế độ phát triển: mã là 123456'), findsOneWidget);
      expect(find.text('Gửi lại mã sau 01:00'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '000000');
      await tester.pumpAndSettle();
      expect(find.textContaining('còn 4 lần thử'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pumpAndSettle();
      expect(backend.requests.last.data, {
        'identifier': 'a@test.vn',
        'code': '123456',
      });
      expect(find.text('Tạo mật khẩu mới'), findsOneWidget);

      await fill(tester, ['abcdefgh', 'abcdefgh']);
      await tapButton(tester, 'Cập nhật mật khẩu');
      expect(find.text('Mật khẩu phải có cả chữ và số'), findsOneWidget);
      await fill(tester, ['newpass123', 'newpass12']);
      await tapButton(tester, 'Cập nhật mật khẩu');
      expect(find.text('Mật khẩu nhập lại không khớp'), findsOneWidget);
      expect(backend.count('/auth/reset-password'), 0);

      await fill(tester, ['newpass123', 'newpass123']);
      await tapButton(tester, 'Cập nhật mật khẩu');
      expect(backend.requests.last.data, {
        'token': 'reset-token',
        'newPassword': 'newpass123',
      });
      expect(
        find.textContaining('Đặt lại mật khẩu thành công'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextFormField, 'a@test.vn'), findsOneWidget);
    });

    testWidgets('can send a new code after the countdown', (tester) async {
      final backend = await startApp(tester, recovery);
      await tapText(tester, 'Quên mật khẩu?');
      await tapText(tester, 'Số điện thoại');
      await tester.enterText(find.byType(TextFormField), '0901 234 567');
      await tapButton(tester, 'Gửi mã xác thực');
      expect(backend.requests.last.data, {'identifier': '0901234567'});
      expect(find.text('Gửi lại mã'), findsNothing);

      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
      await tapText(tester, 'Gửi lại mã');
      expect(backend.count('/auth/forgot-password'), 2);
      expect(find.textContaining('Đã gửi mã mới'), findsOneWidget);
      expect(find.text('Gửi lại mã sau 01:00'), findsOneWidget);
    });

    testWidgets('validates the account before sending', (tester) async {
      final backend = await startApp(tester, recovery);
      await tapText(tester, 'Quên mật khẩu?');
      await tapButton(tester, 'Gửi mã xác thực');
      expect(find.text('Vui lòng nhập email'), findsOneWidget);
      await tapText(tester, 'Quay lại Đăng nhập');
      expect(find.text('Chào mừng trở lại!'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });
  });

  group('fits a small phone', () {
    const request = ResetCodeRequest(
      message: '',
      codeValidSeconds: 600,
      resendAfterSeconds: 60,
    );
    final pages = <String, Widget Function()>{
      'verify code': () => const VerifyCodePage(
        args: VerifyCodeArgs(identifier: 'a@test.vn', request: request),
      ),
      'reset password': () => const ResetPasswordPage(
        args: ResetPasswordArgs(identifier: 'a@test.vn', token: 't'),
      ),
    };
    for (final route in [
      AppRouter.welcome,
      AppRouter.login,
      AppRouter.register,
      AppRouter.forgotPassword,
    ]) {
      pages[route] = () => Builder(
        builder: (context) => Navigator(
          onGenerateRoute: (_) =>
              AppRouter.onGenerateRoute(RouteSettings(name: route)),
        ),
      );
    }
    for (final MapEntry(key: name, value: page) in pages.entries) {
      testWidgets(name, (tester) async {
        setScreen(tester, const Size(320, 568));
        await tester.pumpWidget(
          AuthScope(
            controller: FakeBackend((_) => okReply(null)).auth,
            child: MaterialApp(theme: AppTheme.lightTheme, home: page()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
