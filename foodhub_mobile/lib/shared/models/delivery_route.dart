class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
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
