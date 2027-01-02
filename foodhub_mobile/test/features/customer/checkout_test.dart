import 'package:flutter_test/flutter_test.dart';

import 'package:foodhub_mobile/core/exceptions/api_exception.dart';
import 'package:foodhub_mobile/core/utils/formatters.dart';
import 'package:foodhub_mobile/shared/enums/order_status.dart';

import 'customer_test_support.dart';

void main() {
  Future<TestCustomerRepository> openCheckout(
    WidgetTester tester, {
    TestCustomerRepository? using,
    double textScale = 1,
  }) async {
    final repository = using ?? TestCustomerRepository();
    await fillCart(tester, repository);
    await pumpCustomer(tester, repository, textScale: textScale);
    await tapOn(tester, find.text('Xem giỏ hàng'));
    await tapOn(tester, button('Đặt hàng'));
    return repository;
  }

  testWidgets('đặt đơn tiền mặt với địa chỉ khác và lời nhắn', (tester) async {
    final repository = await openCheckout(tester);
    expect(find.textContaining('2 Lê Lợi'), findsOneWidget);
    await tapOn(tester, button('Thay đổi'));
    await tapOn(tester, find.text('Văn phòng'));
    expect(find.textContaining('2 Hải Triều'), findsOneWidget);
    await tester.enterText(
      field('Lời nhắn cho quán và shipper (không bắt buộc)'),
      ' Gọi trước ',
    );
    expect(button(Formatters.money(98000)), findsOneWidget);
    await tapOn(tester, button('Đặt hàng'));

    expect(find.text('Đặt hàng thành công'), findsOneWidget);
    expect(repository.placed!.addressId, 'address-2');
    expect(repository.placed!.paymentMethod, PaymentMethod.cod);
    expect(repository.placed!.customerNote, 'Gọi trước');

    await tapOn(tester, button('Xem đơn hàng'));
    expect(find.text('Chờ nhà hàng xác nhận'), findsOneWidget);
    await goBack(tester);
    expect(find.text('Xem giỏ hàng'), findsNothing, reason: 'giỏ đã trống');
  });

  testWidgets('MoMo chờ thanh toán rồi kiểm tra lại', (tester) async {
    await openCheckout(tester, textScale: 2);
    await tapOn(tester, find.text(PaymentMethod.momo.label));
    await tapOn(tester, button('Đặt hàng'));
    expect(find.text('Đang chờ thanh toán'), findsOneWidget);
    await tapOn(tester, button('Kiểm tra lại'));
    expect(find.text('Đặt hàng thành công'), findsOneWidget);
  });

  testWidgets('VNPAY thất bại rồi thanh toán lại', (tester) async {
    await openCheckout(tester);
    await tapOn(tester, find.text(PaymentMethod.vnpay.label));
    await tapOn(tester, button('Đặt hàng'));
    expect(find.text('Thanh toán thất bại'), findsOneWidget);
    await tapOn(tester, button('Thử thanh toán lại'));
    expect(find.text('Đặt hàng thành công'), findsOneWidget);
  });

  testWidgets('đặt hàng lỗi thì ở lại trang và giữ giỏ', (tester) async {
    final repository = await openCheckout(tester);
    repository.nextError = const ApiException(
      code: 'RESTAURANT_CLOSED',
      message: 'Nhà hàng đang đóng cửa.',
      statusCode: 409,
    );
    await tapOn(tester, button('Đặt hàng'));
    expect(find.text('Xác nhận đơn hàng'), findsOneWidget);
    expect((await tester.runAsync(repository.cart))!.items, hasLength(1));
    await tapOn(tester, button('Đặt hàng'));
    expect(find.text('Đặt hàng thành công'), findsOneWidget);
  });

  testWidgets('chưa có địa chỉ thì không đặt được', (tester) async {
    final repository = await openCheckout(
      tester,
      using: TestCustomerRepository()..isEmpty = true,
    );
    expect(find.text('Cần có địa chỉ giao hàng để đặt đơn.'), findsOneWidget);
    await tapOn(tester, button('Đặt hàng'));
    expect(repository.placed, isNull);
  });
}
