class ProductCardData {
  const ProductCardData({
    required this.id,
    required this.restaurantId,
    required this.restaurantName,
    required this.restaurantRating,
    required this.restaurantRatingCount,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.basePrice,
    required this.price,
    required this.preparationMinutes,
    required this.soldCount,
  });

  factory ProductCardData.fromJson(Map<String, dynamic> json) =>
      ProductCardData(
        id: json['id'] as String,
        restaurantId: json['restaurantId'] as String,
        restaurantName: json['restaurantName'] as String,
        restaurantRating: json['restaurantRating'] as num,
        restaurantRatingCount: json['restaurantRatingCount'] as int,
        name: json['name'] as String,
        description: json['description'] as String?,
        imageUrl: json['imageUrl'] as String?,
        basePrice: json['basePrice'] as num,
        price: json['price'] as num,
        preparationMinutes: json['preparationMinutes'] as int,
        soldCount: json['soldCount'] as int,
      );

  final String id;
  final String restaurantId;
  final String restaurantName;
  final num restaurantRating;
  final int restaurantRatingCount;
  final String name;
  final String? description;
  final String? imageUrl;
  final num basePrice;
  final num price;
  final int preparationMinutes;
  final int soldCount;

  bool get onSale => price < basePrice;

  int get discountPercent => ((basePrice - price) * 100 / basePrice).round();
}

class VoucherCardData {
  const VoucherCardData({
    required this.code,
    required this.title,
    required this.isPercentage,
    required this.value,
    required this.maxDiscount,
    required this.minOrder,
    required this.endAt,
  });

  factory VoucherCardData.fromJson(Map<String, dynamic> json) =>
      VoucherCardData(
        code: json['code'] as String,
        title: json['title'] as String,
        isPercentage: json['discountType'] == 'PERCENTAGE',
        value: json['discountValue'] as num,
        maxDiscount: json['maxDiscountAmount'] as num?,
        minOrder: json['minOrderAmount'] as num,
        endAt: DateTime.parse(json['endAt'] as String).toLocal(),
      );

  final String code;
  final String title;
  final bool isPercentage;
  final num value;
  final num? maxDiscount;
  final num minOrder;
  final DateTime endAt;
}

class AssistantMessage {
  const AssistantMessage({
    required this.content,
    required this.fromUser,
    required this.time,
    this.products = const [],
    this.vouchers = const [],
  });

  factory AssistantMessage.fromJson(Map<String, dynamic> json) {
    final cards = (json['cards'] as List).cast<Map<String, dynamic>>();
    return AssistantMessage(
      content: json['content'] as String,
      fromUser: json['sender'] == 'USER',
      time: DateTime.parse(json['createdAt'] as String).toLocal(),
      products: [
        for (final card in cards)
          if (card['product'] case final Map<String, dynamic> product)
            ProductCardData.fromJson(product),
      ],
      vouchers: [
        for (final card in cards)
          if (card['voucher'] case final Map<String, dynamic> voucher)
            VoucherCardData.fromJson(voucher),
      ],
    );
  }

  final String content;
  final bool fromUser;
  final DateTime time;
  final List<ProductCardData> products;
  final List<VoucherCardData> vouchers;
}

class AssistantChat {
  const AssistantChat({
    required this.messages,
    required this.available,
    required this.remainingToday,
  });

  factory AssistantChat.fromJson(Map<String, dynamic> json) => AssistantChat(
    messages: [
      for (final item in json['messages'] as List)
        AssistantMessage.fromJson(item as Map<String, dynamic>),
    ],
    available: json['available'] as bool,
    remainingToday: json['remainingToday'] as int,
  );

  final List<AssistantMessage> messages;

  /// Máy chủ đã cấu hình trợ lý hay chưa.
  final bool available;
  final int remainingToday;
}

class AssistantAnswer {
  const AssistantAnswer({required this.answer, required this.remainingToday});

  factory AssistantAnswer.fromJson(Map<String, dynamic> json) =>
      AssistantAnswer(
        answer: AssistantMessage.fromJson(
          json['answer'] as Map<String, dynamic>,
        ),
        remainingToday: json['remainingToday'] as int,
      );

  final AssistantMessage answer;
  final int remainingToday;
}
