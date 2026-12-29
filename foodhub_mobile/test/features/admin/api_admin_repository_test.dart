import 'package:flutter_test/flutter_test.dart';

import 'package:foodhub_mobile/core/exceptions/api_exception.dart';
import 'package:foodhub_mobile/features/admin/data/api/api_admin_repository.dart';
import 'package:foodhub_mobile/features/admin/data/models/admin_order.dart';
import 'package:foodhub_mobile/features/admin/data/models/admin_report.dart';
import 'package:foodhub_mobile/features/admin/data/models/admin_restaurant.dart';
import 'package:foodhub_mobile/features/admin/data/models/admin_user.dart';
import 'package:foodhub_mobile/features/admin/data/models/food_category.dart';
import 'package:foodhub_mobile/features/admin/data/models/voucher.dart';

import '../../support/fake_backend.dart';

const _orderJson = {
  'id': 'o1',
  'orderCode': 'FH1',
  'restaurantName': 'Phở',
  'customerName': 'Minh Anh',
  'status': 'CANCELLED',
  'paymentMethod': 'VNPAY',
  'paymentStatus': 'PAID',
  'totalAmount': 85000.0,
  'placedAt': '2026-12-29T03:00:00Z',
};

const _restaurantJson = {
  'restaurant': {
    'id': 'r1',
    'name': 'Phở',
    'description': null,
    'phone': null,
    'addressLine': '1 Pasteur',
    'ward': null,
    'district': 'Quận 1',
    'city': 'HCM',
    'openTime': '08:00:00',
    'closeTime': '22:30:00',
    'status': 'SUSPENDED',
    'ratingAvg': 4.5,
    'ratingCount': 2,
    'createdAt': '2026-12-01T00:00:00Z',
  },
  'ownerName': 'Chủ',
  'ownerEmail': 'a@test.vn',
  'ownerPhone': null,
  'statusReason': 'Hết hạn giấy phép',
};

const _shipperJson = {
  'userId': 'u1',
  'email': 'a@test.vn',
  'state': 'LOCKED',
  'statusReason': 'Vi phạm',
  'submittedAt': '2026-12-01T00:00:00Z',
  'profile': {
    'deliveryCount': 3,
    'info': {
      'fullName': 'Hùng',
      'phone': '0908123456',
      'identityNumber': '079012345678',
      'area': 'Quận 1',
      'vehicleName': 'Wave',
      'vehicleColor': 'Đỏ',
      'licensePlate': '59-X1 123.45',
      'licenseNumber': null,
    },
  },
};

const _voucherJson = {
  'id': 'v1',
  'restaurantId': null,
  'restaurantName': null,
  'code': 'GIAM10',
  'title': 'Giảm',
  'description': null,
  'discountType': 'PERCENTAGE',
  'discountValue': 10.0,
  'maxDiscountAmount': null,
  'minOrderAmount': 0.0,
  'usageLimit': null,
  'usageLimitPerUser': 1,
  'usedCount': 0,
  'startAt': '2026-12-01T00:00:00Z',
  'endAt': '2026-12-31T00:00:00Z',
  'isActive': true,
};

Object pageJson(Object item) => {
  'content': [item],
  'page': 1,
  'size': 10,
  'totalElements': 11,
};

