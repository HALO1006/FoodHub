import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/photo.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../../address/presentation/pages/address_list_page.dart';
import '../../../category/data/models/food_category.dart';
import '../../../category/presentation/widgets/food_icon.dart';
import '../../../customer/data/repositories/customer_repository.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../favorite/presentation/widgets/favorite_actions.dart';
import '../../../product/presentation/pages/product_page.dart';
import '../../../product/presentation/widgets/product_card.dart';
import '../../../restaurant/data/models/restaurant.dart';
import '../../../restaurant/presentation/pages/restaurant_page.dart';
import '../../../restaurant/presentation/pages/search_page.dart';
import '../../../restaurant/presentation/widgets/restaurant_card.dart';
import '../../../voucher/data/models/voucher.dart';
import '../../data/models/home_data.dart';

/// Tab "Trang chủ" của khách.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.store, required this.userName});

  final CustomerStore store;

  /// Null khi chưa tải xong hồ sơ.
  final String? userName;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with ActionRunner, FavoriteActions {
  CustomerRepository get _repository => widget.store.repository;
  late final _home = DataLoader<HomeData>(_repository.home)..load();

  @override
  void dispose() {
    _home.dispose();
    super.dispose();
  }

  Future<void> _push(Widget page) =>
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

  void _search([String? categoryId]) =>
      _push(SearchPage(store: widget.store, categoryId: categoryId));

  Future<void> _openRestaurant(Restaurant restaurant) async {
    await _push(RestaurantPage(store: widget.store, id: restaurant.id));
    // Khách có thể vừa bấm yêu thích.
    if (mounted) await _home.load();
  }

  Future<void> _useVoucher(Voucher voucher) async {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã lưu mã ${voucher.code}, sẽ dùng khi đặt hàng'),
        ),
      );
    await widget.store.applyVoucher(voucher.code);
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: () => Future.wait([_home.load(), widget.store.load()]),
      children: [
        Text(
          'Xin chào, ${widget.userName ?? 'bạn'}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        _DeliveryAddress(store: widget.store),
        _SearchBox(onTap: _search),
        LoadView<HomeData>(
          loader: _home,
          builder: (context, data) =>
              data.featured.isEmpty && data.suggested.isEmpty
              ? const SizedBox(
                  width: double.infinity,
                  child: StateMessage(
                    icon: Icons.storefront_outlined,
                    message: 'Chưa có nhà hàng nào ở khu vực của bạn',
                  ),
                )
              : _buildContent(data),
        ),
      ],
    );
  }

  Widget _buildContent(HomeData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (data.promotions.isNotEmpty)
          _SideScroll(
            children: [
              for (final voucher in data.promotions)
                _Banner(voucher: voucher, onUse: () => _useVoucher(voucher)),
            ],
          ),
        const _Heading('Danh mục'),
        _SideScroll(
          children: [
            for (final category in data.categories)
              _CategoryTile(
                category: category,
                onTap: () => _search(category.id),
              ),
          ],
        ),
        _Heading('Nhà hàng nổi bật', onSeeAll: _search),
        ResponsiveGrid(
          children: [
            for (final restaurant in data.featured)
              RestaurantCard(
                key: ValueKey(restaurant.id),
                restaurant: restaurant,
                onTap: () => _openRestaurant(restaurant),
                onFavorite: () =>
                    toggleFavorite(_repository, restaurant, _home.load),
              ),
          ],
        ),
        const _Heading('Món đề xuất'),
        ResponsiveGrid(
          children: [
            for (final product in data.suggested)
              ProductCard(
                key: ValueKey(product.id),
                product: product,
                showRestaurant: true,
                onTap: () => _push(
                  ProductPage(store: widget.store, productId: product.id!),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DeliveryAddress extends StatelessWidget {
  const _DeliveryAddress({required this.store});

  final CustomerStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store.addressChanges,
      builder: (context, _) {
        final address = store.address;
        return InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: () => pickAddress(context, store),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.primarySoft,
                  child: Icon(
                    Icons.place_outlined,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Giao đến',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        address?.full ??
                            (store.addresses.isLoading
                                ? 'Đang tải địa chỉ'
                                : 'Chọn địa chỉ giao hàng'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.expand_more, color: AppColors.textSecondary),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Trông như ô tìm kiếm, bấm vào thì mở màn hình tìm kiếm.
class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: const InputDecorator(
          decoration: InputDecoration(prefixIcon: Icon(Icons.search, size: 21)),
          child: Text(
            'Tìm món ăn, nhà hàng',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, {this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
            child: const Text('Xem tất cả'),
          ),
      ],
    );
  }
}

class _SideScroll extends StatelessWidget {
  const _SideScroll({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    // Các thẻ cao bằng nhau dù tiêu đề dài ngắn khác nhau.
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: children,
      ),
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.voucher, required this.onUse});

  final Voucher voucher;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            voucher.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Mã ${voucher.code} · đến ${Formatters.date(voucher.endAt)}',
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onUse,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              elevation: 0,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryDark,
              textStyle: const TextStyle(
                fontFamily: 'BeVietnamPro',
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Dùng mã'),
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});

  final FoodCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = category.imageUrl;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            SizedBox.square(
              dimension: 64,
              child: PhotoView(
                photo: imageUrl == null ? null : Photo(url: imageUrl),
                icon: foodIcon(category.name),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
