import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/shared/enums/application_status.dart';

import 'restaurant_test_support.dart';

void main() {
  for (final (size, scale) in const [
    (Size(360, 640), 1.0),
    (Size(360, 640), 2.0),
    (Size(1280, 800), 1.0),
  ]) {
    testWidgets('mọi màn hình không tràn ở ${size.width}, cỡ chữ $scale', (
      tester,
    ) async {
      await pumpRestaurant(
        tester,
        TestRestaurantRepository(),
        size: size,
        textScale: scale,
      );
      expect(find.text('Đang mở cửa'), findsOneWidget);
      await tapOn(tester, inOrder('FH-21498', 'Từ chối'));
      await tapOn(tester, inDialog('Hủy'));

      await openTab(tester, 'Đơn hàng');
      await tapOn(tester, chip('Tất cả'));
      await tapOn(tester, find.text('FH-21500'));
      expect(find.text('Món đã đặt'), findsOneWidget);
      await goBack(tester);

      await openTab(tester, 'Thực đơn');
      await tapOn(tester, button('Sửa').first);
      expect(find.text('Size và topping'), findsOneWidget);
      await tapOn(tester, find.byTooltip('Sửa nhóm Size'));
      await tapOn(tester, find.byTooltip('Sửa Tô lớn'));
      await tapOn(tester, inDialog('Hủy'));
      await goBack(tester);
      await goBack(tester);

      await openTab(tester, 'Báo cáo');
      for (final range in ['30 ngày', '12 tháng', 'Hôm nay', '7 ngày']) {
        await tapOn(tester, chip(range));
      }
      expect(find.text('Món bán chạy'), findsOneWidget);

      await openTab(tester, 'Quán');
      await tapOn(tester, find.text('Khuyến mãi'));
      expect(find.text('PHONGON20'), findsOneWidget);
      await tapOn(tester, button('Sửa').first);
      expect(find.text('Lưu voucher'), findsOneWidget);
      await goBack(tester);
      await goBack(tester);
      await tapOn(tester, button('Sửa thông tin'));
      await tapOn(tester, find.text('06:30'));
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tapOn(tester, find.text('Huỷ'));
      expect(find.textContaining('đang được phát triển'), findsNothing);
    });
  }

  testWidgets('đóng và mở cửa từ trang chính', (tester) async {
    await pumpRestaurant(tester, TestRestaurantRepository());
    await tapOn(tester, find.byType(Switch));
    expect(find.text('Tạm đóng cửa'), findsOneWidget);
    await tapOn(tester, find.byType(Switch));
    expect(find.text('Đang mở cửa'), findsOneWidget);
  });

  testWidgets('xác nhận đơn mới ngay trên trang chính', (tester) async {
    await pumpRestaurant(tester, TestRestaurantRepository());
    await tapOn(tester, inOrder('FH-21498', 'Xác nhận'));
    expect(orderCard('FH-21498'), findsNothing);
    expect(orderCard('FH-21499'), findsOneWidget);
  });

  testWidgets('sửa thông tin nhà hàng', (tester) async {
    await pumpRestaurant(tester, TestRestaurantRepository());
    await openTab(tester, 'Quán');
    await tapOn(tester, button('Sửa thông tin'));
    await tester.enterText(field('Tên nhà hàng'), '');
    await tapOn(tester, button('Lưu thay đổi'));
    expect(find.text('Vui lòng nhập tên nhà hàng'), findsOneWidget);
    await tester.enterText(field('Tên nhà hàng'), 'Phở Mới');
    await tapOn(tester, button('Lưu thay đổi'));
    expect(find.text('Phở Mới'), findsOneWidget);
  });

  testWidgets('mất mạng thì mọi màn hình báo lỗi và thử lại được', (
    tester,
  ) async {
    final repository = TestRestaurantRepository();
    await pumpRestaurant(tester, repository);
    repository.isOnline = false;
    for (final tab in [
      'Đơn hàng',
      'Thực đơn',
      'Báo cáo',
      'Quán',
      'Tổng quan',
    ]) {
      await openTab(tester, tab);
      expect(button('Thử lại'), findsOneWidget, reason: tab);
    }
    repository.isOnline = true;
    await tapOn(tester, button('Thử lại'));
    expect(find.text('Đang mở cửa'), findsOneWidget);
  });

  testWidgets('hiện vòng xoay khi đang tải và thông báo khi trống', (
    tester,
  ) async {
    await pumpRestaurant(tester, TestRestaurantRepository()..isEmpty = true);
    expect(find.text('Không có đơn nào chờ xác nhận'), findsOneWidget);
    await tester.tap(find.text('Thực đơn'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Không có món nào phù hợp'), findsOneWidget);
    await openTab(tester, 'Đơn hàng');
    expect(find.text('Không có đơn nào phù hợp'), findsOneWidget);
    await openTab(tester, 'Báo cáo');
    expect(find.textContaining('Không có đơn hàng'), findsOneWidget);
  });

  testWidgets('kéo xuống để tải lại', (tester) async {
    final repository = TestRestaurantRepository();
    await pumpRestaurant(tester, repository);
    await tester.runAsync(() => repository.setOpen(isOpen: false));
    await tester.fling(
      find.text('Mở cửa nhận đơn'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Tạm đóng cửa'), findsOneWidget);
  });

  testWidgets('đăng ký: kiểm tra ô nhập, chờ duyệt, bị từ chối, được duyệt', (
    tester,
  ) async {
    final repository = TestRestaurantRepository(
      application: ApplicationStatus.none,
    );
    await pumpRestaurant(tester, repository, textScale: 1.5);
    expect(find.byType(NavigationBar), findsNothing);
    await tapOn(tester, button('Đăng ký ngay'));
    await tapOn(tester, button('Gửi hồ sơ'));
    expect(find.text('Vui lòng nhập địa chỉ'), findsOneWidget);
    expect(find.text('Vui lòng chọn giờ mở cửa'), findsOneWidget);
    expect(repository.submitted, isNull);

    for (final MapEntry(:key, :value) in const {
      'Tên nhà hàng': 'Bún chả Hương Liên',
      'Số điện thoại': '0908 123 456',
      'Số nhà, tên đường': '24 Lê Văn Hưu',
      'Tỉnh/thành phố': 'Hà Nội',
    }.entries) {
      await tester.enterText(field(key), value);
    }
    Finder time(String label) => find.descendant(
      of: find
          .ancestor(of: find.text(label), matching: find.byType(Column))
          .first,
      matching: find.byType(InkWell),
    );
    await tapOn(tester, time('Giờ mở cửa'));
    await tapOn(tester, find.text('OK'));
    await tapOn(tester, time('Giờ đóng cửa'));
    await tapOn(tester, find.text('OK'));
    await tapOn(tester, button('Gửi hồ sơ'));
    expect(find.text('Phải khác giờ mở cửa'), findsOneWidget);

    await tapOn(tester, time('Giờ đóng cửa'));
    await tapOn(tester, find.byIcon(Icons.keyboard_outlined));
    await tester.enterText(
      find
          .descendant(
            of: find.byType(TimePickerDialog),
            matching: find.byType(TextField),
          )
          .first,
      '21',
    );
    await tapOn(tester, find.text('OK'));
    await tapOn(tester, button('Gửi hồ sơ'));
    expect(repository.submitted!.phone, '0908123456');
    expect(repository.submitted!.openTime, '08:00');
    expect(repository.submitted!.closeTime, '21:00');
    expect(find.text('Hồ sơ đang chờ duyệt'), findsOneWidget);

    await tapOn(tester, button('Kiểm tra lại'));
    expect(find.text('Hồ sơ bị từ chối'), findsOneWidget);
    expect(find.textContaining('Địa chỉ chưa đúng'), findsOneWidget);
    await tapOn(tester, button('Sửa và gửi lại'));
    await tapOn(tester, button('Gửi hồ sơ'));
    await tapOn(tester, button('Kiểm tra lại'));
    expect(find.text('Hồ sơ đã được duyệt'), findsOneWidget);
    await tapOn(tester, button('Vào trang quản lý'));
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
