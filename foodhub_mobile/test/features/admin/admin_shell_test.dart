import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/app/app.dart';
import 'package:foodhub_mobile/features/admin/data/models/admin_order.dart';
import 'package:foodhub_mobile/features/admin/data/models/admin_report.dart';
import 'package:foodhub_mobile/features/admin/presentation/state/admin_section.dart';
import 'package:foodhub_mobile/shared/widgets/filters.dart';
import 'package:foodhub_mobile/features/admin/presentation/widgets/order_card.dart';

import '../../support/fake_backend.dart';
import 'admin_test_support.dart';

void main() {
  // Mục "Tài khoản" cần phiên đăng nhập nên được kiểm tra riêng ở dưới.
  final sections = AdminSection.values.where((s) => s != AdminSection.account);

  for (final size in const [Size(320, 640), phone, desktop]) {
    testWidgets('every section opens without overflow at ${size.width}', (
      tester,
    ) async {
      await pumpShell(tester, size: size);
      for (final section in sections) {
        if (size == desktop) {
          await tapOn(
            tester,
            find.descendant(
              of: find.byType(NavigationRail),
              matching: find.text(section.label),
            ),
          );
        } else {
          await openSection(tester, section.label);
        }
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.textContaining('đang được phát triển'), findsNothing);
        expect(tester.takeException(), isNull, reason: section.label);
      }
    });
  }

  testWidgets('an admin session opens the admin shell and can log out', (
    tester,
  ) async {
    final backend = FakeBackend(
      (_) => okReply({
        ...userJson,
        'roles': ['ADMIN'],
      }),
      stored: jsonEncode(sessionJson(1, ['ADMIN'])),
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = phone;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FoodHubApp(authController: backend.auth));
    await tester.pumpAndSettle();
    expect(find.text('FoodHub Quản trị'), findsOneWidget);
    await openSection(tester, 'Tài khoản');
    expect(find.text('a@test.vn'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsOneWidget);
  });

  testWidgets('a list shows loading, error with retry, empty and data', (
    tester,
  ) async {
    final repository = await pumpShell(tester);
    repository.failing = true;
    await openSection(tester, 'Khách hàng');
    expect(find.text('Không có kết nối mạng'), findsOneWidget);

    repository.failing = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Trần Minh Anh'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'không có ai');
    await tester.pump(SearchField.debounce);
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy khách hàng phù hợp'), findsOneWidget);
  });

  testWidgets('lists are paged and filters go back to the first page', (
    tester,
  ) async {
    await pumpShell(tester);
    await openSection(tester, 'Khách hàng');
    expect(find.text('1–10 / 28'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Trang sau'));
    expect(find.text('11–20 / 28'), findsOneWidget);
    expect(find.text('Trần Minh Anh'), findsNothing);

    await tapOn(tester, find.widgetWithText(ChoiceChip, 'Đã khóa'));
    expect(find.textContaining(RegExp(r'^1–\d / \d$')), findsOneWidget);
  });

  testWidgets('locking a customer asks first', (tester) async {
    await pumpShell(tester);
    await openSection(tester, 'Khách hàng');
    await tapOn(tester, find.text('Trần Minh Anh'));
    await tapOn(tester, find.text('Khóa tài khoản'));
    await tapOn(tester, find.text('Hủy'));
    expect(find.text('Đang hoạt động'), findsOneWidget);

    await tapOn(tester, find.text('Khóa tài khoản'));
    await tapOn(tester, find.widgetWithText(TextButton, 'Khóa'));
    expect(find.text('Đã khóa'), findsOneWidget);
    expect(find.text('Mở khóa tài khoản'), findsOneWidget);
  });

  testWidgets('a refunded order leaves the refund list', (tester) async {
    final repository = await pumpShell(tester);
    Future<int> waiting() async =>
        (await repository.orders(needsRefund: true)).totalElements;
    final before = (await tester.runAsync(waiting))!;
    expect(before, greaterThan(0));

    await openSection(tester, 'Đơn hàng');
    await tapOn(tester, find.text('Cần hoàn tiền'));
    await tapOn(tester, find.byType(OrderCard).first);
    expect(find.text('Lịch sử xử lý'), findsOneWidget);
    await tapOn(tester, find.text('Đánh dấu đã hoàn tiền'));
    await tapOn(tester, find.widgetWithText(TextButton, 'Đã hoàn tiền'));
    expect(find.text(PaymentStatus.refunded.label), findsOneWidget);
    expect(await tester.runAsync(waiting), before - 1);
  });

  testWidgets('a category is validated, saved and deleted', (tester) async {
    await pumpShell(tester);
    await openSection(tester, 'Danh mục');
    await tapOn(tester, find.text('Thêm danh mục'));
    await tapOn(tester, find.text('Lưu danh mục'));
    expect(find.text('Vui lòng nhập tên danh mục'), findsOneWidget);
    await tester.enterText(field('Tên danh mục'), 'Kem');
    await tapOn(tester, find.text('Lưu danh mục'));
    expect(find.text('Kem'), findsOneWidget);

    await tapOn(tester, find.byTooltip('Xóa Kem'));
    expect(find.text('Xóa danh mục?'), findsOneWidget);
    await tapOn(tester, find.widgetWithText(TextButton, 'Xóa'));
    expect(find.text('Kem'), findsNothing);
  });

  test('the report adds up to the orders of the same period', () async {
    final repository = TestAdminRepository();
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day - 29);
    final to = DateTime(now.year, now.month, now.day + 1);
    final report = await repository.report(
      from: from,
      to: to,
      group: ReportGroup.day,
    );
    final orders = await repository.orders(from: from, to: to);
    expect(report.points, hasLength(30));
    expect(report.orders, orders.totalElements);
  });
}
