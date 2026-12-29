import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/delivery.dart';
import '../../data/models/delivery_route.dart';
import '../../data/models/shipper_event.dart';
import '../../data/repositories/shipper_repository.dart';
import '../widgets/delivery_card.dart';
import '../widgets/offline_banner.dart';
import '../widgets/route_map.dart';

/// Đơn đang giao và tuyến đường của nó; [route] là null khi chưa có quyền vị trí.
typedef _MapData = ({Delivery delivery, DeliveryRoute? route});

/// Bản đồ của đơn đang giao, hoặc hướng dẫn bật vị trí.
class DeliveryMapPage extends StatefulWidget {
  const DeliveryMapPage({
    super.key,
    required this.repository,
    required this.deliveryId,
  });

  final ShipperRepository repository;
  final String deliveryId;

  @override
  State<DeliveryMapPage> createState() => _DeliveryMapPageState();
}

class _DeliveryMapPageState extends State<DeliveryMapPage> {
  late final _map = DataLoader<_MapData>(_fetch)..load();
  late final StreamSubscription<ShipperEvent> _events;
  late final AppLifecycleListener _lifecycle;
  DateTime _loadedAt = DateTime.now();
  bool _isDenied = false;

  @override
  void initState() {
    super.initState();
    _events = widget.repository.events.listen(_onEvent);
    // Vừa quay lại từ Cài đặt, có thể đã bật quyền vị trí hoặc GPS.
    _lifecycle = AppLifecycleListener(onResume: _map.load);
  }

  /// Vẽ lại khi shipper di chuyển, không quá một lần mỗi 10 giây.
  /// Mất mạng thì giữ bản đồ đang có.
  void _onEvent(ShipperEvent event) {
    final isDue =
        DateTime.now().difference(_loadedAt) > const Duration(seconds: 10);
    if (event is Reconnected ||
        event is Moved && isDue && widget.repository.isOnline.value) {
      _map.load();
    }
  }

  @override
  void dispose() {
    _events.cancel();
    _lifecycle.dispose();
    _map.dispose();
    super.dispose();
  }

  Future<_MapData> _fetch() async {
    _loadedAt = DateTime.now();
    final delivery = await widget.repository.delivery(widget.deliveryId);
    final isAllowed = await widget.repository.hasLocationPermission();
    return (
      delivery: delivery,
      route: isAllowed ? await widget.repository.route(delivery.id) : null,
    );
  }

  Future<void> _requestPermission() async {
    final isAllowed = await widget.repository.requestLocationPermission();
    if (!mounted) return;
    setState(() => _isDenied = !isAllowed);
    if (isAllowed) await _map.load();
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Bản đồ',
      body: OfflineBanner(
        isOnline: widget.repository.isOnline,
        child: LoadView<_MapData>(
          loader: _map,
          builder: (context, data) => switch (data.route) {
            null => _PermissionGuide(
              isDenied: _isDenied,
              onRequest: _requestPermission,
            ),
            final route => Column(
              children: [
                Expanded(child: RouteMap(route: route)),
                _RouteSummary(
                  delivery: data.delivery,
                  route: route,
                  onRefresh: _map.load,
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}

class _RouteSummary extends StatelessWidget {
  const _RouteSummary({
    required this.delivery,
    required this.route,
    required this.onRefresh,
  });

  final Delivery delivery;
  final DeliveryRoute route;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final toCustomer = delivery.status == DeliveryStatus.inTransit;
    // Bảng tối đa nửa màn hình để bản đồ luôn còn chỗ khi cỡ chữ lớn.
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.45,
      ),
      child: Material(
        color: AppColors.surface,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${route.duration.inMinutes} phút · ${formatKm(route.distanceKm)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tải lại tuyến đường',
                      icon: const Icon(Icons.refresh),
                      onPressed: onRefresh,
                    ),
                  ],
                ),
                if (!toCustomer)
                  DeliveryStop(
                    icon: Icons.storefront,
                    title: 'Lấy món: ${delivery.restaurantName}',
                    address: delivery.pickupAddress,
                  ),
                DeliveryStop(
                  icon: Icons.person,
                  title: 'Giao đến: ${delivery.recipientName ?? 'Khách hàng'}',
                  address: delivery.dropoffAddress,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionGuide extends StatelessWidget {
  const _PermissionGuide({required this.isDenied, required this.onRequest});

  final bool isDenied;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    return DetailBody(
      children: [
        const SizedBox(height: 12),
        const CircleAvatar(
          radius: 40,
          backgroundColor: AppColors.primarySoft,
          child: Icon(
            Icons.location_off_outlined,
            size: 38,
            color: AppColors.primaryDark,
          ),
        ),
        const Text(
          'Cho phép FoodHub dùng vị trí',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const Text(
          'Bản đồ cần vị trí của bạn để vẽ đường đến nhà hàng và khách. Bạn vẫn giao hàng được nếu không bật.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        AppButton(
          label: 'Cho phép vị trí',
          isPrimary: true,
          isLarge: true,
          onPressed: onRequest,
        ),
        if (isDenied)
          const SectionCard(
            title: 'Quyền vị trí đang bị tắt',
            child: Text(
              '1. Mở Cài đặt của điện thoại.\n'
              '2. Chọn Ứng dụng, rồi chọn FoodHub.\n'
              '3. Chọn Quyền, rồi Vị trí.\n'
              '4. Chọn "Khi dùng ứng dụng" và quay lại đây.',
            ),
          ),
      ],
    );
  }
}
