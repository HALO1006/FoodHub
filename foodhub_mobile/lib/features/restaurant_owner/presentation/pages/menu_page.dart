import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../../category/data/models/food_category.dart';
import '../../../product/data/models/product.dart';
import '../../data/repositories/restaurant_owner_repository.dart';
import 'product_form_page.dart';

/// Tab "Thực đơn": các món của nhà hàng.
class MenuPage extends StatefulWidget {
  const MenuPage({super.key, required this.repository});

  final RestaurantOwnerRepository repository;

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> with ActionRunner {
  String _keyword = '';
  String? _categoryId;
  bool? _isAvailable;
  late final _categories = DataLoader<List<FoodCategory>>(
    widget.repository.categories,
  )..load();
  late final _products = PageLoader<Product>(
    (page) => widget.repository.products(
      keyword: _keyword,
      categoryId: _categoryId,
      isAvailable: _isAvailable,
      page: page,
    ),
  )..load();

  @override
  void dispose() {
    _categories.dispose();
    _products.dispose();
    super.dispose();
  }

  void _filter(VoidCallback change) {
    setState(change);
    _products.loadFirst();
  }

  Future<void> _openForm([Product? product]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProductFormPage(
          repository: widget.repository,
          productId: product?.id,
        ),
      ),
    );
    if (saved == true && mounted) await _products.load();
  }

  Future<void> _setAvailable(Product product, bool isAvailable) async {
    final updated = await perform(
      () => widget.repository.setProductAvailable(
        product.id!,
        isAvailable: isAvailable,
      ),
      success: isAvailable
          ? 'Đã mở bán ${product.name}'
          : 'Đã tạm ngừng bán ${product.name}',
    );
    if (updated != null && mounted) await _products.load();
  }

  Future<void> _delete(Product product) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa món?',
      message: '${product.name} sẽ bị xóa khỏi thực đơn.',
      confirmLabel: 'Xóa món',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    final deleted = await perform(() async {
      await widget.repository.deleteProduct(product.id!);
      return true;
    }, success: 'Đã xóa ${product.name}');
    if (deleted != null && mounted) await _products.load();
  }

  @override
  Widget build(BuildContext context) {
    return PagedListView<Product>(
      loader: _products,
      emptyMessage: 'Không có món nào phù hợp',
      filters: [
        AppButton(
          label: 'Thêm món',
          isPrimary: true,
          isLarge: true,
          onPressed: _openForm,
        ),
        SearchField(
          hint: 'Tìm tên món',
          onChanged: (value) => _filter(() => _keyword = value),
        ),
        ListenableBuilder(
          listenable: _categories,
          builder: (context, _) => FilterChips<String?>(
            isScrollable: true,
            options: {
              null: 'Mọi danh mục',
              for (final category in _categories.data ?? const <FoodCategory>[])
                category.id: category.name,
            },
            selected: _categoryId,
            onSelected: (id) => _filter(() => _categoryId = id),
          ),
        ),
        FilterChips<bool?>(
          isScrollable: true,
          options: const {null: 'Tất cả', true: 'Còn bán', false: 'Hết món'},
          selected: _isAvailable,
          onSelected: (value) => _filter(() => _isAvailable = value),
        ),
      ],
      itemBuilder: (product) => _ProductCard(
        key: ValueKey(product.id),
        product: product,
        isBusy: isBusy,
        onEdit: () => _openForm(product),
        onDelete: () => _delete(product),
        onAvailableChanged: (value) => _setAvailable(product, value),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    super.key,
    required this.product,
    required this.isBusy,
    required this.onEdit,
    required this.onDelete,
    required this.onAvailableChanged,
  });

  final Product product;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onAvailableChanged;

  @override
  Widget build(BuildContext context) {
    const secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox.square(
                dimension: 72,
                child: PhotoView(
                  photo: product.photo,
                  icon: Icons.restaurant_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          Formatters.money(product.price),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        if (product.salePrice != null)
                          Text(
                            Formatters.money(product.basePrice),
                            style: secondary.copyWith(
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                      ],
                    ),
                    Text(
                      '${product.categoryName ?? 'Chưa có danh mục'} · đã bán ${Formatters.number(product.soldCount)}',
                      style: secondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(product.isAvailable ? 'Còn bán' : 'Hết món'),
            value: product.isAvailable,
            onChanged: isBusy ? null : onAvailableChanged,
          ),
          ActionRow(
            children: [
              AppButton(
                label: 'Xóa',
                isDanger: true,
                onPressed: isBusy ? null : onDelete,
              ),
              AppButton(label: 'Sửa', onPressed: isBusy ? null : onEdit),
            ],
          ),
        ],
      ),
    );
  }
}
