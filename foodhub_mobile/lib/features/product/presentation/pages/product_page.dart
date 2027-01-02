import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/choice_tile.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../../shared/widgets/photo_view.dart';
import '../../../cart/data/models/cart.dart';
import '../../../cart/presentation/widgets/quantity_stepper.dart';
import '../../../category/presentation/widgets/food_icon.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../customer/presentation/widgets/cart_actions.dart';
import '../../data/models/product.dart';
import '../widgets/product_card.dart';

/// Chi tiết món: chọn size, topping, số lượng rồi thêm vào giỏ.
class ProductPage extends StatefulWidget {
  const ProductPage({super.key, required this.store, required this.productId});

  final CustomerStore store;
  final String productId;

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage>
    with ActionRunner, CartActions {
  late final _product = DataLoader<Product>(
    () => store.repository.product(widget.productId),
  )..load();
  final _note = TextEditingController();
  final Set<String> _selected = {};
  int _quantity = 1;

  /// Bật sau lần bấm thêm đầu tiên để báo nhóm còn thiếu.
  bool _showErrors = false;

  @override
  CustomerStore get store => widget.store;

  @override
  void dispose() {
    _product.dispose();
    _note.dispose();
    super.dispose();
  }

  int _countIn(OptionGroup group) =>
      group.options.where((option) => _selected.contains(option.id)).length;

  String? _errorOf(OptionGroup group) {
    final least = group.isRequired && group.minSelect < 1 ? 1 : group.minSelect;
    return _countIn(group) < least
        ? 'Vui lòng chọn ít nhất $least lựa chọn'
        : null;
  }

  int _unitPrice(Product product) {
    var price = product.price;
    for (final group in product.optionGroups) {
      for (final option in group.options) {
        if (_selected.contains(option.id)) price += option.extraPrice;
      }
    }
    return price;
  }

  void _toggle(OptionGroup group, ProductOption option) => setState(() {
    if (_selected.remove(option.id)) return;
    // Nhóm chỉ chọn một thì đổi sang lựa chọn mới.
    if (group.maxSelect == 1) {
      _selected.removeAll(group.options.map((option) => option.id));
    }
    _selected.add(option.id!);
  });

  Future<void> _add(Product product) async {
    if (product.optionGroups.any((group) => _errorOf(group) != null)) {
      setState(() => _showErrors = true);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Vui lòng chọn đủ các mục bắt buộc')),
        );
      return;
    }
    final note = _note.text.trim();
    final request = CartItemRequest(
      productId: product.id!,
      quantity: _quantity,
      optionIds: {..._selected},
      note: note.isEmpty ? null : note,
    );
    final added = await putInCart(
      ({required replaceCart}) =>
          store.repository.addToCart(request, replaceCart: replaceCart),
      success: 'Đã thêm ${product.name} vào giỏ',
    );
    if (added && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _product,
      builder: (context, _) {
        final product = _product.error == null ? _product.data : null;
        return DetailScaffold(
          title: 'Chi tiết món',
          body: PageBody(
            onRefresh: _product.load,
            children: [
              LoadView<Product>(loader: _product, builder: _buildContent),
            ],
          ),
          actions: [
            if (product != null)
              AppButton(
                label: product.isAvailable
                    ? 'Thêm vào giỏ · ${Formatters.money(_unitPrice(product) * _quantity)}'
                    : 'Món đã hết',
                isPrimary: true,
                isLarge: true,
                onPressed: isBusy || !product.isAvailable
                    ? null
                    : () => _add(product),
              ),
          ],
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, Product product) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: DetailScaffold.maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            SizedBox(
              height: 200,
              child: PhotoView(
                photo: product.photo,
                icon: foodIcon(product.name),
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (product.restaurantName != null)
                    IconLine(Icons.storefront, product.restaurantName!),
                  const SizedBox(height: 6),
                  ProductPrice(product: product, fontSize: 20),
                  if (product.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(product.description),
                  ],
                ],
              ),
            ),
            for (final group in product.optionGroups) _buildGroup(group),
            SectionCard(
              title: 'Số lượng và ghi chú',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QuantityStepper(
                    value: _quantity,
                    onChanged: (value) => setState(() => _quantity = value),
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Ghi chú cho quán (không bắt buộc)',
                    hint: 'Ví dụ: ít hành, nước dùng để riêng',
                    controller: _note,
                    maxLines: 2,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(_maxNote),
                    ],
                    textInputAction: TextInputAction.newline,
                    keyboardType: TextInputType.multiline,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Giới hạn của máy chủ (`AddCartItemRequest`).
  static const int _maxNote = 500;

  Widget _buildGroup(OptionGroup group) {
    final error = _showErrors ? _errorOf(group) : null;
    final isFull = group.maxSelect > 1 && _countIn(group) >= group.maxSelect;
    return SectionCard(
      title: group.name,
      trailing: AppBadge(
        group.rule,
        group.isRequired ? BadgeTone.waiting : BadgeTone.neutral,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ErrorMessage(error),
          for (final option in group.options)
            ChoiceTile(
              title: option.isAvailable ? option.name : '${option.name} (hết)',
              trailing: '+${Formatters.money(option.extraPrice)}',
              isMultiple: group.maxSelect > 1,
              isSelected: _selected.contains(option.id),
              onTap:
                  !option.isAvailable ||
                      (isFull && !_selected.contains(option.id))
                  ? null
                  : () => _toggle(group, option),
            ),
        ],
      ),
    );
  }
}
