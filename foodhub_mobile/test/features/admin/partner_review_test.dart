import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/features/admin/data/models/admin_restaurant.dart';
import 'package:foodhub_mobile/features/admin/data/models/admin_user.dart';

import 'admin_test_support.dart';

void main() {
  Future<int> pendingRestaurants(TestAdminRepository repository) async =>
      (await repository.restaurants(status: RestaurantStatus.pending))
          .totalElements;

  Future<TestAdminRepository> openPending(
    WidgetTester tester,
    String section,
  ) async {
    final repository = await pumpShell(tester);
    await openSection(tester, section);
    await tapOn(tester, find.text('Hồ sơ chờ duyệt'));
    return repository;
  }

  testWidgets('approving a restaurant removes it from the pending list', (
    tester,
  ) async {
    final repository = await openPending(tester, 'Nhà hàng');
    expect(find.text('Phở Thìn Lò Đúc'), findsOneWidget);

    await tapOn(tester, find.text('Phê duyệt').first);
    expect(find.text('Phê duyệt nhà hàng?'), findsOneWidget);
    await tapOn(tester, find.widgetWithText(TextButton, 'Phê duyệt'));

    expect(find.text('Đã duyệt Phở Thìn Lò Đúc'), findsOneWidget);
    expect(find.text('Phở Thìn Lò Đúc'), findsNothing);
    expect(await tester.runAsync(() => pendingRestaurants(repository)), 3);
  });

  testWidgets('cancelling the dialog keeps the application pending', (
    tester,
  ) async {
    await openPending(tester, 'Nhà hàng');
    await tapOn(tester, find.text('Phê duyệt').first);
    await tapOn(tester, find.text('Hủy'));
    expect(find.text('Phở Thìn Lò Đúc'), findsOneWidget);
  });

  testWidgets('rejecting requires a reason and shows it in the profile', (
    tester,
  ) async {
    final repository = await openPending(tester, 'Nhà hàng');
    await tapOn(tester, find.text('Phở Thìn Lò Đúc'));
    expect(find.text('Chủ sở hữu'), findsOneWidget);

    await tapOn(tester, find.widgetWithText(OutlinedButton, 'Từ chối'));
    await tapOn(tester, find.widgetWithText(TextButton, 'Từ chối'));
    expect(find.text('Vui lòng nhập lý do'), findsOneWidget);
    expect(repository.rejectReason, isNull);

    await tester.enterText(find.byType(TextFormField), '  Thiếu giấy phép ');
    await tapOn(tester, find.widgetWithText(TextButton, 'Từ chối'));
    expect(repository.rejectReason, 'Thiếu giấy phép');
    expect(find.text('Lý do: Thiếu giấy phép'), findsOneWidget);
    expect(find.text('Mở khóa nhà hàng'), findsOneWidget);
  });

  testWidgets('a pending shipper shows the vehicle and can be approved', (
    tester,
  ) async {
    final repository = await openPending(tester, 'Shipper');
    final first = (await tester.runAsync(
      () => repository.shippers(status: UserStatus.inactive),
    ))!.content.first;
    await tapOn(tester, find.text(first.fullName));
    expect(find.text('Thông tin xe'), findsOneWidget);
    expect(find.text(first.licensePlate), findsOneWidget);

    await tapOn(tester, find.widgetWithText(FilledButton, 'Phê duyệt'));
    await tapOn(tester, find.widgetWithText(TextButton, 'Phê duyệt'));
    expect(find.text('Đang hoạt động'), findsOneWidget);
    expect(find.text('Khóa shipper'), findsOneWidget);
  });
}
