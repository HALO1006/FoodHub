import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../data/models/delivery.dart';

String formatKm(double? km) => km == null
    ? 'Chưa rõ'
    : '${km.toStringAsFixed(1).replaceAll('.', ',')} km';

AppBadge deliveryBadge(DeliveryStatus status) =>
    AppBadge(status.label, switch (status) {
      DeliveryStatus.delivered => BadgeTone.good,
      DeliveryStatus.cancelled => BadgeTone.bad,
      _ => BadgeTone.waiting,
    });

/// Thẻ một đơn giao: nơi lấy, nơi giao, quãng đường và phí giao.
class DeliveryCard extends StatelessWidget {
  const DeliveryCard({
    super.key,
    required this.delivery,
    this.onTap,
    this.action,
  });

  final Delivery delivery;
  final VoidCallback? onTap;

  /// Nút chính ở cuối thẻ.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final cash = delivery.cashToCollect;
    final finishedAt = delivery.finishedAt;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                delivery.orderCode,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              deliveryBadge(delivery.status),
            ],
          ),
          const SizedBox(height: 12),
          DeliveryStop(
            icon: Icons.storefront,
            title: delivery.restaurantName,
            address: delivery.pickupAddress,
          ),
          const SizedBox(height: 10),
          DeliveryStop(
            icon: Icons.location_on,
            title: 'Giao đến',
            address: delivery.dropoffAddress,
          ),
          const Divider(height: 24, color: AppColors.divider),
          Wrap(
            spacing: 20,
            runSpacing: 10,
            children: [
              _Figure('Khoảng cách', formatKm(delivery.distanceKm)),
              _Figure('Phí giao', Formatters.money(delivery.deliveryFee)),
              if (finishedAt == null)
                _Figure(
                  'Thu khách',
                  cash == 0 ? 'Đã thanh toán' : Formatters.money(cash),
                )
              else
                _Figure('Kết thúc', Formatters.dateTime(finishedAt)),
            ],
          ),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

/// Một điểm dừng: tên, địa chỉ đầy đủ và phần phụ bên phải.
class DeliveryStop extends StatelessWidget {
  const DeliveryStop({
    super.key,
    required this.icon,
    required this.title,
    required this.address,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String address;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: AppColors.primaryDark),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                address,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}
