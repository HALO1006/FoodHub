import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/core/exceptions/api_exception.dart';
import 'package:foodhub_mobile/features/customer/data/sample/sample_customer_repository.dart';
import 'package:foodhub_mobile/features/restaurant/presentation/widgets/restaurant_card.dart';
import 'package:foodhub_mobile/shared/widgets/route_map.dart';

import 'customer_test_support.dart';

void main() {
  for (final (size, scale) in const [
    (Size(360, 640), 1.0),
    (Size(360, 640), 2.0),
    (Size(1280, 800), 1.0),
  ]) {
    testWidgets('mọi màn hình không tràn ở ${size.width}, cỡ chữ $scale', (
      tester,
    ) async {
      final repository = TestCustomerRepository();
      await fillCart(tester, repository);
      await pumpCustomer(tester, repository, size: size, textScale: scale);
      expect(find.text('Xin chào, Nguyễn Minh Khoa'), findsOneWidget);

      await tapOn(tester, find.text('Tìm món ăn, nhà hàng'));
      await tapOn(tester, find.text('Phở Thìn Lò Đúc'));
      expect(find.text('06:30 – 22:00'), findsOneWidget);
      await tapOn(tester, chip('Đánh giá'));
      expect(find.textContaining('Nhà hàng trả lời'), findsWidgets);
      await tapOn(tester, chip('Thực đơn'));
      await tapOn(tester, find.text('Phở bò tái lăn'));
      expect(find.text('Kích cỡ'), findsOneWidget);
      await tapOn(tester, button('Thêm vào giỏ'));
      await goBack(tester);

      await tapOn(tester, find.text('Xem giỏ hàng'));
      await tapOn(tester, button('Đặt hàng'));
      await tapOn(tester, button('Thay đổi'));
      expect(find.text('Đang chọn'), findsOneWidget);
      await tapOn(tester, button('Sửa').first);
      expect(find.text('Lưu địa chỉ'), findsOneWidget);
      for (var i = 0; i < 6; i++) {
        await goBack(tester);
        if (find.byType(NavigationBar).evaluate().isNotEmpty) break;
      }

      await openTab(tester, 'Đơn hàng');
      await tapOn(tester, find.text('Phở Thìn Lò Đúc').first);
      expect(find.byType(RouteMap), findsOneWidget);
      expect(find.byTooltip('Gọi shipper'), findsOneWidget);
      await goBack(tester);
      await tapOn(tester, inOrder('Bánh Mì Huynh Hoa', 'Đánh giá'));
      await goBack(tester);

      await openTab(tester, 'Yêu thích');
      expect(find.byType(RestaurantCard), findsNWidgets(2));

      await openTab(tester, 'Tài khoản');
      await tapOn(tester, find.byTooltip('Sửa thông tin'));
      await goBack(tester);
      for (final link in ['Địa chỉ giao hàng', 'Thông báo', 'Đổi mật khẩu']) {
        await tapOn(tester, find.text(link));
        await goBack(tester);
      }
      expect(find.textContaining('đang được phát triển'), findsNothing);
    });
  }

  testWidgets('lọc và tìm nhà hàng, có trạng thái không có kết quả', (
    tester,
  ) async {
    await pumpCustomer(tester, TestCustomerRepository());
    // Mở từ danh mục thì chọn sẵn danh mục đó.
    await tapOn(tester, find.text('Burger'));
    expect(find.text('Burger Góc Phố'), findsOneWidget);
    expect(find.byType(RestaurantCard), findsOneWidget);
    await tapOn(tester, chip('Mọi danh mục'));
    await tapOn(tester, chip('Từ 4,5 sao'));
    await tapOn(tester, chip('Dưới 2 km'));
    expect(find.text('Burger Góc Phố'), findsNothing);
    expect(find.text('Phở Thìn Lò Đúc'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'sushi');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không tìm thấy nhà hàng'), findsOneWidget);
  });

  testWidgets('nhà hàng đóng cửa thì có nhãn và không thêm món được', (
    tester,
  ) async {
    final repository = TestCustomerRepository();
    await pumpCustomer(tester, repository);
    await tapOn(tester, find.text('Tìm món ăn, nhà hàng'));
    await tester.enterText(find.byType(TextField), 'Bún Bò Cô Ba');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Đã đóng cửa'), findsOneWidget);
    await tapOn(tester, find.byType(RestaurantCard));
    expect(
      find.text('Nhà hàng đang đóng cửa, chưa đặt món được.'),
      findsOneWidget,
    );
    await tapOn(tester, find.text('Phở bò tái nạm'));
    await tapOn(tester, find.text('Vừa'));
    await tapOn(tester, button('Thêm vào giỏ'));
    expect((await tester.runAsync(repository.cart))!.isEmpty, isTrue);
  });

  testWidgets('mất mạng thì báo lỗi ở mọi tab và thử lại được', (tester) async {
    final repository = TestCustomerRepository()..isOnline = false;
    await pumpCustomer(tester, repository);
    for (final tab in ['Trang chủ', 'Đơn hàng', 'Yêu thích', 'Tài khoản']) {
      repository.isOnline = false;
      await openTab(tester, tab);
      expect(button('Thử lại'), findsOneWidget, reason: tab);
      repository.isOnline = true;
      await tapOn(tester, button('Thử lại'));
      expect(button('Thử lại'), findsNothing, reason: tab);
    }
  });

  testWidgets('kéo xuống để tải lại', (tester) async {
    final repository = TestCustomerRepository();
    await pumpCustomer(tester, repository);
    repository.isEmpty = true;
    await tester.fling(find.text('Danh mục'), const Offset(0, 500), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Chưa có nhà hàng nào ở khu vực của bạn'), findsOneWidget);
  });

  testWidgets('trạng thái trống', (tester) async {
    await pumpCustomer(tester, TestCustomerRepository()..isEmpty = true);
    expect(find.text('Chưa có nhà hàng nào ở khu vực của bạn'), findsOneWidget);
    await openTab(tester, 'Đơn hàng');
    expect(find.text('Không có đơn nào phù hợp'), findsOneWidget);
    await openTab(tester, 'Yêu thích');
    expect(find.textContaining('Chưa có nhà hàng yêu thích'), findsOneWidget);
    await openTab(tester, 'Tài khoản');
    await tapOn(tester, find.text('Thông báo'));
    expect(find.text('Không có thông báo nào'), findsOneWidget);
    await goBack(tester);
    await tapOn(tester, find.text('Địa chỉ giao hàng'));
    expect(find.text('Chưa có địa chỉ nào'), findsOneWidget);
  });

  testWidgets('hủy đơn phải có lý do', (tester) async {
    final repository = TestCustomerRepository();
    await pumpCustomer(tester, repository);
    await openTab(tester, 'Đơn hàng');
    await tapOn(tester, inOrder('Cơm Tấm Ba Ghiền', 'Hủy đơn'));
    await tapOn(tester, inDialog('Hủy đơn này'));
    expect(repository.calls, isEmpty);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Đặt nhầm',
    );
    await tapOn(tester, inDialog('Hủy đơn này'));
    expect(repository.calls, ['cancel order-1: Đặt nhầm']);
    expect(inOrder('Cơm Tấm Ba Ghiền', 'Hủy đơn'), findsNothing);
    expect(inOrder('Cơm Tấm Ba Ghiền', 'Đặt lại'), findsOneWidget);
  });

  testWidgets('tìm đơn theo mã, lọc trạng thái và đặt lại', (tester) async {
    final repository = TestCustomerRepository();
    await fillCart(tester, repository);
    await pumpCustomer(tester, repository);
    await openTab(tester, 'Đơn hàng');
    await tapOn(tester, chip('Đang giao'));
    expect(find.textContaining('FH-89241'), findsOneWidget);
    expect(find.textContaining('FH-89238'), findsNothing);
    await tapOn(tester, chip('Tất cả'));
    await tester.enterText(find.byType(TextField), '89232');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.textContaining('FH-89241'), findsNothing);

    await tapOn(tester, button('Đặt lại'));
    await tapOn(tester, inDialog('Tạo giỏ mới'));
    expect(find.text('Giỏ hàng'), findsOneWidget);
    expect(find.text('Bánh Mì Huynh Hoa'), findsOneWidget);
  });

  testWidgets('đánh giá cần chọn sao và chỉ gửi được một lần', (tester) async {
    final repository = TestCustomerRepository();
    await pumpCustomer(tester, repository);
    await openTab(tester, 'Đơn hàng');
    await tapOn(tester, inOrder('Bánh Mì Huynh Hoa', 'Đánh giá'));
    await tapOn(tester, button('Gửi đánh giá'));
    expect(find.text('Vui lòng chọn số sao'), findsOneWidget);
    await tapOn(tester, find.byTooltip('4 sao'));
    await tester.enterText(find.byType(TextFormField), 'Bánh giòn');
    await tapOn(tester, button('Gửi đánh giá'));
    expect(repository.calls, ['review order-3: 4 Bánh giòn']);
    expect(inOrder('Bánh Mì Huynh Hoa', 'Đánh giá'), findsNothing);
  });

  testWidgets('bỏ yêu thích', (tester) async {
    await pumpCustomer(tester, TestCustomerRepository());
    await openTab(tester, 'Yêu thích');
    await tapOn(tester, find.byTooltip('Bỏ yêu thích').first);
    expect(find.byType(RestaurantCard), findsOneWidget);
  });

  testWidgets('mở thông báo thì thành đã đọc', (tester) async {
    await pumpCustomer(tester, TestCustomerRepository());
    await tapOn(tester, find.byTooltip('Mở thông báo, 2 chưa đọc'));
    expect(find.text('Mới'), findsNWidgets(2));
    await tapOn(tester, find.text('Shipper đang giao món đến bạn'));
    expect(find.text('Đơn FH-89241'), findsOneWidget);
    await goBack(tester);
    expect(find.text('Mới'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Đánh dấu tất cả là đã đọc'));
    expect(find.text('Mới'), findsNothing);
    await goBack(tester);
    expect(find.byTooltip('Mở thông báo'), findsOneWidget);
  });

  testWidgets('sửa hồ sơ rồi tên mới hiện ngay', (tester) async {
    await pumpCustomer(tester, TestCustomerRepository());
    await openTab(tester, 'Tài khoản');
    await tapOn(tester, find.byTooltip('Sửa thông tin'));
    await tester.enterText(field('Họ và tên'), '');
    await tester.enterText(field('Số điện thoại'), '123');
    await tapOn(tester, button('Lưu thay đổi'));
    expect(find.text('Vui lòng nhập họ tên'), findsOneWidget);
    await tester.enterText(field('Họ và tên'), 'Khoa Nguyễn');
    await tester.enterText(field('Số điện thoại'), '0912345678');
    await tapOn(tester, button('Lưu thay đổi'));
    expect(find.text('Khoa Nguyễn'), findsOneWidget);
    await openTab(tester, 'Trang chủ');
    expect(find.text('Xin chào, Khoa Nguyễn'), findsOneWidget);
  });

  testWidgets('đổi mật khẩu: lỗi hiện dưới đúng ô', (tester) async {
    await pumpCustomer(tester, TestCustomerRepository());
    await openTab(tester, 'Tài khoản');
    await tapOn(tester, find.text('Đổi mật khẩu'));
    Future<void> submit(String current, String next, String confirm) async {
      await tester.enterText(field('Mật khẩu hiện tại'), current);
      await tester.enterText(field('Mật khẩu mới'), next);
      await tester.enterText(field('Nhập lại mật khẩu mới'), confirm);
      await tapOn(tester, button('Cập nhật mật khẩu'));
    }

    await submit('matkhaucu1', 'matkhaumoi2', 'khac');
    expect(find.text('Mật khẩu nhập lại không khớp'), findsOneWidget);
    await submit(
      SampleCustomerRepository.wrongPassword,
      'matkhaumoi2',
      'matkhaumoi2',
    );
    expect(find.text('Mật khẩu hiện tại không đúng'), findsOneWidget);
    await submit('matkhaucu1', 'matkhaumoi2', 'matkhaumoi2');
    expect(find.text('Tài khoản của tôi'), findsOneWidget);
  });

  testWidgets('thêm, đặt mặc định và xóa địa chỉ', (tester) async {
    final repository = TestCustomerRepository();
    await pumpCustomer(tester, repository);
    await openTab(tester, 'Tài khoản');
    await tapOn(tester, find.text('Địa chỉ giao hàng'));
    await tapOn(tester, button('Thêm địa chỉ'));
    await tapOn(tester, button('Lưu địa chỉ'));
    expect(find.text('Vui lòng nhập tên người nhận'), findsOneWidget);
    expect(repository.savedAddress, isNull);

    await tester.enterText(field('Họ và tên'), 'Lan');
    await tester.enterText(field('Số điện thoại'), '0912345678');
    await tester.enterText(field('Số nhà, tên đường'), '5 Pasteur');
    await tester.enterText(field('Tỉnh/thành phố'), 'TP.HCM');
    await tapOn(tester, find.byType(Switch));
    repository.nextError = const ApiException(
      code: 'VALIDATION_ERROR',
      message: 'Dữ liệu không hợp lệ.',
      statusCode: 400,
      fieldErrors: {'streetAddress': 'Địa chỉ không tồn tại'},
    );
    await tapOn(tester, button('Lưu địa chỉ'));
    expect(find.text('Địa chỉ không tồn tại'), findsOneWidget);
    await tapOn(tester, button('Lưu địa chỉ'));
    expect(find.text('5 Pasteur, TP.HCM'), findsOneWidget);
    expect(find.text('Mặc định'), findsOneWidget);

    await tapOn(tester, button('Xóa').first);
    await tapOn(tester, inDialog('Xóa địa chỉ'));
    expect(find.textContaining('2 Lê Lợi'), findsNothing);
    await goBack(tester);
    await openTab(tester, 'Trang chủ');
    expect(find.text('5 Pasteur, TP.HCM'), findsOneWidget);
  });
}
