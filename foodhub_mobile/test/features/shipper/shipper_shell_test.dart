import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/features/shipper/data/models/shipper_profile.dart';

import 'shipper_test_support.dart';

Finder field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

void main() {
  for (final (size, scale) in const [
    (Size(360, 640), 1.0),
    (Size(360, 640), 2.0),
    (Size(1280, 800), 1.0),
  ]) {
    testWidgets('mọi màn hình không tràn ở ${size.width}, cỡ chữ $scale', (
      tester,
    ) async {
      final repository = TestShipperRepository();
      await pumpShipper(tester, repository, size: size, textScale: scale);
      expect(find.text('Sẵn sàng'), findsOneWidget);

      await openTab(tester, 'Đơn mới');
      await tapOn(tester, acceptButton('FH-11300'));
      await tapOn(tester, button('Xem bản đồ'));
      await tapOn(tester, button('Cho phép vị trí'));
      await goBack(tester);
      await tapOn(tester, button('Báo giao thất bại'));
      await tapOn(tester, inDialog('Hủy'));
      await goBack(tester);
      await openTab(tester, 'Hoạt động');

      await openTab(tester, 'Thu nhập');
      for (final period in ['Tuần', 'Tháng', 'Ngày']) {
        await tapOn(tester, find.widgetWithText(ChoiceChip, period));
      }
      await tapOn(tester, find.text('Lịch sử'));
      await tapOn(tester, find.text('Tất cả'));
      await tapOn(tester, find.widgetWithText(ChoiceChip, 'Giao thất bại'));
      expect(find.text('1–10 / 12'), findsOneWidget);

      await openTab(tester, 'Tài khoản');
      expect(find.text('59-X1 123.45'), findsOneWidget);
      await tapOn(tester, button('Sửa hồ sơ'));
      expect(find.text('Lưu thay đổi'), findsOneWidget);
      expect(find.textContaining('đang được phát triển'), findsNothing);
    });
  }

  testWidgets('nút chính cao ít nhất 56', (tester) async {
    await pumpShipper(tester, TestShipperRepository());
    await openTab(tester, 'Đơn mới');
    expect(
      tester.getSize(acceptButton('FH-11300')).height,
      greaterThanOrEqualTo(56),
    );
    await tapOn(tester, acceptButton('FH-11300'));
    expect(
      tester.getSize(button('Đã lấy món')).height,
      greaterThanOrEqualTo(56),
    );
  });

  testWidgets('tắt nhận đơn thì ẩn đơn mới cho đến khi bật lại', (
    tester,
  ) async {
    await pumpShipper(tester, TestShipperRepository());
    await tapOn(tester, find.byType(Switch));
    expect(find.text('Tạm nghỉ'), findsOneWidget);

    await openTab(tester, 'Đơn mới');
    expect(find.text('Nhận đơn'), findsNothing);
    await tapOn(tester, button('Bật nhận đơn'));
    expect(find.text('Nhận đơn'), findsWidgets);
  });

  testWidgets('mất mạng thì hiện thanh báo, lỗi và thử lại được', (
    tester,
  ) async {
    final repository = TestShipperRepository();
    await pumpShipper(tester, repository);
    repository.isOnline.value = false;
    await tester.pumpAndSettle();
    expect(find.textContaining('Mất kết nối mạng'), findsOneWidget);

    for (final tab in ['Đơn mới', 'Thu nhập', 'Tài khoản', 'Hoạt động']) {
      await openTab(tester, tab);
      expect(button('Thử lại'), findsOneWidget, reason: tab);
    }
    repository.isOnline.value = true;
    await tapOn(tester, button('Thử lại'));
    expect(find.text('Sẵn sàng'), findsOneWidget);
    expect(find.textContaining('Mất kết nối mạng'), findsNothing);
  });

  testWidgets('hiện vòng xoay khi đang tải và thông báo khi trống', (
    tester,
  ) async {
    final repository = TestShipperRepository()..isEmpty = true;
    await pumpShipper(tester, repository);
    await tester.tap(find.text('Đơn mới'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa có đơn nào cần giao'), findsOneWidget);

    await openTab(tester, 'Thu nhập');
    expect(find.textContaining('Chưa có thu nhập'), findsOneWidget);
    await tapOn(tester, find.text('Lịch sử'));
    expect(find.text('Không có đơn nào phù hợp'), findsOneWidget);
  });

  testWidgets('đăng ký: kiểm tra ô nhập, chờ duyệt, bị từ chối, được duyệt', (
    tester,
  ) async {
    final repository = TestShipperRepository(
      application: ApplicationStatus.none,
    );
    await pumpShipper(tester, repository, textScale: 1.5);
    expect(find.byType(NavigationBar), findsNothing);

    await tapOn(tester, button('Đăng ký ngay'));
    await tapOn(tester, button('Gửi hồ sơ'));
    expect(find.text('Vui lòng nhập biển số xe'), findsOneWidget);
    expect(repository.submitted, isNull);

    for (final MapEntry(:key, :value) in const {
      'Họ và tên': 'Nguyễn Văn Hùng',
      'Số điện thoại': '0908 123 456',
      'Số căn cước công dân': '079012345678',
      'Khu vực hoạt động': 'Quận 1',
      'Dòng xe': 'Wave',
      'Màu xe': 'Đỏ',
      'Biển số xe': 'abc',
      'Số giấy phép lái xe': '790123456789',
    }.entries) {
      await tester.enterText(field(key), value);
    }
    await tapOn(tester, button('Gửi hồ sơ'));
    expect(find.textContaining('Biển số không hợp lệ'), findsOneWidget);

    await tester.enterText(field('Biển số xe'), '59-x1 123.45');
    await tapOn(tester, button('Gửi hồ sơ'));
    expect(repository.submitted!.licensePlate, '59-X1 123.45');
    expect(repository.submitted!.phone, '0908123456');
    expect(find.text('Hồ sơ đang chờ duyệt'), findsOneWidget);
    await tapOn(tester, button('Kiểm tra lại'));
    expect(find.text('Hồ sơ bị từ chối'), findsOneWidget);
    expect(find.textContaining('Biển số xe không khớp'), findsOneWidget);

    await tapOn(tester, button('Sửa và gửi lại'));
    await tapOn(tester, button('Gửi hồ sơ'));
    await tapOn(tester, button('Kiểm tra lại'));
    expect(find.text('Hồ sơ đã được duyệt'), findsOneWidget);
    await tapOn(tester, button('Bắt đầu nhận đơn'));
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
