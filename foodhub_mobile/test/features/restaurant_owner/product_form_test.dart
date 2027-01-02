import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/core/exceptions/api_exception.dart';

import 'restaurant_test_support.dart';

void main() {
  Future<TestRestaurantRepository> openMenu(
    WidgetTester tester, {
    double textScale = 1,
  }) async {
    final repository = TestRestaurantRepository();
    await pumpRestaurant(tester, repository, textScale: textScale);
    await openTab(tester, 'Thực đơn');
    return repository;
  }

  testWidgets('báo lỗi dưới từng ô khi thiếu hoặc sai', (tester) async {
    final repository = await openMenu(tester);
    await tapOn(tester, button('Thêm món'));
    await tapOn(tester, button('Lưu món'));
    expect(find.text('Vui lòng nhập tên món'), findsOneWidget);
    expect(find.text('Vui lòng chọn danh mục'), findsOneWidget);
    expect(find.text('Vui lòng nhập giá bán'), findsOneWidget);

    await tester.enterText(field('Giá bán (đ)'), '50000');
    await tester.enterText(field('Giá ưu đãi (đ)'), '60000');
    await tapOn(tester, button('Lưu món'));
    expect(find.text('Không được lớn hơn giá bán'), findsOneWidget);
    expect(repository.savedProduct, isNull);
  });

  testWidgets('thêm món kèm nhóm size bắt buộc', (tester) async {
    final repository = await openMenu(tester, textScale: 1.5);
    await tapOn(tester, button('Thêm món'));
    await tester.enterText(field('Tên món'), '  Bún bò Huế ');
    await tapOn(tester, find.byType(DropdownButtonFormField<String>));
    await tapOn(tester, find.text('Phở').last);
    await tester.enterText(field('Giá bán (đ)'), '60000');

    await tapOn(tester, button('Thêm nhóm tùy chọn'));
    await tapOn(tester, button('Xong'));
    expect(find.text('Vui lòng nhập tên nhóm'), findsOneWidget);
    expect(find.text('Nhóm cần ít nhất một lựa chọn'), findsOneWidget);

    await tester.enterText(field('Tên nhóm'), 'Size');
    await tapOn(tester, find.byType(Switch).first);
    for (final (name, price) in const [('Tô vừa', '0'), ('Tô lớn', '15000')]) {
      await tapOn(tester, button('Thêm lựa chọn'));
      await tester.enterText(field('Tên lựa chọn'), name);
      await tester.enterText(field('Giá phụ thu (đ)'), price);
      await tapOn(tester, inDialog('Đồng ý'));
    }
    await tester.enterText(field('Chọn nhiều nhất'), '3');
    await tapOn(tester, button('Xong'));
    expect(find.text('Nhóm chỉ có 2 lựa chọn'), findsOneWidget);
    await tester.enterText(field('Chọn nhiều nhất'), '1');
    await tapOn(tester, button('Xong'));
    expect(find.text('Bắt buộc · chọn 1'), findsOneWidget);

    await tapOn(tester, button('Lưu món'));
    final saved = repository.savedProduct!;
    expect(saved.name, 'Bún bò Huế');
    expect(saved.categoryName, 'Phở');
    expect(saved.basePrice, 60000);
    expect(saved.salePrice, isNull);
    final group = saved.optionGroups.single;
    expect((group.isRequired, group.minSelect, group.maxSelect), (true, 1, 1));
    expect(group.options.map((option) => option.extraPrice), [0, 15000]);
    expect(find.text('Bún bò Huế'), findsOneWidget);
  });

  testWidgets('sửa món giữ id của tùy chọn; xóa nhóm phải xác nhận', (
    tester,
  ) async {
    final repository = await openMenu(tester);
    await tapOn(tester, button('Sửa').first);
    expect(
      find.widgetWithText(TextFormField, 'Phở bò tái nạm'),
      findsOneWidget,
    );

    await tapOn(tester, find.byTooltip('Xóa nhóm Topping'));
    await tapOn(tester, inDialog('Hủy'));
    expect(find.text('Topping'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Xóa nhóm Topping'));
    await tapOn(tester, inDialog('Xóa nhóm'));
    expect(find.text('Topping'), findsNothing);

    await tapOn(tester, find.byTooltip('Sửa nhóm Size'));
    await tapOn(tester, find.byTooltip('Sửa Tô lớn'));
    await tester.enterText(field('Giá phụ thu (đ)'), '20000');
    await tapOn(tester, inDialog('Đồng ý'));
    await tapOn(tester, find.byTooltip('Xóa Tô vừa'));
    await tapOn(tester, inDialog('Xóa'));
    await tapOn(tester, button('Xong'));
    await tapOn(tester, button('Lưu món'));

    final group = repository.savedProduct!.optionGroups.single;
    expect(group.id, 'size');
    expect(group.options.single.id, 'size-l');
    expect(group.options.single.extraPrice, 20000);
  });

  testWidgets('lỗi từ máy chủ hiện dưới ô và giữ nội dung đã nhập', (
    tester,
  ) async {
    final repository = await openMenu(tester);
    repository.saveError = const ApiException(
      code: 'VALIDATION_ERROR',
      message: 'Dữ liệu không hợp lệ',
      statusCode: 400,
      fieldErrors: {'name': 'Tên món đã được dùng'},
    );
    await tapOn(tester, button('Sửa').first);
    await tapOn(tester, button('Lưu món'));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Tên món đã được dùng'), findsOneWidget);
    await tester.enterText(field('Tên món'), 'Phở đặc biệt');
    await tapOn(tester, button('Lưu món'));
    expect(repository.savedProduct!.name, 'Phở đặc biệt');
  });

  testWidgets('tắt bán và xóa món từ danh sách', (tester) async {
    final repository = await openMenu(tester);
    await tapOn(tester, find.byType(Switch).first);
    await tapOn(tester, chip('Hết món'));
    expect(find.text('Phở bò tái nạm'), findsOneWidget);

    await tapOn(tester, button('Xóa').first);
    await tapOn(tester, inDialog('Hủy'));
    expect(repository.calls, isEmpty);
    await tapOn(tester, button('Xóa').first);
    await tapOn(tester, inDialog('Xóa món'));
    expect(repository.calls, ['delete product-1']);
    expect(find.text('Phở bò tái nạm'), findsNothing);
  });

  testWidgets('tìm và lọc món theo danh mục', (tester) async {
    await openMenu(tester);
    await tapOn(tester, chip('Đồ uống'));
    expect(find.text('Trà đào cam sả'), findsOneWidget);
    expect(find.text('Phở bò tái nạm'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'sấu');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Nước sấu đá'), findsOneWidget);
    expect(find.text('Trà đào cam sả'), findsNothing);
  });
}
