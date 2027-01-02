import 'package:material_ui/material_ui.dart';

import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../category/data/models/food_category.dart';
import '../../data/repositories/admin_repository.dart';
import '../widgets/status_badge.dart';
import 'category_form_page.dart';

class CategoryListPage extends StatefulWidget {
  const CategoryListPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<CategoryListPage> createState() => _CategoryListPageState();
}

class _CategoryListPageState extends State<CategoryListPage> with ActionRunner {
  String _keyword = '';

  late final PageLoader<FoodCategory> _loader = PageLoader(
    (page) => widget.repository.categories(keyword: _keyword, page: page),
  );

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _openForm([FoodCategory? category]) async {
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) =>
            CategoryFormPage(repository: widget.repository, category: category),
      ),
    );
    if (saved == true && mounted) await _loader.load();
  }

  Future<void> _delete(FoodCategory category) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa danh mục?',
      message: 'Danh mục "${category.name}" sẽ bị xóa khỏi hệ thống.',
      confirmLabel: 'Xóa',
      isDanger: true,
    );
    if (!confirmed) return;
    final deleted = await perform(() async {
      await widget.repository.deleteCategory(category.id!);
      return true;
    }, success: 'Đã xóa danh mục ${category.name}');
    if (deleted != null) await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return PagedListView<FoodCategory>(
      loader: _loader,
      emptyMessage: 'Không tìm thấy danh mục phù hợp',
      filters: [
        AppButton(
          label: 'Thêm danh mục',
          isPrimary: true,
          onPressed: _openForm,
        ),
        SearchField(
          hint: 'Tìm tên danh mục',
          onChanged: (value) {
            _keyword = value;
            _loader.loadFirst();
          },
        ),
      ],
      itemBuilder: (category) => AppCard(
        onTap: () => _openForm(category),
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  CardHeading(
                    icon: Icons.restaurant_menu_outlined,
                    title: category.name,
                    badge: StatusBadge.visibility(isActive: category.isActive),
                  ),
                  IconLine(
                    Icons.sort,
                    'Thứ tự hiển thị: ${category.displayOrder}',
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Xóa ${category.name}',
              icon: const Icon(Icons.delete_outline),
              onPressed: isBusy ? null : () => _delete(category),
            ),
          ],
        ),
      ),
    );
  }
}
