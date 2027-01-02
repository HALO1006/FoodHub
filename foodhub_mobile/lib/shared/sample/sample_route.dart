import 'dart:math';

import '../models/delivery_route.dart';

/// Tuyến đường mẫu đi qua lần lượt các điểm [stops], bắt đầu từ shipper.
DeliveryRoute sampleRoute(
  List<GeoPoint> stops, {
  required GeoPoint restaurant,
  required GeoPoint customer,
}) {
  final points = [stops.first];
  for (var i = 1; i < stops.length; i++) {
    points.addAll(_streets(stops[i - 1], stops[i]));
  }
  var distance = 0.0;
  for (var i = 1; i < points.length; i++) {
    distance += distanceBetween(points[i - 1], points[i]);
  }
  return DeliveryRoute(
    shipper: stops.first,
    restaurant: restaurant,
    customer: customer,
    points: points,
    distanceKm: distance,
    // Trung bình 20 km/h trong thành phố.
    duration: Duration(minutes: (distance * 3).ceil() + 1),
  );
}

/// Đi theo hai khúc cua như đường phố thay vì đường chim bay.
List<GeoPoint> _streets(GeoPoint from, GeoPoint to) {
  final middle = (from.longitude + to.longitude) / 2;
  return [GeoPoint(from.latitude, middle), GeoPoint(to.latitude, middle), to];
}

/// Khoảng cách đường thẳng theo km (công thức haversine).
double distanceBetween(GeoPoint a, GeoPoint b) {
  double radians(double degrees) => degrees * pi / 180;
  final dLat = radians(b.latitude - a.latitude);
  final dLng = radians(b.longitude - a.longitude);
  final h =
      pow(sin(dLat / 2), 2) +
      cos(radians(a.latitude)) *
          cos(radians(b.latitude)) *
          pow(sin(dLng / 2), 2);
  return 2 * 6371 * asin(sqrt(h));
}
