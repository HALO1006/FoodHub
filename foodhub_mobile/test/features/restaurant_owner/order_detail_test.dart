import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/core/utils/formatters.dart';
import 'package:foodhub_mobile/shared/enums/order_status.dart';

import 'restaurant_test_support.dart';

void main() {
  // Đơn mẫu: 21500–21498 chờ xác nhận, 21497 đã xác nhận.
  Future<TestRestaurantRepository> openOrder(
    WidgetTester tester,
    String code, {
    double textScale = 1,
  }) async {
    final repository = TestRestaurantRepository();
    await pumpRestaurant(tester, repository, textScale: textScale);
    await openTab(tester, 'Đơn hàng');
    await tapOn(tester, find.text(code));
    return repository;
  }

  testWidgets('hiện khách, món, tùy chọn, ghi chú và tổng tiền', (
    tester,
  ) async {
    final repository = await openOrder(tester, 'FH-21500', textScale: 1.5);
    final order = (await tester.runAsync(() => repository.order('order-0')))!;
    expect(find.text('Trần Minh Anh'), findsOneWidget);
    expect(find.text('0901234567'), findsOneWidget);
    expect(find.text('Cho mình xin thêm ớt và chanh.'), findsOneWidget);
    expect(find.textContaining('Phở bò tái nạm'), findsOneWidget);
    expect(find.textContaining('Tô lớn'), findsOneWidget);
    expect(find.textContaining('Nhiều hành'), findsOneWidget);
    // Phở 65.000 + tô lớn 15.000 + quẩy 8.000, phí giao 15.000.
    expect(order.totalAmount, 103000);
    expect(find.text(Formatters.money(103000)), findsOneWidget);
  });

  testWidgets('xác nhận rồi chuyển lần lượt đến khi món sẵn sàng', (
    tester,
  ) async {
    final repository = await openOrder(tester, 'FH-21500');
    await tapOn(tester, button('Xác nhận'));
    expect(button('Từ chối'), findsNothing);
    await tapOn(tester, button('Bắt đầu chuẩn bị'));
    await tapOn(tester, button('Món đã sẵn sàng'));
    expect(button('Món đã sẵn sàng'), findsNothing);
    final order = (await tester.runAsync(() => repository.order('order-0')))!;
    expect(order.status, OrderStatus.readyForPickup);

    await goBack(tester);
    expect(find.text('FH-21500'), findsNothing, reason: 'đang lọc đơn chờ');
  });

  testWidgets('từ chối phải nhập lý do và xác nhận', (tester) async {
    final repository = await openOrder(tester, 'FH-21499');
    await tapOn(tester, button('Từ chối'));
    await tapOn(tester, inDialog('Từ chối đơn'));
    expect(repository.calls, isEmpty, reason: 'chưa nhập lý do');
    await tapOn(tester, inDialog('Hủy'));
    expect(repository.calls, isEmpty);

    await tapOn(tester, button('Từ chối'));
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Hết thịt bò',
    );
    await tapOn(tester, inDialog('Từ chối đơn'));
    expect(repository.calls, ['reject order-1: Hết thịt bò']);
    expect(find.text('Lý do: Hết thịt bò'), findsOneWidget);
    expect(button('Xác nhận'), findsNothing);
  });

  testWidgets('đơn đã đổi trạng thái ở nơi khác thì báo lỗi', (tester) async {
    final repository = await openOrder(tester, 'FH-21500');
    await tester.runAsync(() => repository.confirmOrder('order-0'));
    await tapOn(tester, button('Xác nhận'));
    expect(find.textContaining('Đơn đã đổi trạng thái'), findsOneWidget);
  });

  testWidgets('mất mạng ở chi tiết đơn thì ẩn nút xử lý và thử lại được', (
    tester,
  ) async {
    final repository = TestRestaurantRepository();
    await pumpRestaurant(tester, repository);
    await openTab(tester, 'Đơn hàng');
    repository.isOnline = false;
    await tapOn(tester, find.text('FH-21500'));
    expect(button('Xác nhận'), findsNothing);
    repository.isOnline = true;
    await tapOn(tester, button('Thử lại'));
    expect(button('Xác nhận'), findsOneWidget);
  });

  testWidgets('tìm và lọc đơn theo trạng thái', (tester) async {
    await pumpRestaurant(tester, TestRestaurantRepository());
    await openTab(tester, 'Đơn hàng');
    expect(orderCard('FH-21500'), findsOneWidget);
    await tapOn(tester, chip('Tất cả'));
    await tester.enterText(find.byType(TextField), '21497');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(orderCard('FH-21497'), findsOneWidget);
    expect(orderCard('FH-21500'), findsNothing);
    expect(inOrder('FH-21497', 'Bắt đầu chuẩn bị'), findsOneWidget);
  });
}
