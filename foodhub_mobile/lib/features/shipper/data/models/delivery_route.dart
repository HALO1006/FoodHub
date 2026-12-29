import 'dart:math';

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  /// Khoảng cách đường thẳng theo km (công thức haversine).
  double distanceTo(GeoPoint other) {
    double radians(double degrees) => degrees * pi / 180;
    final dLat = radians(other.latitude - latitude);
    final dLng = radians(other.longitude - longitude);
    final h =
        pow(sin(dLat / 2), 2) +
        cos(radians(latitude)) *
            cos(radians(other.latitude)) *
            pow(sin(dLng / 2), 2);
    return 2 * 6371 * asin(sqrt(h));
  }
}

/// Vị trí các bên và đường đi còn lại của shipper.
class DeliveryRoute {
  const DeliveryRoute({
    required this.shipper,
    required this.restaurant,
    required this.customer,
    required this.points,
    required this.distanceKm,
    required this.duration,
  });

  final GeoPoint shipper;
  final GeoPoint restaurant;
  final GeoPoint customer;

  /// Tuyến đường từ vị trí hiện tại đến điểm cuối.
  final List<GeoPoint> points;
  final double distanceKm;
  final Duration duration;
}
