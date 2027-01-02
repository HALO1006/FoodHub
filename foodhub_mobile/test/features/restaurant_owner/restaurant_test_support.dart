import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/app/shells/restaurant_shell.dart';
import 'package:foodhub_mobile/app/theme.dart';
import 'package:foodhub_mobile/core/exceptions/api_exception.dart';
import 'package:foodhub_mobile/features/product/data/models/product.dart';
import 'package:foodhub_mobile/features/restaurant_owner/data/models/restaurant_order.dart';
import 'package:foodhub_mobile/features/restaurant_owner/data/models/restaurant_profile.dart';
import 'package:foodhub_mobile/features/restaurant_owner/data/models/restaurant_stats.dart';
import 'package:foodhub_mobile/features/restaurant_owner/data/sample/sample_restaurant_owner_repository.dart';
import 'package:foodhub_mobile/features/restaurant_owner/presentation/widgets/restaurant_order_card.dart';
import 'package:foodhub_mobile/features/voucher/data/models/voucher.dart';
import 'package:foodhub_mobile/shared/enums/order_status.dart';
import 'package:foodhub_mobile/shared/models/page_result.dart';
import 'package:foodhub_mobile/shared/models/report_series.dart';

PageResult<T> _nothing<T>() =>
    PageResult(content: const [], page: 0, size: 10, totalElements: 0);

/// Dữ liệu mẫu trả lời ngay, ghi lại những gì giao diện gửi đi.
class TestRestaurantRepository extends SampleRestaurantOwnerRepository {
  TestRestaurantRepository({super.application}) : super(latency: Duration.zero);

  bool isEmpty = false;

  /// Lỗi máy chủ trả về cho lần lưu món tiếp theo.
  ApiException? saveError;
  Product? savedProduct;
  RestaurantInfo? submitted;
  final List<String> calls = [];

  @override
  Future<RestaurantProfile> submitApplication(RestaurantInfo info) {
    submitted = info;
    return super.submitApplication(info);
  }

  @override
  Future<Product> saveProduct(Product product) async {
    final error = saveError;
    saveError = null;
    if (error != null) throw error;
    return savedProduct = await super.saveProduct(product);
  }

  @override
  Future<void> deleteProduct(String id) {
    calls.add('delete $id');
    return super.deleteProduct(id);
  }

  @override
  Future<RestaurantOrder> rejectOrder(String id, String reason) {
    calls.add('reject $id: $reason');
    return super.rejectOrder(id, reason);
  }

  @override
  Future<RestaurantDashboard> dashboard() => isEmpty
      ? Future.value(
          const RestaurantDashboard(
            isOpen: false,
            pending: 0,
            preparing: 0,
            completedToday: 0,
            revenueToday: 0,
            newOrders: [],
          ),
        )
      : super.dashboard();

  @override
  Future<PageResult<Product>> products({
    String keyword = '',
    String? categoryId,
    bool? isAvailable,
    int page = 0,
  }) => isEmpty
      ? Future.value(_nothing())
      : super.products(
          keyword: keyword,
          categoryId: categoryId,
          isAvailable: isAvailable,
          page: page,
        );

  @override
  Future<PageResult<RestaurantOrder>> orders({
    String keyword = '',
    OrderStatus? status,
    DateTime? from,
    DateTime? to,
    int page = 0,
  }) => isEmpty
      ? Future.value(_nothing())
      : super.orders(
          keyword: keyword,
          status: status,
          from: from,
          to: to,
          page: page,
        );

  @override
  Future<RestaurantReport> report({
    required DateTime from,
    required DateTime to,
    required ReportGroup group,
  }) => isEmpty
      ? Future.value(
          RestaurantReport(
            group: group,
            points: const [],
            topProducts: const [],
          ),
        )
      : super.report(from: from, to: to, group: group);

  @override
  Future<PageResult<Voucher>> vouchers({
    String keyword = '',
    VoucherState? state,
    int page = 0,
  }) => isEmpty
      ? Future.value(_nothing())
      : super.vouchers(keyword: keyword, state: state, page: page);
}

Future<void> pumpRestaurant(
  WidgetTester tester,
  TestRestaurantRepository repository, {
  Size size = const Size(360, 720),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: RestaurantShell(repository: repository),
    ),
  );
  await tester.pumpAndSettle();
}

/// Chờ thông báo trước đó tự ẩn rồi mới bấm, vì thông báo nổi có thể che nút phía dưới.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, String label) => tapOn(
  tester,
  find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
);

Future<void> goBack(WidgetTester tester) =>
    tapOn(tester, find.byType(BackButton));

Finder button(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
);

Finder inDialog(String label) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(label));

Finder field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

Finder chip(String label) => find.widgetWithText(ChoiceChip, label);

Finder orderCard(String code) => find.ancestor(
  of: find.text(code),
  matching: find.byType(RestaurantOrderCard),
);

Finder inOrder(String code, String label) =>
    find.descendant(of: orderCard(code), matching: button(label));
