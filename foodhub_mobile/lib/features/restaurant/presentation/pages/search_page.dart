import 'package:material_ui/material_ui.dart';

import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../category/data/models/food_category.dart';
import '../../../customer/data/repositories/customer_repository.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../customer/presentation/widgets/cart_bar.dart';
import '../../../favorite/presentation/widgets/favorite_actions.dart';
import '../../data/models/restaurant.dart';
import '../widgets/restaurant_card.dart';
import 'restaurant_page.dart';

/// Tìm nhà hàng theo tên, món, danh mục, đánh giá và khoảng cách.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.store, this.categoryId});

  final CustomerStore store;

  /// Danh mục chọn sẵn khi mở từ trang chủ.
  final String? categoryId;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage>
    with ActionRunner, FavoriteActions {
  CustomerRepository get _repository => widget.store.repository;
  String _keyword = '';
  late String? _categoryId = widget.categoryId;
  double? _minRating;
  double? _maxDistanceKm;
  late final _categories = DataLoader<List<FoodCategory>>(
    _repository.categories,
  )..load();
  late final _restaurants = PageLoader<Restaurant>(
    (page) => _repository.restaurants(
      keyword: _keyword,
      categoryId: _categoryId,
      minRating: _minRating,
      maxDistanceKm: _maxDistanceKm,
      page: page,
    ),
  )..load();

  @override
  void dispose() {
    _categories.dispose();
    _restaurants.dispose();
    super.dispose();
  }

  void _filter(VoidCallback change) {
    setState(change);
    _restaurants.loadFirst();
  }

  Future<void> _open(Restaurant restaurant) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RestaurantPage(store: widget.store, id: restaurant.id),
      ),
    );
    if (mounted) await _restaurants.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tìm kiếm')),
      bottomNavigationBar: CartBar(store: widget.store),
      body: PagedListView<Restaurant>(
        loader: _restaurants,
        emptyMessage: 'Không tìm thấy nhà hàng phù hợp. Hãy thử từ khóa hoặc bộ lọc khác.',
        filters: [
          SearchField(
            hint: 'Tên nhà hàng hoặc món ăn',
            onChanged: (value) => _filter(() => _keyword = value),
          ),
          ListenableBuilder(
            listenable: _categories,
            builder: (context, _) => FilterChips<String?>(
              isScrollable: true,
              options: {
                null: 'Mọi danh mục',
                for (final category
                    in _categories.data ?? const <FoodCategory>[])
                  category.id: category.name,
              },
              selected: _categoryId,
              onSelected: (id) => _filter(() => _categoryId = id),
            ),
          ),
          FilterChips<double?>(
            isScrollable: true,
            options: {
              null: 'Mọi đánh giá',
              4.0: 'Từ 4,0 sao',
              4.5: 'Từ 4,5 sao',
            },
            selected: _minRating,
            onSelected: (value) => _filter(() => _minRating = value),
          ),
          FilterChips<double?>(
            isScrollable: true,
            options: {
              null: 'Mọi khoảng cách',
              2.0: 'Dưới 2 km',
              5.0: 'Dưới 5 km',
            },
            selected: _maxDistanceKm,
            onSelected: (value) => _filter(() => _maxDistanceKm = value),
          ),
        ],
        itemBuilder: (restaurant) => RestaurantCard(
          key: ValueKey(restaurant.id),
          restaurant: restaurant,
          onTap: () => _open(restaurant),
          onFavorite: () =>
              toggleFavorite(_repository, restaurant, _restaurants.load),
        ),
      ),
    );
  }
}
