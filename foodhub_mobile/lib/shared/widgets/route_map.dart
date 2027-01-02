import 'dart:math';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/config/app_config.dart';
import '../models/delivery_route.dart';
import 'app_badge.dart';

/// Bản đồ có vị trí shipper, nhà hàng, khách và tuyến đường.
/// Dùng Google Maps khi có khóa, nếu không thì vẽ hình minh họa từ cùng tọa độ.
class RouteMap extends StatelessWidget {
  const RouteMap({super.key, required this.route, required this.shipperLabel});

  final DeliveryRoute route;

  /// Tên ghim của shipper, tùy người đang xem.
  final String shipperLabel;

  @override
  Widget build(BuildContext context) => AppConfig.hasGoogleMaps
      ? _GoogleRouteMap(route: route, shipperLabel: shipperLabel)
      : _SketchMap(route: route, shipperLabel: shipperLabel);
}

typedef _Bounds = ({double south, double west, double north, double east});

_Bounds _boundsOf(DeliveryRoute route) {
  final points = [
    ...route.points,
    route.shipper,
    route.restaurant,
    route.customer,
  ];
  final latitudes = points.map((p) => p.latitude);
  final longitudes = points.map((p) => p.longitude);
  return (
    south: latitudes.reduce(min),
    west: longitudes.reduce(min),
    north: latitudes.reduce(max),
    east: longitudes.reduce(max),
  );
}

class _GoogleRouteMap extends StatelessWidget {
  const _GoogleRouteMap({required this.route, required this.shipperLabel});

  final DeliveryRoute route;
  final String shipperLabel;

  static LatLng _latLng(GeoPoint point) =>
      LatLng(point.latitude, point.longitude);

  static Marker _marker(String title, GeoPoint point, double hue) => Marker(
    markerId: MarkerId(title),
    position: _latLng(point),
    infoWindow: InfoWindow(title: title),
    icon: BitmapDescriptor.defaultMarkerWithHue(hue),
  );

  @override
  Widget build(BuildContext context) {
    final bounds = _boundsOf(route);
    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: _latLng(route.shipper),
        zoom: 14,
      ),
      onMapCreated: (controller) => controller.moveCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(bounds.south, bounds.west),
            northeast: LatLng(bounds.north, bounds.east),
          ),
          56,
        ),
      ),
      markers: {
        _marker(shipperLabel, route.shipper, BitmapDescriptor.hueAzure),
        _marker('Nhà hàng', route.restaurant, BitmapDescriptor.hueOrange),
        _marker('Khách hàng', route.customer, BitmapDescriptor.hueGreen),
      },
      polylines: {
        Polyline(
          polylineId: const PolylineId('route'),
          points: [for (final point in route.points) _latLng(point)],
          color: AppColors.primary,
          width: 5,
        ),
      },
    );
  }
}

class _SketchMap extends StatelessWidget {
  const _SketchMap({required this.route, required this.shipperLabel});

  final DeliveryRoute route;
  final String shipperLabel;

  static const double _padding = 48;
  static const double _pinSize = 40;

  @override
  Widget build(BuildContext context) {
    final bounds = _boundsOf(route);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final width = max(bounds.east - bounds.west, 1e-6);
        final height = max(bounds.north - bounds.south, 1e-6);
        // Cùng tỉ lệ hai chiều để tuyến đường không bị méo.
        final scale = min(
          max(size.width - 2 * _padding, 1.0) / width,
          max(size.height - 2 * _padding, 1.0) / height,
        );
        Offset project(GeoPoint point) => Offset(
          size.width / 2 +
              (point.longitude - (bounds.east + bounds.west) / 2) * scale,
          size.height / 2 -
              (point.latitude - (bounds.north + bounds.south) / 2) * scale,
        );
        // Shipper vẽ sau cùng để không bị ghim khác che.
        final pins = [
          (
            'Nhà hàng',
            Icons.storefront,
            AppColors.primaryDark,
            route.restaurant,
          ),
          ('Khách hàng', Icons.person, AppColors.onSuccess, route.customer),
          (shipperLabel, Icons.two_wheeler, AppColors.primary, route.shipper),
        ];
        return ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _SketchPainter([
                    for (final point in route.points) project(point),
                  ]),
                ),
              ),
              const Positioned(
                left: 8,
                top: 8,
                child: AppBadge('Bản đồ minh họa', BadgeTone.neutral),
              ),
              for (final (label, icon, color, point) in pins)
                Positioned(
                  left: project(point).dx - _pinSize / 2,
                  top: project(point).dy - _pinSize / 2,
                  width: _pinSize,
                  height: _pinSize,
                  child: Semantics(
                    label: label,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: Icon(icon, size: 20, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SketchPainter extends CustomPainter {
  const _SketchPainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.muted);
    final street = Paint()
      ..color = Colors.white
      ..strokeWidth = 8;
    for (var x = 28.0; x < size.width; x += 72) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), street);
    }
    for (var y = 28.0; y < size.height; y += 72) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), street);
    }
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = AppColors.primary
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_SketchPainter old) => old.points != points;
}