void main() {
  late FakeBackend backend;
  late ApiAdminRepository repository;

  void reply(Reply Function() answer) {
    backend = FakeBackend((_) => answer());
    repository = ApiAdminRepository(backend.api);
  }

  test('gửi từ khóa, bộ lọc và trang cùng lúc, bỏ bộ lọc trống', () async {
    reply(() => okReply(pageJson(_orderJson)));
    final from = DateTime(2026, 12);
    final page = await repository.orders(
      keyword: 'FH1',
      status: OrderStatus.cancelled,
      from: from,
      page: 1,
    );
    expect(backend.requests.single.path, '/admin/orders');
    expect(backend.requests.single.queryParameters, {
      'keyword': 'FH1',
      'status': 'CANCELLED',
      'from': from.toUtc().toIso8601String(),
      'needsRefund': false,
      'page': 1,
      'size': 10,
    });
    expect(page.totalElements, 11);
    expect(page.content.single.needsRefund, isTrue);
    expect(page.content.single.totalAmount, 85000);
  });

  test('đọc nhà hàng, thiếu thông tin thì ghi "Chưa có"', () async {
    reply(() => okReply(_restaurantJson));
    final restaurant = await repository.lockRestaurant('r1', 'Lý do');
    expect(backend.requests.single.path, '/admin/restaurants/r1/lock');
    expect(backend.requests.single.data, {'reason': 'Lý do'});
    expect(restaurant.status, RestaurantStatus.suspended);
    expect(restaurant.statusReason, 'Hết hạn giấy phép');
    expect(restaurant.address, '1 Pasteur, Quận 1, HCM');
    expect((restaurant.openTime, restaurant.closeTime), ('08:00', '22:30'));
    expect(restaurant.ownerPhone, 'Chưa có');
  });

  test('trạng thái shipper khớp hai chiều với máy chủ', () async {
    reply(() => okReply(pageJson(_shipperJson)));
    final page = await repository.shippers(status: UserStatus.inactive);
    expect(backend.requests.single.queryParameters['status'], 'PENDING');
    expect(page.content.single.status, UserStatus.banned);
    expect(page.content.single.statusReason, 'Vi phạm');
    expect(page.content.single.deliveryCount, 3);
  });

  test('chỉ lấy khách hàng, và khóa tài khoản', () async {
    const customer = {
      'id': 'u1',
      'fullName': 'A',
      'email': 'a@test.vn',
      'phone': null,
      'status': 'BANNED',
      'createdAt': '2026-12-01T00:00:00Z',
      'orderCount': 2,
      'totalSpent': 100000.0,
    };
    reply(() => okReply(pageJson(customer)));
    await repository.customers();
    expect(backend.requests.single.queryParameters, {
      'role': 'CUSTOMER',
      'page': 0,
      'size': 10,
    });

    reply(() => okReply(customer));
    final locked = await repository.setCustomerStatus('u1', UserStatus.banned);
    expect(backend.requests.single.method, 'PATCH');
    expect(backend.requests.single.data, {'status': 'BANNED'});
    expect(locked.status, UserStatus.banned);
    expect(locked.totalSpent, 100000);
  });

  test('chi tiết đơn: giá món gồm cả tùy chọn', () async {
    reply(
      () => okReply({
        'order': {
          'summary': _orderJson,
          'subtotalAmount': 130000.0,
          'deliveryFee': 15000.0,
          'discountAmount': 0,
          'recipientName': 'A',
          'recipientPhone': '09',
          'deliveryAddress': 'HCM',
          'customerNote': null,
          'cancelReason': 'Hết món',
          'items': [
            {
              'productName': 'Phở',
              'quantity': 2,
              'unitPrice': 60000.0,
              'optionsPrice': 5000.0,
              'lineTotal': 130000.0,
              'options': [
                {'name': 'Thêm bánh'},
              ],
            },
          ],
        },
        'shipperName': null,
        'history': [
          {
            'fromStatus': null,
            'toStatus': 'PENDING',
            'note': null,
            'changedAt': '2026-12-29T03:00:00Z',
          },
        ],
      }),
    );
    final detail = await repository.markRefunded('o1');
    expect(backend.requests.single.path, '/admin/orders/o1/refund');
    expect(detail.items.single.lineTotal, 130000);
    expect(detail.items.single.options, ['Thêm bánh']);
    expect(detail.history.single.status, OrderStatus.pending);
  });

  test('đọc báo cáo theo tháng', () async {
    reply(
      () => okReply({
        'group': 'MONTH',
        'points': [
          {
            'start': '2026-12-01',
            'orders': 3,
            'delivered': 1,
            'cancelled': 1,
            'revenue': 75000.0,
          },
        ],
        'newCustomers': 2,
        'activeRestaurants': 1,
        'topRestaurants': [
          {'name': 'Phở', 'orders': 1, 'revenue': 75000.0},
        ],
        'topShippers': <Object>[],
      }),
    );
    final report = await repository.report(
      from: DateTime(2026, 12),
      to: DateTime(2027),
      group: ReportGroup.month,
    );
    expect(backend.requests.single.queryParameters['group'], 'MONTH');
    expect(report.points.single.start, DateTime(2026, 12));
    expect(report.revenue, 75000);
    expect(report.topRestaurants.single.revenue, 75000);
  });

  test('trùng tên danh mục hoặc mã voucher thì báo ngay tại ô nhập', () async {
    Matcher fieldError(String field) => throwsA(
      isA<ApiException>().having(
        (e) => e.fieldErrors,
        'fieldErrors',
        {field: 'Trùng'},
      ),
    );
    reply(() => errorReply(409, 'CATEGORY_EXISTS', 'Trùng'));
    await expectLater(
      repository.saveCategory(const FoodCategory(name: 'Phở')),
      fieldError('name'),
    );
    expect(backend.requests.single.method, 'POST');

    reply(() => errorReply(409, 'VOUCHER_CODE_EXISTS', 'Trùng'));
    await expectLater(
      repository.saveVoucher(
        Voucher(
          id: 'v1',
          code: 'GIAM10',
          title: 'Giảm',
          discountType: DiscountType.percentage,
          discountValue: 10,
          startAt: DateTime(2026, 12),
          endAt: DateTime(2027),
        ),
      ),
      fieldError('code'),
    );
    expect(backend.requests.single.method, 'PUT');
    expect(backend.requests.single.path, '/admin/vouchers/v1');
  });

  test('lọc và tắt voucher', () async {
    reply(() => okReply(pageJson(_voucherJson)));
    final page = await repository.vouchers(state: VoucherState.running);
    expect(backend.requests.single.queryParameters['state'], 'RUNNING');
    expect(page.content.single.discountType, DiscountType.percentage);
    expect(page.content.single.usageLimit, isNull);

    reply(() => okReply({..._voucherJson, 'isActive': false}));
    final off = await repository.setVoucherActive('v1', isActive: false);
    expect(backend.requests.single.data, {'active': false});
    expect(off.isActive, isFalse);
  });
}
