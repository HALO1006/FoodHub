import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/app/shells/customer_shell.dart';
import 'package:foodhub_mobile/app/theme.dart';
import 'package:foodhub_mobile/core/exceptions/api_exception.dart';
import 'package:foodhub_mobile/features/address/data/models/address.dart';
import 'package:foodhub_mobile/features/cart/data/models/cart.dart';
import 'package:foodhub_mobile/features/customer/data/sample/sample_customer_repository.dart';
import 'package:foodhub_mobile/features/home/data/models/home_data.dart';
import 'package:foodhub_mobile/features/notification/data/models/app_notification.dart';
import 'package:foodhub_mobile/features/order/data/models/checkout.dart';
import 'package:foodhub_mobile/features/order/data/models/customer_order.dart';
import 'package:foodhub_mobile/features/order/presentation/widgets/customer_order_card.dart';
import 'package:foodhub_mobile/features/restaurant/data/models/restaurant.dart';
import 'package:foodhub_mobile/features/review/data/models/review.dart';
import 'package:foodhub_mobile/shared/enums/order_status.dart';
import 'package:foodhub_mobile/shared/models/page_result.dart';

PageResult<T> _nothing<T>() =>
    PageResult(content: const [], page: 0, size: 10, totalElements: 0);

/// Dữ liệu mẫu trả lời ngay, ghi lại những gì giao diện gửi đi.
class TestCustomerRepository extends SampleCustomerRepository {
  TestCustomerRepository() : super(latency: Duration.zero);

  bool isEmpty = false;

  /// Lỗi máy chủ trả về cho lần đặt hàng hoặc lưu địa chỉ tiếp theo.
  ApiException? nextError;
  CheckoutRequest? placed;
  Address? savedAddress;
  final List<String> calls = [];

  void _throwNextError() {
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
  }

  @override
  Future<CustomerOrder> placeOrder(CheckoutRequest request) async {
    _throwNextError();
    placed = request;
    return super.placeOrder(request);
  }

  @override
  Future<Address> saveAddress(Address address) async {
    _throwNextError();
    return savedAddress = await super.saveAddress(address);
  }

  @override
  Future<CustomerOrder> cancelOrder(String id, String reason) {
    calls.add('cancel $id: $reason');
    return super.cancelOrder(id, reason);
  }

  @override
  Future<Review> submitReview(
    String orderId, {
    required int rating,
    required String comment,
  }) {
    calls.add('review $orderId: $rating $comment');
    return super.submitReview(orderId, rating: rating, comment: comment);
  }

  @override
  Future<HomeData> home() => isEmpty
      ? Future.value(
          const HomeData(
            promotions: [],
            categories: [],
            featured: [],
            suggested: [],
          ),
        )
      : super.home();

  @override
  Future<PageResult<CustomerOrder>> orders({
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
  Future<PageResult<Restaurant>> favorites({int page = 0}) =>
      isEmpty ? Future.value(_nothing()) : super.favorites(page: page);

  @override
  Future<PageResult<AppNotification>> notifications({
    bool unreadOnly = false,
    int page = 0,
  }) => isEmpty
      ? Future.value(_nothing())
      : super.notifications(unreadOnly: unreadOnly, page: page);

  @override
  Future<List<Address>> addresses() =>
      isEmpty ? Future.value([]) : super.addresses();
}

/// Thêm sẵn món vào giỏ trước khi mở app: 80.000đ mỗi phần ở nhà hàng đầu tiên.
Future<void> fillCart(
  WidgetTester tester,
  TestCustomerRepository repository, {
  int quantity = 1,
}) => tester.runAsync(
  () => repository.addToCart(
    CartItemRequest(
      productId: 'product-0-0-0',
      quantity: quantity,
      optionIds: const {'size-l'},
      note: 'Ít hành',
    ),
  ),
);

Future<void> pumpCustomer(
  WidgetTester tester,
  TestCustomerRepository repository, {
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
      home: CustomerShell(repository: repository),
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
  of: find.textContaining(label),
  matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
);

Finder inDialog(String label) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(label));

Finder field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

Finder chip(String label) => find.widgetWithText(ChoiceChip, label);

Finder inOrder(String restaurant, String label) => find.descendant(
  of: find
      .ancestor(
        of: find.text(restaurant),
        matching: find.byType(CustomerOrderCard),
      )
      .first,
  matching: button(label),
);
