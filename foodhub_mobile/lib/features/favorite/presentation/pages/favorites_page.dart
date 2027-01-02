import 'package:material_ui/material_ui.dart';

import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../customer/data/repositories/customer_repository.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../restaurant/data/models/restaurant.dart';
import '../../../restaurant/presentation/pages/restaurant_page.dart';
import '../../../restaurant/presentation/widgets/restaurant_card.dart';
import '../widgets/favorite_actions.dart';

/// Tab "Yêu thích": các nhà hàng khách đã lưu.
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key, required this.store});

  final CustomerStore store;

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage>
    with ActionRunner, FavoriteActions {
  CustomerRepository get _repository => widget.store.repository;
  late final _favorites = PageLoader<Restaurant>(
    (page) => _repository.favorites(page: page),
  )..load();

  @override
  void dispose() {
    _favorites.dispose();
    super.dispose();
  }

  Future<void> _open(Restaurant restaurant) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RestaurantPage(store: widget.store, id: restaurant.id),
      ),
    );
    if (mounted) await _favorites.load();
  }

  @override
  Widget build(BuildContext context) {
    return PagedListView<Restaurant>(
      loader: _favorites,
      emptyMessage:
          'Chưa có nhà hàng yêu thích. Bấm hình trái tim ở nhà hàng để lưu.',
      filters: const [],
      itemBuilder: (restaurant) => RestaurantCard(
        key: ValueKey(restaurant.id),
        restaurant: restaurant,
        onTap: () => _open(restaurant),
        onFavorite: () =>
            toggleFavorite(_repository, restaurant, _favorites.load),
      ),
    );
  }
}
