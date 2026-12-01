class Restaurant {
  const Restaurant({
    required this.name,
    required this.description,
    required this.address,
    required this.hours,
    required this.acceptingOrders,
    required this.rating,
    required this.ratingCount,
  });

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    String? hour(Object? value) => value?.toString().substring(0, 5);
    final open = hour(json['openTime']);
    final close = hour(json['closeTime']);
    return Restaurant(
      name: json['name'] as String,
      description: json['description'] as String?,
      address: [
        json['addressLine'],
        json['ward'],
        json['district'],
        json['city'],
      ].whereType<String>().where((part) => part.isNotEmpty).join(', '),
      hours: open == null || close == null ? null : '$open - $close',
      acceptingOrders: json['acceptingOrders'] as bool,
      rating: json['ratingAvg'] as num,
      ratingCount: json['ratingCount'] as int,
    );
  }

  final String name;
  final String? description;
  final String address;
  final String? hours;
  final bool acceptingOrders;
  final num rating;
  final int ratingCount;
}
