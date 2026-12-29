import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../data/models/shipper_profile.dart';
import '../../data/repositories/shipper_repository.dart';
import '../widgets/shipper_avatar.dart';
import 'shipper_form_page.dart';

/// Tab "Tài khoản": thông tin cá nhân và thông tin xe.
class ShipperProfilePage extends StatefulWidget {
  const ShipperProfilePage({
    super.key,
    required this.repository,
    required this.footer,
  });

  final ShipperRepository repository;

  /// Luôn hiện, kể cả khi tải hồ sơ bị lỗi.
  final Widget footer;

  @override
  State<ShipperProfilePage> createState() => _ShipperProfilePageState();
}

class _ShipperProfilePageState extends State<ShipperProfilePage> {
  late final _profile = DataLoader<ShipperProfile>(widget.repository.profile)
    ..load();

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  Future<void> _edit(ShipperInfo info) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ShipperFormPage(
          repository: widget.repository,
          isApplication: false,
          info: info,
        ),
      ),
    );
    if (saved == true && mounted) await _profile.load();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: _profile.load,
      children: [
        LoadView<ShipperProfile>(
          loader: _profile,
          builder: (context, profile) => switch (profile.info) {
            null => const SizedBox(
              width: double.infinity,
              child: StateMessage(
                icon: Icons.person_outline,
                message: 'Chưa có thông tin hồ sơ',
              ),
            ),
            final info => _buildInfo(profile, info),
          },
        ),
        widget.footer,
      ],
    );
  }

  Widget _buildInfo(ShipperProfile profile, ShipperInfo info) {
    final rating = profile.ratingAvg.toStringAsFixed(1).replaceAll('.', ',');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        AppCard(
          child: Row(
            children: [
              ShipperAvatar(info: info),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.fullName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      profile.deliveryCount == 0
                          ? 'Chưa có đơn đã giao'
                          : [
                              if (profile.ratingAvg > 0) '$rating sao',
                              '${Formatters.number(profile.deliveryCount)} đơn đã giao',
                            ].join(' · '),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SectionCard(
          title: 'Thông tin cá nhân',
          child: InfoRows({
            'Điện thoại': info.phone,
            'Số CCCD': info.identityNumber,
            'Khu vực': info.area,
          }),
        ),
        SectionCard(
          title: 'Thông tin xe',
          child: InfoRows({
            'Loại xe': info.vehicleType.label,
            'Dòng xe': info.vehicleName,
            'Màu xe': info.vehicleColor,
            'Biển số': info.licensePlate,
            'Bằng lái': info.licenseNumber.isEmpty ? null : info.licenseNumber,
          }),
        ),
        AppButton(
          label: 'Sửa hồ sơ',
          isPrimary: true,
          isLarge: true,
          onPressed: () => _edit(info),
        ),
      ],
    );
  }
}
