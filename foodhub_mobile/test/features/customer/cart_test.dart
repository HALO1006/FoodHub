import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/core/utils/formatters.dart';

import 'customer_test_support.dart';

void main() {
  Future<int> itemCount(
    WidgetTester tester,
    TestCustomerRepository repository,
  ) async => (await tester.runAsync(repository.cart))!.itemCount;

  testWidgets('giá đổi theo size, topping, số lượng rồi thêm vào giỏ', (
    tester,
  ) async {
    final repository = TestCustomerRepository();
    await pumpCustomer(tester, repository);
    expect(find.text('Xem giỏ hàng'), findsNothing);
    await tapOn(tester, find.text('Phở bò tái nạm'));

    await tapOn(tester, button('Thêm vào giỏ'));
    expect(find.text('Vui lòng chọn ít nhất 1 lựa chọn'), findsOneWidget);
    expect(await itemCount(tester, repository), 0);

    await tapOn(tester, find.text('Vừa'));
    expect(button(Formatters.money(65000)), findsOneWidget);
    await tapOn(tester, find.text('Lớn'));
    expect(button(Formatters.money(80000)), findsOneWidget);
    await tapOn(tester, find.text('Trứng chần'));
    await tapOn(tester, find.text('Thêm thịt'));
    // Đã đủ 2 topping nên không chọn thêm được.
    await tapOn(tester, find.text('Quẩy giòn'));
    expect(button(Formatters.money(108000)), findsOneWidget);
    await tapOn(tester, find.byTooltip('Tăng số lượng'));
    expect(button(Formatters.money(216000)), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Ít hành');
    await tapOn(tester, button('Thêm vào giỏ'));

    expect(find.textContaining('2 món'), findsOneWidget);
    await tapOn(tester, find.text('Xem giỏ hàng'));
    expect(find.text('Lớn, Trứng chần, Thêm thịt'), findsOneWidget);
    expect(find.text('Ghi chú: Ít hành'), findsOneWidget);
    // Hai phần 216.000 và phí giao 18.000.
    expect(find.text(Formatters.money(234000)), findsOneWidget);
  });

  testWidgets('đổi số lượng, sửa ghi chú và xóa món', (tester) async {
    final repository = TestCustomerRepository();
    await fillCart(tester, repository);
    await pumpCustomer(tester, repository);
    await tapOn(tester, find.text('Xem giỏ hàng'));

    await tapOn(tester, find.byTooltip('Tăng số lượng'));
    expect(find.text(Formatters.money(178000)), findsOneWidget);
    await tapOn(tester, find.byTooltip('Giảm số lượng'));
    expect(find.text(Formatters.money(98000)), findsOneWidget);
    // Còn 1 phần thì không giảm được nữa.
    await tapOn(tester, find.byTooltip('Giảm số lượng'));
    expect(await itemCount(tester, repository), 1);

    await tapOn(tester, find.byTooltip('Sửa ghi chú Phở bò tái nạm'));
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      '',
    );
    await tapOn(tester, inDialog('Lưu'));
    expect(find.textContaining('Ghi chú: '), findsNothing);

    await tapOn(tester, find.byTooltip('Xóa Phở bò tái nạm'));
    await tapOn(tester, inDialog('Hủy'));
    expect(await itemCount(tester, repository), 1);
    await tapOn(tester, find.byTooltip('Xóa Phở bò tái nạm'));
    await tapOn(tester, inDialog('Xóa món'));
    expect(find.text('Giỏ hàng đang trống'), findsOneWidget);
    expect(button('Đặt hàng'), findsNothing);
  });

  testWidgets('hỏi lại khi thêm món từ nhà hàng khác', (tester) async {
    final repository = TestCustomerRepository();
    await fillCart(tester, repository);
    await pumpCustomer(tester, repository);
    await tapOn(tester, find.text('Cơm tấm sườn bì chả'));
    await tapOn(tester, find.text('Vừa'));

    await tapOn(tester, button('Thêm vào giỏ'));
    expect(find.text('Tạo giỏ hàng mới?'), findsOneWidget);
    await tapOn(tester, inDialog('Hủy'));
    var cart = (await tester.runAsync(repository.cart))!;
    expect(cart.restaurantName, 'Phở Thìn Lò Đúc');

    await tapOn(tester, button('Thêm vào giỏ'));
    await tapOn(tester, inDialog('Tạo giỏ mới'));
    cart = (await tester.runAsync(repository.cart))!;
    expect(cart.restaurantName, 'Cơm Tấm Ba Ghiền');
    expect(cart.items.single.name, 'Cơm tấm sườn bì chả');
  });

  testWidgets(
    'voucher: báo lỗi dưới ô nhập, áp dụng, tự bỏ khi hết điều kiện',
    (tester) async {
      final repository = TestCustomerRepository();
      await fillCart(tester, repository, quantity: 2);
      await pumpCustomer(tester, repository);
      await tapOn(tester, find.text('Xem giỏ hàng'));

      Future<void> apply(String code) async {
        await tester.enterText(field('Nhập mã'), code);
        await tapOn(tester, button('Áp dụng'));
      }

      await apply('');
      expect(find.text('Vui lòng nhập mã giảm giá'), findsOneWidget);
      await apply('SAI');
      expect(
        find.text('Mã giảm giá không tồn tại hoặc đã hết hạn.'),
        findsOneWidget,
      );
      await apply('giam20k');
      expect(find.text('Đang dùng mã GIAM20K'), findsOneWidget);
      expect(find.text(Formatters.money(158000)), findsOneWidget);

      // Còn 80.000, dưới mức tối thiểu 120.000 của mã.
      await tapOn(tester, find.byTooltip('Giảm số lượng'));
      expect(find.text('Đang dùng mã GIAM20K'), findsNothing);
      expect(find.textContaining('Mã này áp dụng cho đơn từ'), findsOneWidget);
      expect(find.text(Formatters.money(98000)), findsOneWidget);
    },
  );
}
