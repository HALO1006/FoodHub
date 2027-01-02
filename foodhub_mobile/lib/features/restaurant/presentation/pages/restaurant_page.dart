import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../../category/presentation/widgets/food_icon.dart';
import '../../../customer/data/repositories/customer_repository.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../customer/presentation/widgets/cart_bar.dart';
import '../../../favorite/presentation/widgets/favorite_actions.dart';
import '../../../product/data/models/product.dart';
import '../../../product/presentation/pages/product_page.dart';
import '../../../product/presentation/widgets/product_card.dart';
import '../../../review/presentation/widgets/rating_parts.dart';
import '../../../review/presentation/widgets/review_list.dart';
import '../../data/models/restaurant.dart';
import '../widgets/restaurant_card.dart';

/// Trang nhà hàng: thông tin, thực đơn và đánh giá.
class RestaurantPage extends StatefulWidget {
  const RestaurantPage({super.key, required this.store, required this.id});

  final CustomerStore store;
  final String id;

  @override
  State<RestaurantPage> createState() => _RestaurantPageState();
}

class _RestaurantPageState extends State<RestaurantPage>
    with ActionRunner, FavoriteActions {
  CustomerRepository get _repository => widget.store.repository;
  bool _showReviews = false;
  late final _detail = DataLoader<RestaurantDetail>(
    () => _repository.restaurant(widget.id),
  )..load();

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  void _openProduct(Product product) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ProductPage(store: widget.store, productId: product.id!),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: ListenableBuilder(
          listenable: _detail,
          builder: (context, _) =>
              Text(_detail.data?.restaurant.name ?? 'Nhà hàng'),
        ),
      ),
      bottomNavigationBar: CartBar(store: widget.store),
      body: PageBody(
        onRefresh: _detail.load,
        children: [
          LoadView<RestaurantDetail>(loader: _detail, builder: _buildContent),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, RestaurantDetail data) {
    final restaurant = data.restaurant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        SizedBox(
          height: 170,
          child: Stack(
            children: [
              PhotoView(
                photo: restaurant.cover,
                icon: foodIcon(restaurant.name),
              ),
              Positioned(left: 10, top: 10, child: openBadge(restaurant)),
              Positioned(
                right: 6,
                top: 6,
                child: FavoriteButton(
                  isFavorite: restaurant.isFavorite,
                  onPressed: () =>
                      toggleFavorite(_repository, restaurant, _detail.load),
                ),
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                restaurant.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (restaurant.description.isNotEmpty)
                Text(
                  restaurant.description,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              const SizedBox(height: 8),
              RatingLine(
                average: restaurant.ratingAvg,
                count: restaurant.ratingCount,
              ),
              const SizedBox(height: 4),
              InfoRows({
                'Địa chỉ': restaurant.address,
                'Khoảng cách': restaurant.distanceKm == null
                    ? null
                    : '${Formatters.decimal(restaurant.distanceKm!)} km',
                'Giờ mở cửa':
                    '${restaurant.openTime} – ${restaurant.closeTime}',
                'Điện thoại': restaurant.phone,
              }),
            ],
          ),
        ),
        if (!restaurant.isOpen)
          const ErrorMessage('Nhà hàng đang đóng cửa, chưa đặt món được.'),
        FilterChips<bool>(
          options: const {false: 'Thực đơn', true: 'Đánh giá'},
          selected: _showReviews,
          onSelected: (value) => setState(() => _showReviews = value),
        ),
        if (_showReviews)
          ReviewList(repository: _repository, restaurantId: restaurant.id)
        else
          ..._buildMenu(data.menu),
      ],
    );
  }

  List<Widget> _buildMenu(List<Product> menu) {
    if (menu.isEmpty) {
      return const [
        StateMessage(
          icon: Icons.restaurant_menu_outlined,
          message: 'Nhà hàng chưa có món nào',
        ),
      ];
    }
    final sections = <String, List<Product>>{};
    for (final product in menu) {
      sections
          .putIfAbsent(product.categoryName ?? 'Món khác', () => [])
          .add(product);
    }
    return [
      for (final MapEntry(key: name, value: products) in sections.entries) ...[
        Text(
          '$name (${products.length})',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        ResponsiveGrid(
          children: [
            for (final product in products)
              ProductCard(
                key: ValueKey(product.id),
                product: product,
                onTap: () => _openProduct(product),
              ),
          ],
        ),
      ],
    ];
  }
}
