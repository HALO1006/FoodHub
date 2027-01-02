import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../../category/presentation/widgets/food_icon.dart';
import '../../../favorite/presentation/widgets/favorite_actions.dart';
import '../../../review/presentation/widgets/rating_parts.dart';
import '../../data/models/restaurant.dart';

AppBadge openBadge(Restaurant restaurant) => restaurant.isOpen
    ? const AppBadge('Đang mở cửa', BadgeTone.good)
    : const AppBadge('Đã đóng cửa', BadgeTone.neutral);

class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.onTap,
    required this.onFavorite,
  });

  final Restaurant restaurant;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final distance = restaurant.distanceKm;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 130,
            child: Stack(
              children: [
                PhotoView(
                  photo: restaurant.cover,
                  icon: foodIcon(restaurant.name),
                ),
                Positioned(left: 8, top: 8, child: openBadge(restaurant)),
                Positioned(
                  right: 4,
                  top: 4,
                  child: FavoriteButton(
                    isFavorite: restaurant.isFavorite,
                    onPressed: onFavorite,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            restaurant.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RatingLine(
                average: restaurant.ratingAvg,
                count: restaurant.ratingCount,
              ),
              if (distance != null)
                Text(
                  '${Formatters.decimal(distance)} km',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
            ],
          ),
          IconLine(Icons.place_outlined, restaurant.address),
        ],
      ),
    );
  }
}
