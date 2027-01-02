import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/features/voucher/data/models/voucher.dart';
import 'package:foodhub_mobile/features/voucher/presentation/pages/voucher_form_page.dart';

import 'admin_test_support.dart';

void main() {
  Future<void> save(WidgetTester tester) =>
      tapOn(tester, find.text('Lưu voucher'));

  Future<Voucher> byCode(
    WidgetTester tester,
    TestAdminRepository repository,
    String code,
  ) async =>
      (await tester.runAsync(() => repository.vouchers(keyword: code)))!
          .content
          .single;

  /// Chọn ngày đang được đánh dấu sẵn trong lịch (hôm nay).
  Future<void> pickToday(WidgetTester tester, String label) async {
    await tapOn(
      tester,
      find
          .descendant(
            of: find
                .ancestor(of: find.text(label), matching: find.byType(Column))
                .first,
            matching: find.byType(InkWell),
          )
          .first,
    );
    await tapOn(tester, find.text('OK'));
  }

  testWidgets('an empty form shows an error under each required field', (
    tester,
  ) async {
    await pumpAdmin(tester, VoucherFormPage(repository: TestAdminRepository()));
    await save(tester);
    for (final error in [
      'Vui lòng nhập mã voucher',
      'Vui lòng nhập tên voucher',
      'Vui lòng nhập mức giảm',
      'Vui lòng chọn ngày bắt đầu',
      'Vui lòng chọn ngày kết thúc',
    ]) {
      expect(find.text(error), findsOneWidget, reason: error);
    }
  });

  testWidgets('a percentage over 100 is rejected but a fixed amount is not', (
    tester,
  ) async {
    await pumpAdmin(tester, VoucherFormPage(repository: TestAdminRepository()));
    await tester.enterText(field('Phần trăm giảm (%)'), '150');
    await save(tester);
    const error = 'Phần trăm giảm không được vượt quá 100';
    expect(find.text(error), findsOneWidget);

    await tapOn(tester, find.text('Số tiền (đ)'));
    expect(find.text('Giảm tối đa (đ)'), findsNothing);
    await save(tester);
    expect(find.text(error), findsNothing);
  });

  testWidgets('the usage limit cannot go below what was already used', (
    tester,
  ) async {
    final repository = TestAdminRepository();
    final voucher = await byCode(tester, repository, 'THANKYOU25');
    await pumpAdmin(
      tester,
      VoucherFormPage(repository: repository, voucher: voucher),
    );
    await tester.enterText(field('Tổng số lượt'), '10');
    await save(tester);
    expect(find.text('Không được ít hơn 3420 lượt đã dùng'), findsOneWidget);
  });

  testWidgets('a voucher that ends before it starts is rejected', (
    tester,
  ) async {
    final repository = TestAdminRepository();
    final upcoming = await byCode(tester, repository, 'TET2027');
    await pumpAdmin(
      tester,
      VoucherFormPage(repository: repository, voucher: upcoming),
    );
    // Ngày bắt đầu ở tương lai, ngày kết thúc lùi về trước đó.
    final started = Voucher(
      id: upcoming.id,
      code: upcoming.code,
      title: upcoming.title,
      discountType: upcoming.discountType,
      discountValue: upcoming.discountValue,
      startAt: upcoming.endAt,
      endAt: upcoming.startAt,
    );
    await tester.pumpWidget(const SizedBox());
    await pumpAdmin(
      tester,
      VoucherFormPage(repository: repository, voucher: started),
    );
    await save(tester);
    expect(
      find.text('Ngày kết thúc không được trước ngày bắt đầu'),
      findsOneWidget,
    );
  });

  testWidgets('a duplicate code is reported under the field, then saved', (
    tester,
  ) async {
    final repository = await pumpShell(tester);
    await openSection(tester, 'Voucher');
    await tapOn(tester, find.text('Thêm voucher'));

    await tester.enterText(field('Mã voucher'), 'thankyou25');
    await tester.enterText(field('Tên voucher'), 'Mã mới');
    await tester.enterText(field('Phần trăm giảm (%)'), '10');
    // Bắt đầu và kết thúc cùng một ngày vẫn hợp lệ.
    await pickToday(tester, 'Ngày bắt đầu');
    await pickToday(tester, 'Ngày kết thúc');
    await save(tester);
    expect(
      find.descendant(
        of: field('Mã voucher'),
        matching: find.text('Mã giảm giá đã tồn tại'),
      ),
      findsOneWidget,
    );

    await tester.enterText(field('Mã voucher'), 'moi10');
    await tester.pumpAndSettle();
    await save(tester);
    expect(find.text('Đã lưu mã MOI10'), findsOneWidget);
    expect(find.text('Lưu voucher'), findsNothing);
    final saved = await byCode(tester, repository, 'MOI10');
    expect(saved.discountValue, 10);
    expect(saved.stateAt(DateTime.now()), VoucherState.running);
  });
}
