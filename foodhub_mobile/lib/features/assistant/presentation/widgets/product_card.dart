import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/network/api_scope.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/food_image.dart';
import '../../../cart/data/models/cart.dart';
import '../../../cart/data/repositories/cart_repository.dart';
import '../../../product/data/repositories/product_repository.dart';
import '../../../product/presentation/widgets/option_sheet.dart';
import '../../../restaurant/data/repositories/restaurant_repository.dart';
import '../../../restaurant/presentation/widgets/restaurant_sheet.dart';
import '../../data/models/assistant_models.dart';

/// Thẻ món do trợ lý gợi ý. [compact] dùng cho món thứ hai trở đi.
class ProductCard extends StatefulWidget {
  const ProductCard(
    this.product, {
    super.key,
    required this.canBuy,
    this.compact = false,
  });

  final ProductCardData product;

  /// Chỉ khách hàng mới có giỏ hàng.
  final bool canBuy;
  final bool compact;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _busy = false;

  ProductCardData get _product => widget.product;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openRestaurant() => _run(() async {
    final restaurant = await RestaurantRepository(ApiScope.of(context))
        .find(_product.restaurantId);
    if (mounted) await showRestaurantSheet(context, restaurant);
  });

  Future<void> _addToCart() => _run(() async {
    final api = ApiScope.of(context);
    final groups = await ProductRepository(api).optionGroups(_product.id);
    if (!mounted) return;
    Set<String>? options = const {};
    if (groups.isNotEmpty) {
      options = await showOptionSheet(
        context,
        productName: _product.name,
        price: _product.price,
        groups: groups,
      );
    }
    if (options == null) return;
    final cart = await _add(CartRepository(api), options);
    if (cart != null) {
      _toast('Đã thêm ${_product.name}. Giỏ hàng có ${cart.itemCount} món.');
    }
  });

  Future<Cart?> _add(CartRepository repository, Set<String> options) async {
    try {
      return await repository.addItem(_product.id, optionIds: options);
    } on ApiException catch (e) {
      if (e.code != CartRepository.restaurantConflict) rethrow;
      if (!mounted || !await _confirmReplace()) return null;
      return repository.addItem(
        _product.id,
        optionIds: options,
        replaceCart: true,
      );
    }
  }

  Future<bool> _confirmReplace() async {
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thay giỏ hàng?'),
        content: const Text(
          'Giỏ hàng đang có món của quán khác. Thêm món này sẽ xóa các món đó.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Thay giỏ hàng'),
          ),
        ],
      ),
    );
    return replace ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: widget.compact ? _buildCompact() : _buildFull(),
    );
  }

  Widget _buildFull() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            FoodImage(_product.imageUrl, width: double.infinity, height: 150),
            if (_product.restaurantRatingCount > 0)
              Positioned(
                left: 10,
                top: 10,
                child: _Badge(
                  icon: Icons.star,
                  '${_product.restaurantRating.toStringAsFixed(1)} (${_product.restaurantRatingCount})',
                ),
              ),
            if (_product.onSale)
              Positioned(
                right: 10,
                top: 10,
                child: _Badge(
                  '-${_product.discountPercent}%',
                  color: AppColors.primaryDark,
                ),
              ),
            Positioned(
              left: 10,
              bottom: 10,
              child: _Badge(
                icon: Icons.schedule,
                'Chuẩn bị ${_product.preparationMinutes}p',
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_product.name} - ${_product.restaurantName}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              _buildTags(),
              const SizedBox(height: 8),
              _buildPrice(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _CardButton(
                      icon: Icons.storefront,
                      label: 'Xem quán',
                      background: AppColors.muted,
                      foreground: AppColors.text,
                      onPressed: _busy ? null : _openRestaurant,
                    ),
                  ),
                  if (widget.canBuy) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: _CardButton(
                        icon: Icons.add_shopping_cart,
                        label: 'Thêm vào giỏ',
                        background: AppColors.primary,
                        foreground: Colors.white,
                        onPressed: _busy ? null : _addToCart,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompact() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FoodImage(_product.imageUrl, width: 76, height: 76),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (_product.restaurantRatingCount > 0) ...[
                          const Icon(
                            Icons.star,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          Text(
                            ' ${_product.restaurantRating.toStringAsFixed(1)} • ',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                        Flexible(
                          child: Text(
                            'Chuẩn bị ${_product.preparationMinutes}p',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _product.restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildTags(),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildPrice()),
              const SizedBox(width: 8),
              if (widget.canBuy)
                _CardButton(
                  icon: Icons.add,
                  label: 'Thêm vào giỏ',
                  background: AppColors.primarySoft,
                  foreground: AppColors.primaryDark,
                  onPressed: _busy ? null : _addToCart,
                )
              else
                _CardButton(
                  icon: Icons.storefront,
                  label: 'Xem quán',
                  background: AppColors.muted,
                  foreground: AppColors.text,
                  onPressed: _busy ? null : _openRestaurant,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTags() {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        if (_product.description?.isNotEmpty ?? false)
          _Tag(_product.description!),
        if (_product.soldCount > 0)
          _Tag('Đã bán ${_product.soldCount}', color: AppColors.success),
      ],
    );
  }

  Widget _buildPrice() {
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Text(
          formatMoney(_product.price),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
        if (_product.onSale)
          Text(
            formatMoney(_product.basePrice),
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              decoration: TextDecoration.lineThrough,
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.icon, this.color = const Color(0xB3000000)});

  final String text;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.color = AppColors.muted});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 17),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
