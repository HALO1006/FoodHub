import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:foodhub_mobile/app/app.dart';
import 'package:foodhub_mobile/core/utils/formatters.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_backend.dart';

Map<String, dynamic> message(
  String sender,
  String content, [
  List<Map<String, dynamic>> cards = const [],
]) => {
  'id': 'm',
  'sender': sender,
  'content': content,
  'cards': cards,
  'createdAt': '2026-12-01T04:42:00Z',
};

Map<String, dynamic> productCard(String id, String name) => {
  'product': {
    'id': id,
    'restaurantId': 'r1',
    'restaurantName': 'Phở Thìn',
    'restaurantRating': 4.8,
    'restaurantRatingCount': 120,
    'name': name,
    'description': 'Nước dùng ninh xương 24h',
    'imageUrl': null,
    'basePrice': 75000,
    'price': 65000.0,
    'preparationMinutes': 15,
    'soldCount': 30,
  },
};

const Map<String, dynamic> voucherCard = {
  'voucher': {
    'code': 'THANKYOU25',
    'title': 'Mẹo tiết kiệm trưa nay',
    'discountType': 'FIXED_AMOUNT',
    'discountValue': 25000,
    'maxDiscountAmount': null,
    'minOrderAmount': 60000,
    'endAt': '2026-12-31T00:00:00Z',
  },
};

Reply chatReply({
  List<Map<String, dynamic>> messages = const [],
  bool available = true,
  int remaining = 5,
}) => okReply({
  'messages': messages,
  'available': available,
  'remainingToday': remaining,
  'dailyLimit': 20,
});

Reply answerReply(String text, [int remaining = 4]) => okReply({
  'question': message('USER', 'q'),
  'answer': message('ASSISTANT', text),
  'remainingToday': remaining,
});

Reply cartReply(int count, num subtotal) => okReply({
  'restaurantId': count == 0 ? null : 'r1',
  'itemCount': count,
  'subtotal': subtotal,
});

