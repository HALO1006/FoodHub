import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/features/shipper/data/models/delivery.dart';

import 'shipper_test_support.dart';

void main() {
  late TestShipperRepository repository;

  Future<void> acceptFirst(WidgetTester tester) async {
    repository = TestShipperRepository();
    await pumpShipper(tester, repository);
    await openTab(tester, 'Đơn mới');
    await tapOn(tester, acceptButton('FH-11300'));
  }

  testWidgets('nhận đơn thì mở chi tiết có thông tin người nhận', (
    tester,
  ) async {
    await acceptFirst(tester);

    expect(find.text('Đã nhận đơn FH-11300'), findsOneWidget);
    expect(find.text('Trần Minh Anh'), findsOneWidget);
    expect(button('Đã lấy món'), findsOneWidget);
    expect(find.byTooltip('Gọi khách hàng'), findsOneWidget);

    await goBack(tester);
    expect(find.text('FH-11300'), findsNothing);
    await openTab(tester, 'Hoạt động');
    expect(find.text('FH-11300'), findsOneWidget);
    expect(find.text('Sẵn sàng'), findsNothing);
    expect(button('Tiếp tục giao'), findsOneWidget);
  });

  testWidgets('đơn đã có người nhận thì báo và biến mất khỏi danh sách', (
    tester,
  ) async {
    await pumpShipper(tester, TestShipperRepository());
    await openTab(tester, 'Đơn mới');
    await tapOn(tester, acceptButton('FH-11301'));

    expect(find.text('Đơn đã có người nhận'), findsOneWidget);
    expect(find.text('FH-11301'), findsNothing);
    expect(find.text('Đơn có thể nhận'), findsOneWidget);
  });

  testWidgets('đi hết các bước đến khi giao xong và thu tiền mặt', (
    tester,
  ) async {
    await acceptFirst(tester);

    await tapOn(tester, button('Đã lấy món'));
    await tapOn(tester, inDialog('Hủy'));
    expect(button('Đã lấy món'), findsOneWidget);

    await tapOn(tester, button('Đã lấy món'));
    await tapOn(tester, inDialog('Đã lấy món'));
    expect(button('Đã lấy món'), findsNothing);

    await tapOn(tester, button('Đã giao xong'));
    expect(find.textContaining('thu đủ 85.000đ'), findsOneWidget);
    await tapOn(tester, inDialog('Đã giao xong'));

    expect(button('Đã giao xong'), findsNothing);
    expect(find.text('Báo giao thất bại'), findsNothing);
    final delivery = await tester.runAsync(() => repository.delivery('task-0'));
    expect(delivery!.status, DeliveryStatus.delivered);
  });

  testWidgets('giao thất bại phải nhập lý do', (tester) async {
    await acceptFirst(tester);
    await tapOn(tester, button('Đã lấy món'));
    await tapOn(tester, inDialog('Đã lấy món'));

    await tapOn(tester, button('Báo giao thất bại'));
    await tapOn(tester, inDialog('Báo thất bại'));
    expect(find.text('Vui lòng nhập lý do'), findsOneWidget);
    expect(repository.failReason, isNull);

    await tester.enterText(find.byType(TextFormField), 'Khách không nghe máy');
    await tapOn(tester, inDialog('Báo thất bại'));
    expect(repository.failReason, 'Khách không nghe máy');
    expect(find.text('Khách không nghe máy'), findsOneWidget);
    expect(find.text('Đã giao xong'), findsNothing);
  });

  testWidgets('báo thất bại trước khi lấy món thì trả đơn về danh sách', (
    tester,
  ) async {
    await acceptFirst(tester);
    await tapOn(tester, button('Báo giao thất bại'));
    await tester.enterText(find.byType(TextFormField), 'Xe hỏng');
    await tapOn(tester, inDialog('Báo thất bại'));

    expect(find.text('Đơn có thể nhận'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('FH-11300'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('FH-11300'), findsOneWidget);
  });

  testWidgets('bản đồ hướng dẫn cấp quyền rồi hiện tuyến đường', (
    tester,
  ) async {
    await acceptFirst(tester);
    repository.allowLocation = false;
    await tapOn(tester, button('Xem bản đồ'));
    await tapOn(tester, button('Cho phép vị trí'));
    expect(find.text('Quyền vị trí đang bị tắt'), findsOneWidget);

    repository.allowLocation = true;
    await tapOn(tester, button('Cho phép vị trí'));
    expect(find.bySemanticsLabel('Vị trí của bạn'), findsOneWidget);
    expect(find.bySemanticsLabel('Nhà hàng'), findsOneWidget);
    expect(find.bySemanticsLabel('Khách hàng'), findsOneWidget);
    expect(find.textContaining('phút · '), findsOneWidget);
  });
}
