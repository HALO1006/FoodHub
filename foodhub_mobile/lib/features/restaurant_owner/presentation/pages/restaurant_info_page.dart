import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/link_card.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../../voucher/presentation/pages/voucher_list_page.dart';
import '../../data/models/restaurant_profile.dart';
import '../../data/repositories/restaurant_owner_repository.dart';
import 'restaurant_form_page.dart';

/// Tab "Quán": thông tin nhà hàng và lối vào khuyến mãi.
class RestaurantInfoPage extends StatefulWidget {
  const RestaurantInfoPage({
    super.key,
    required this.repository,
    required this.footer,
  });

  final RestaurantOwnerRepository repository;

  /// Luôn hiện, kể cả khi tải thông tin bị lỗi.
  final Widget footer;

  @override
  State<RestaurantInfoPage> createState() => _RestaurantInfoPageState();
}

class _RestaurantInfoPageState extends State<RestaurantInfoPage> {
  late final _profile = DataLoader<RestaurantProfile>(widget.repository.profile)
    ..load();

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  Future<void> _edit(RestaurantInfo info) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RestaurantFormPage(
          repository: widget.repository,
          isApplication: false,
          info: info,
        ),
      ),
    );
    if (saved == true && mounted) await _profile.load();
  }

  void _openVouchers() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Khuyến mãi')),
        body: VoucherListPage(repository: widget.repository),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: _profile.load,
      children: [
        LinkCard(
          icon: Icons.local_offer_outlined,
          label: 'Khuyến mãi',
          onTap: _openVouchers,
        ),
        LoadView<RestaurantProfile>(
          loader: _profile,
          builder: (context, profile) => switch (profile.info) {
            null => const SizedBox(
              width: double.infinity,
              child: StateMessage(
                icon: Icons.storefront_outlined,
                message: 'Chưa có thông tin nhà hàng',
              ),
            ),
            final info => _buildInfo(profile, info),
          },
        ),
        widget.footer,
      ],
    );
  }

  Widget _buildInfo(RestaurantProfile profile, RestaurantInfo info) {
    final rating = Formatters.decimal(profile.ratingAvg);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SizedBox(
          height: 160,
          child: PhotoView(photo: info.cover, icon: Icons.image_outlined),
        ),
        AppCard(
          child: Row(
            children: [
              SizedBox.square(
                dimension: 64,
                child: PhotoView(photo: info.logo, icon: Icons.storefront),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      profile.ratingCount == 0
                          ? 'Chưa có đánh giá'
                          : '$rating sao · ${Formatters.number(profile.ratingCount)} đánh giá',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SectionCard(
          title: 'Thông tin nhà hàng',
          child: InfoRows({
            'Mô tả': info.description.isEmpty ? null : info.description,
            'Điện thoại': info.phone,
            'Địa chỉ': info.fullAddress,
            'Giờ mở cửa': '${info.openTime} – ${info.closeTime}',
          }),
        ),
        AppButton(
          label: 'Sửa thông tin',
          isPrimary: true,
          isLarge: true,
          onPressed: () => _edit(info),
        ),
      ],
    );
  }
}