Future<FakeBackend> openAssistant(
  WidgetTester tester, {
  required Reply Function() onLoad,
  Reply Function(String question)? onAsk,
  Reply Function(String method, String path, Object? body)? other,
  Size size = const Size(390, 1400),
  List<String> roles = const ['CUSTOMER'],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final user = {...userJson, 'roles': roles};
  final backend = FakeBackend(
    (r) => switch ((r.path, r.method)) {
      ('/users/me', _) => okReply(user),
      ('/assistant/messages', 'POST') => onAsk!(
        (r.data as Map)['content'] as String,
      ),
      ('/assistant/messages', 'DELETE') => okReply(null),
      ('/assistant/messages', _) => onLoad(),
      _ => other!(r.method, r.path, r.data),
    },
    stored: jsonEncode(sessionJson(1)),
  );
  await tester.pumpWidget(
    FoodHubApp(authController: backend.auth, apiClient: backend.api),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Trợ lý AI'));
  await tester.pumpAndSettle();
  return backend;
}

Future<void> send(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.byTooltip('Gửi'));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('formatters', () {
    expect(formatMoney(65000.0), '65.000đ');
    expect(formatMoney(1234567), '1.234.567đ');
    expect(formatMoney(0), '0đ');
    final now = DateTime(2026, 12, 1, 0, 5);
    expect(formatDay(DateTime(2026, 12, 1), now: now), 'Hôm nay');
    expect(formatDay(DateTime(2026, 11, 30, 23), now: now), 'Hôm qua');
    expect(formatDay(DateTime(2026, 11, 2), now: now), '02/11/2026');
  });

  group('chat', () {
    testWidgets('a suggestion is asked and answered', (tester) async {
      final asked = <String>[];
      await openAssistant(
        tester,
        onLoad: chatReply,
        onAsk: (q) {
          asked.add(q);
          return answerReply('Đơn đang được giao.');
        },
      );
      await tap(tester, find.text('Đơn hàng của tôi đến đâu rồi?'));
      expect(asked, ['Đơn hàng của tôi đến đâu rồi?']);
      expect(find.text('Đơn đang được giao.'), findsOneWidget);
      expect(find.textContaining('Còn 4 câu'), findsOneWidget);
    });

    testWidgets('history is shown and blank input is not sent', (tester) async {
      final backend = await openAssistant(
        tester,
        onLoad: () => chatReply(
          messages: [message('USER', 'Cũ'), message('ASSISTANT', 'Trả lời cũ')],
        ),
      );
      expect(find.text('Trả lời cũ'), findsOneWidget);
      await send(tester, '   ');
      expect(backend.requests.where((r) => r.method == 'POST'), isEmpty);
    });

    testWidgets('a failure can be retried without duplicating the question', (
      tester,
    ) async {
      var fail = true;
      await openAssistant(
        tester,
        onLoad: chatReply,
        onAsk: (_) => fail
            ? errorReply(503, 'ASSISTANT_BUSY', 'Trợ lý đang bận')
            : answerReply('Được rồi'),
      );
      await send(tester, 'Câu hỏi');
      expect(find.text('Trợ lý đang bận'), findsOneWidget);
      fail = false;
      await tap(tester, find.text('Thử lại'));
      expect(find.text('Câu hỏi'), findsOneWidget);
      expect(find.text('Được rồi'), findsOneWidget);
      expect(find.text('Trợ lý đang bận'), findsNothing);
    });

    testWidgets('the daily limit stops further questions', (tester) async {
      await openAssistant(
        tester,
        onLoad: chatReply,
        onAsk: (_) => errorReply(429, 'ASSISTANT_LIMIT_REACHED', 'Hết lượt'),
      );
      await send(tester, 'Câu hỏi');
      expect(find.textContaining('dùng hết lượt'), findsOneWidget);
      expect(find.text('Thử lại'), findsNothing);
    });

    testWidgets('an unconfigured server is explained', (tester) async {
      await openAssistant(tester, onLoad: () => chatReply(available: false));
      expect(find.textContaining('chưa được bật'), findsOneWidget);
      expect(find.textContaining('Không hoạt động'), findsOneWidget);
    });

    testWidgets('clearing asks first', (tester) async {
      final backend = await openAssistant(
        tester,
        onLoad: () => chatReply(messages: [message('USER', 'Cũ')]),
      );
      await tap(tester, find.byTooltip('Thêm'));
      await tap(tester, find.text('Xóa cuộc trò chuyện'));
      expect(backend.requests.where((r) => r.method == 'DELETE'), isEmpty);
      await tap(tester, find.text('Xóa'));
      expect(backend.requests.where((r) => r.method == 'DELETE').length, 1);
      expect(find.text('Cũ'), findsNothing);
    });

    testWidgets('a load failure can be retried', (tester) async {
      var fail = true;
      await openAssistant(
        tester,
        onLoad: () => fail
            ? errorReply(500, 'INTERNAL_ERROR', 'Lỗi hệ thống')
            : chatReply(),
      );
      expect(find.text('Lỗi hệ thống'), findsOneWidget);
      fail = false;
      await tap(tester, find.text('Thử lại'));
      expect(find.text('FoodBot AI'), findsOneWidget);
    });
  });

  group('cards', () {
    Reply withCards() => chatReply(
      messages: [
        message('USER', 'Gợi ý?'),
        message('ASSISTANT', 'Mời bạn.', [
          productCard('p1', 'Phở bò'),
          productCard('p2', 'Cơm tấm'),
          voucherCard,
        ]),
      ],
    );

    testWidgets('a plain product goes straight to the cart', (tester) async {
      Object? added;
      await openAssistant(
        tester,
        onLoad: withCards,
        other: (method, path, body) {
          if (method == 'GET') return okReply({'optionGroups': <Object>[]});
          added = body;
          return cartReply(1, 65000);
        },
      );
      expect(find.text('-13%'), findsOneWidget);
      expect(find.text('65.000đ'), findsNWidgets(2));
      await tap(tester, find.text('Thêm vào giỏ').first);
      expect(added, {
        'productId': 'p1',
        'quantity': 1,
        'optionIds': <String>[],
        'replaceCart': false,
      });
      expect(find.textContaining('Giỏ hàng có 1 món'), findsOneWidget);
    });

    testWidgets('required options must be chosen', (tester) async {
      Map<String, dynamic>? added;
      await openAssistant(
        tester,
        onLoad: withCards,
        other: (method, path, body) {
          if (method == 'GET') {
            Map<String, dynamic> option(String id, String name, num extra) => {
              'id': id,
              'name': name,
              'extraPrice': extra,
              'isAvailable': true,
            };
            return okReply({
              'optionGroups': [
                {
                  'id': 'g',
                  'name': 'Size',
                  'isRequired': true,
                  'minSelect': 0,
                  'maxSelect': 1,
                  'options': [option('s', 'Nhỏ', 0), option('l', 'Lớn', 10000)],
                },
              ],
            });
          }
          added = body as Map<String, dynamic>;
          return cartReply(1, 75000);
        },
      );
      await tap(tester, find.text('Thêm vào giỏ').first);
      await tap(tester, find.text('Thêm vào giỏ · 65.000đ'));
      expect(added, isNull);
      await tap(tester, find.text('Nhỏ'));
      await tap(tester, find.textContaining('Lớn'));
      await tap(tester, find.text('Thêm vào giỏ · 75.000đ'));
      expect(added!['optionIds'], ['l']);
    });

    testWidgets('another restaurant in the cart needs confirmation', (
      tester,
    ) async {
      final posts = <Map<String, dynamic>>[];
      await openAssistant(
        tester,
        onLoad: withCards,
        other: (method, path, body) {
          if (method == 'GET') return okReply({'optionGroups': <Object>[]});
          posts.add(body as Map<String, dynamic>);
          return body['replaceCart'] == true
              ? cartReply(1, 65000)
              : errorReply(409, 'CART_RESTAURANT_CONFLICT', 'x');
        },
      );
      await tap(tester, find.text('Thêm vào giỏ').first);
      await tap(tester, find.text('Giữ lại'));
      expect(posts.length, 1);
      await tap(tester, find.text('Thêm vào giỏ').first);
      await tap(tester, find.text('Thay giỏ hàng'));
      expect(posts.last['replaceCart'], true);
    });

    testWidgets('a voucher is checked against the cart', (tester) async {
      var cart = cartReply(0, 0);
      await openAssistant(
        tester,
        onLoad: withCards,
        other: (method, path, body) =>
            path == '/cart' ? cart : okReply({'discountAmount': 25000}),
      );
      await tap(tester, find.text('Kiểm tra với giỏ hàng'));
      expect(find.textContaining('Giỏ hàng đang trống'), findsOneWidget);
      cart = cartReply(1, 65000);
      await tap(tester, find.text('Kiểm tra với giỏ hàng'));
      expect(
        find.textContaining('65.000đ - 25.000đ = 40.000đ'),
        findsOneWidget,
      );
    });

    testWidgets('only customers get buying buttons', (tester) async {
      await openAssistant(tester, onLoad: withCards, roles: ['SHIPPER']);
      expect(find.text('Thêm vào giỏ'), findsNothing);
      expect(find.text('Kiểm tra với giỏ hàng'), findsNothing);
      expect(find.text('Xem quán'), findsNWidgets(2));
    });

    testWidgets('restaurant details open in a sheet', (tester) async {
      await openAssistant(
        tester,
        onLoad: withCards,
        other: (_, _, _) => okReply({
          'name': 'Phở Thìn Lò Đúc',
          'description': null,
          'addressLine': '13 Lò Đúc',
          'city': 'Hà Nội',
          'openTime': '08:00:00',
          'closeTime': '22:00:00',
          'acceptingOrders': true,
          'ratingAvg': 4.8,
          'ratingCount': 120,
        }),
      );
      await tap(tester, find.text('Xem quán').first);
      expect(find.text('13 Lò Đúc, Hà Nội'), findsOneWidget);
      expect(find.text('08:00 - 22:00'), findsOneWidget);
    });

    testWidgets('fits a small phone', (tester) async {
      await openAssistant(
        tester,
        onLoad: withCards,
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
