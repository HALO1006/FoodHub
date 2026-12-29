import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/app/shells/admin_shell.dart';
import 'package:foodhub_mobile/app/theme.dart';
import 'package:foodhub_mobile/core/exceptions/api_exception.dart';
import 'package:foodhub_mobile/features/admin/data/models/admin_restaurant.dart';
import 'package:foodhub_mobile/features/admin/data/models/admin_user.dart';
import 'package:foodhub_mobile/shared/models/page_result.dart';
import 'package:foodhub_mobile/features/admin/data/sample/sample_admin_repository.dart';

const phone = Size(390, 844);
const desktop = Size(1280, 800);

/// Dữ liệu mẫu trả lời ngay; [failing] mô phỏng mất mạng khi tải danh sách.
class TestAdminRepository extends SampleAdminRepository {
  TestAdminRepository() : super(latency: Duration.zero);

  bool failing = false;
  String? rejectReason;

  @override
  Future<PageResult<Customer>> customers({
    String keyword = '',
    UserStatus? status,
    int page = 0,
  }) {
    if (failing) {
      throw const ApiException(
        code: ApiException.networkCode,
        message: 'Không có kết nối mạng',
      );
    }
    return super.customers(keyword: keyword, status: status, page: page);
  }

  @override
  Future<AdminRestaurant> rejectRestaurant(String id, String reason) {
    rejectReason = reason;
    return super.rejectRestaurant(id, reason);
  }
}

Future<void> pumpAdmin(
  WidgetTester tester,
  Widget home, {
  Size size = phone,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

Future<TestAdminRepository> pumpShell(
  WidgetTester tester, {
  Size size = phone,
}) async {
  final repository = TestAdminRepository();
  await pumpAdmin(tester, AdminShell(repository: repository), size: size);
  return repository;
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Mở một mục trên thanh dưới, hoặc trong "Thêm".
Future<void> openSection(WidgetTester tester, String label) async {
  final bar = find.byType(NavigationBar);
  final onBar = find.descendant(of: bar, matching: find.text(label));
  if (onBar.evaluate().isEmpty) {
    await tapOn(tester, find.descendant(of: bar, matching: find.text('Thêm')));
    await tapOn(tester, find.widgetWithText(ListTile, label));
  } else {
    await tapOn(tester, onBar);
  }
}

Finder field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);
