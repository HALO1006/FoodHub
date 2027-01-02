import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../restaurant/data/models/restaurant.dart';
import '../../data/repositories/favorite_repository.dart';

/// Thêm hoặc bỏ nhà hàng yêu thích.
mixin FavoriteActions<W extends StatefulWidget> on ActionRunner<W> {
  Future<void> toggleFavorite(
    FavoriteRepository repository,
    Restaurant restaurant,
    Future<void> Function() reload,
  ) async {
    final isFavorite = !restaurant.isFavorite;
    final saved = await perform(() async {
      await repository.setFavorite(restaurant.id, isFavorite: isFavorite);
      return true;
    }, success: isFavorite ? 'Đã thêm vào yêu thích' : 'Đã bỏ khỏi yêu thích');
    if (saved != null && mounted) await reload();
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onPressed,
  });

  final bool isFavorite;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isFavorite ? 'Bỏ yêu thích' : 'Thêm vào yêu thích',
      style: IconButton.styleFrom(backgroundColor: AppColors.surface),
      icon: Icon(
        isFavorite ? Icons.favorite : Icons.favorite_border,
        color: isFavorite ? AppColors.primary : AppColors.textSecondary,
      ),
      onPressed: onPressed,
    );
  }
}
