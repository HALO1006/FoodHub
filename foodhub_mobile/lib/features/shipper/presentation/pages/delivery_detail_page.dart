import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/delivery.dart';
import '../../data/models/shipper_event.dart';
import '../../data/repositories/shipper_repository.dart';
import '../widgets/delivery_card.dart';
import '../widgets/delivery_steps.dart';
import '../widgets/offline_banner.dart';
import 'delivery_map_page.dart';

Future<void> openDelivery(
  BuildContext context,
  ShipperRepository repository,
  String id,
) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => DeliveryDetailPage(repository: repository, id: id),
  ),
);

/// Chi tiết một đơn của shipper và nút chuyển bước giao hàng.
class DeliveryDetailPage extends StatefulWidget {
  const DeliveryDetailPage({
    super.key,
    required this.repository,
    required this.id,
  });

  final ShipperRepository repository;
  final String id;

  @override
  State<DeliveryDetailPage> createState() => _DeliveryDetailPageState();
}

class _DeliveryDetailPageState extends State<DeliveryDetailPage>
    with ActionRunner {
  late final _delivery = DataLoader<Delivery>(
    () => widget.repository.delivery(widget.id),
  )..load();
  late final StreamSubscription<ShipperEvent> _events;
  late final AppLifecycleListener _lifecycle;
  bool _hasLocation = true;

  @override
  void initState() {
    super.initState();
    _events = widget.repository.events.listen((event) {
      if (event is DeliveryChanged || event is Reconnected) _delivery.load();
    });
    // Hộp thoại xin quyền vừa đóng, hoặc vừa quay lại từ Cài đặt.
    _lifecycle = AppLifecycleListener(onResume: _checkLocation);
    _checkLocation();
  }

  @override
  void dispose() {
    _events.cancel();
    _lifecycle.dispose();
    _delivery.dispose();
    super.dispose();
  }

  Future<void> _checkLocation() async {
    final hasLocation = await widget.repository.hasLocationPermission();
    if (mounted) setState(() => _hasLocation = hasLocation);
  }

  Future<void> _pickUp(Delivery delivery) async {
    final confirmed = await confirmAction(
      context,
      title: 'Đã lấy món?',
      message: 'Hãy kiểm tra đủ món của đơn ${delivery.orderCode}.',
      confirmLabel: 'Đã lấy món',
    );
    if (!confirmed || !mounted) return;
    final saved = await perform(
      () => widget.repository.pickUp(delivery.id),
      success: 'Bắt đầu giao đến khách',
    );
    if (saved != null && mounted) await _delivery.load();
  }

  Future<void> _complete(Delivery delivery) async {
    final confirmed = await confirmAction(
      context,
      title: 'Đã giao xong?',
      message: delivery.cashToCollect == 0
          ? 'Khách đã thanh toán, bạn không cần thu tiền.'
          : 'Xác nhận đã thu đủ ${Formatters.money(delivery.cashToCollect)} tiền mặt.',
      confirmLabel: 'Đã giao xong',
    );
    if (!confirmed || !mounted) return;
    final saved = await perform(
      () => widget.repository.complete(delivery.id),
      success: 'Đã giao xong đơn ${delivery.orderCode}',
    );
    if (saved != null && mounted) await _delivery.load();
  }

  Future<void> _fail(Delivery delivery) async {
    final pickedUp = delivery.status == DeliveryStatus.inTransit;
    final reason = await askReason(
      context,
      title: 'Báo giao thất bại',
      message: pickedUp
          ? 'Đơn ${delivery.orderCode} sẽ bị hủy.'
          : 'Đơn ${delivery.orderCode} sẽ được chuyển cho shipper khác.',
      confirmLabel: 'Báo thất bại',
      hint: 'Ví dụ: Không liên lạc được với khách',
    );
    if (reason == null || !mounted) return;
    final saved = await perform(
      () => widget.repository.fail(delivery.id, reason),
      success: 'Đã báo giao thất bại',
    );
    if (saved == null || !mounted) return;
    // Đơn chưa lấy món không còn thuộc về shipper này.
    if (pickedUp) {
      await _delivery.load();
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _call(String phone) async {
    var opened = false;
    try {
      opened = await launchUrl(Uri(scheme: 'tel', path: phone));
    } on PlatformException {
      // Máy không có ứng dụng gọi điện: báo số để người dùng tự gọi.
    }
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Không mở được cuộc gọi. Số điện thoại: $phone')),
    );
  }

  Future<void> _openMap() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DeliveryMapPage(
          repository: widget.repository,
          deliveryId: widget.id,
        ),
      ),
    );
    await _checkLocation();
  }

  /// Mở Google Maps chỉ đường đến điểm dừng tiếp theo.
  Future<void> _navigate(Delivery delivery) async {
    final (point, address) = delivery.status == DeliveryStatus.inTransit
        ? (delivery.dropoff, delivery.dropoffAddress)
        : (delivery.pickup, delivery.pickupAddress);
    final url = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': point == null
          ? address
          : '${point.latitude},${point.longitude}',
      'travelmode': 'two-wheeler',
    });
    var opened = false;
    try {
      opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    } on PlatformException {
      // Máy không có trình duyệt hay ứng dụng bản đồ.
    }
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Không mở được ứng dụng bản đồ.')),
    );
  }

  Widget _callButton(String who, String phone) => IconButton.filledTonal(
    tooltip: 'Gọi $who',
    constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
    icon: const Icon(Icons.phone),
    onPressed: () => _call(phone),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _delivery,
      builder: (context, _) {
        final delivery = _delivery.error == null ? _delivery.data : null;
        final isBlocked = isBusy || _delivery.isLoading;
        return DetailScaffold(
          title: delivery?.orderCode ?? 'Chi tiết đơn',
          body: OfflineBanner(
            isOnline: widget.repository.isOnline,
            child: PageBody(
              onRefresh: _delivery.load,
              children: [
                LoadView<Delivery>(loader: _delivery, builder: _buildContent),
              ],
            ),
          ),
          actions: [
            if (delivery?.status == DeliveryStatus.assigned)
              AppButton(
                label: 'Đã lấy món',
                isPrimary: true,
                isLarge: true,
                onPressed: isBlocked ? null : () => _pickUp(delivery!),
              ),
            if (delivery?.status == DeliveryStatus.inTransit)
              AppButton(
                label: 'Đã giao xong',
                isPrimary: true,
                isLarge: true,
                onPressed: isBlocked ? null : () => _complete(delivery!),
              ),
          ],
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, Delivery delivery) {
    final isActive = delivery.status.isActive;
    final cash = delivery.cashToCollect;
    final note = delivery.customerNote;
    final recipientPhone = delivery.recipientPhone;
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: DetailScaffold.maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (delivery.status == DeliveryStatus.cancelled)
              _Notice(
                icon: Icons.error_outline,
                title: 'Giao thất bại',
                text: delivery.failReason ?? 'Đơn đã bị hủy',
                background: AppColors.errorSoft,
                foreground: AppColors.error,
              )
            else
              AppCard(child: DeliverySteps(status: delivery.status)),
            if (isActive && !_hasLocation) ...[
              const _Notice(
                icon: Icons.location_off_outlined,
                title: 'Khách chưa thấy vị trí của bạn',
                text: 'Bật vị trí để khách theo dõi được đơn đang giao.',
                background: AppColors.amberSoft,
                foreground: AppColors.onAmber,
              ),
              AppButton(label: 'Bật vị trí', isLarge: true, onPressed: _openMap),
            ],
            _Notice(
              icon: Icons.payments_outlined,
              title: cash == 0
                  ? 'Không thu tiền'
                  : 'Thu khách ${Formatters.money(cash)}',
              text: cash == 0
                  ? 'Khách đã thanh toán trực tuyến'
                  : 'Tiền mặt khi giao hàng',
              background: cash == 0 ? AppColors.success : AppColors.amberSoft,
              foreground: cash == 0 ? AppColors.onSuccess : AppColors.onAmber,
            ),
            SectionCard(
              title: 'Lấy món và giao hàng',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  DeliveryStop(
                    icon: Icons.storefront,
                    title: delivery.restaurantName,
                    address: delivery.pickupAddress,
                    trailing: isActive && delivery.restaurantPhone.isNotEmpty
                        ? _callButton('nhà hàng', delivery.restaurantPhone)
                        : null,
                  ),
                  DeliveryStop(
                    icon: Icons.location_on,
                    title: delivery.recipientName ?? 'Khách hàng',
                    address: delivery.dropoffAddress,
                    trailing: isActive && recipientPhone != null
                        ? _callButton('khách hàng', recipientPhone)
                        : null,
                  ),
                  if (isActive) ...[
                    AppButton(
                      label: 'Xem bản đồ',
                      isLarge: true,
                      onPressed: _openMap,
                    ),
                    AppButton(
                      label: 'Chỉ đường',
                      isLarge: true,
                      onPressed: () => _navigate(delivery),
                    ),
                  ],
                ],
              ),
            ),
            if (note != null)
              _Notice(
                icon: Icons.sticky_note_2_outlined,
                title: 'Ghi chú của khách',
                text: note,
                background: AppColors.amberSoft,
                foreground: AppColors.onAmber,
              ),
            SectionCard(
              title: 'Món trong đơn',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  for (final item in delivery.items)
                    Text('${item.quantity} x ${item.name}'),
                ],
              ),
            ),
            SectionCard(
              title: 'Thông tin đơn',
              child: InfoRows({
                'Phí giao': Formatters.money(delivery.deliveryFee),
                'Khoảng cách': formatKm(delivery.distanceKm),
                'Đặt lúc': Formatters.dateTime(delivery.createdAt),
                'Kết thúc lúc': switch (delivery.finishedAt) {
                  final at? => Formatters.dateTime(at),
                  null => null,
                },
              }),
            ),
            if (isActive)
              AppButton(
                label: 'Báo giao thất bại',
                isDanger: true,
                isLarge: true,
                onPressed: isBusy || _delivery.isLoading
                    ? null
                    : () => _fail(delivery),
              ),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    required this.text,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String title;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
                Text(text, style: TextStyle(color: foreground)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
