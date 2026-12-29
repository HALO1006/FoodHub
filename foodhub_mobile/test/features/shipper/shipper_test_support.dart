import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodhub_mobile/app/shells/shipper_shell.dart';
import 'package:foodhub_mobile/app/theme.dart';
import 'package:foodhub_mobile/features/shipper/data/models/delivery.dart';
import 'package:foodhub_mobile/features/shipper/data/models/shipper_profile.dart';
import 'package:foodhub_mobile/features/shipper/data/models/shipper_stats.dart';
import 'package:foodhub_mobile/features/shipper/data/sample/sample_shipper_repository.dart';
import 'package:foodhub_mobile/features/shipper/presentation/widgets/delivery_card.dart';
import 'package:foodhub_mobile/shared/models/page_result.dart';

/// Dữ liệu mẫu trả lời ngay, có thể giả lập danh sách trống và từ chối quyền vị trí.
class TestShipperRepository extends SampleShipperRepository {
  TestShipperRepository({super.application}) : super(latency: Duration.zero);

  bool isEmpty = false;
  bool allowLocation = true;
  String? failReason;
  ShipperInfo? submitted;

  static const _noDeliveries = PageResult<Delivery>(
    content: [],
    page: 0,
    size: 10,
    totalElements: 0,
  );

  @override
  Future<PageResult<Delivery>> availableTasks({int page = 0}) =>
      isEmpty ? Future.value(_noDeliveries) : super.availableTasks(page: page);

  @override
  Future<PageResult<Delivery>> history({
    DeliveryStatus? status,
    DateTime? from,
    DateTime? to,
    int page = 0,
  }) => isEmpty
      ? Future.value(_noDeliveries)
      : super.history(status: status, from: from, to: to, page: page);

  @override
  Future<EarningsReport> earnings(EarningsPeriod period) => isEmpty
      ? Future.value(
          EarningsReport(
            period: period,
            points: [
              EarningsPoint(start: DateTime(2026), deliveries: 0, amount: 0),
            ],
          ),
        )
      : super.earnings(period);

  @override
  Future<bool> requestLocationPermission() =>
      allowLocation ? super.requestLocationPermission() : Future.value(false);

  @override
  Future<Delivery> fail(String id, String reason) {
    failReason = reason;
    return super.fail(id, reason);
  }

  @override
  Future<ShipperProfile> submitApplication(ShipperInfo info) {
    submitted = info;
    return super.submitApplication(info);
  }
}

Future<void> pumpShipper(
  WidgetTester tester,
  TestShipperRepository repository, {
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
      home: ShipperShell(repository: repository),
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

/// Nút nhận đơn trong thẻ của đơn [orderCode].
Finder acceptButton(String orderCode) => find.descendant(
  of: find.ancestor(
    of: find.text(orderCode),
    matching: find.byType(DeliveryCard),
  ),
  matching: button('Nhận đơn'),
);
