import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../models/page_result.dart';
import '../state/loader.dart';
import 'app_parts.dart';

/// Hiện vòng xoay, lỗi kèm nút thử lại, hoặc nội dung của [loader].
class LoadView<T extends Object> extends StatelessWidget {
  const LoadView({super.key, required this.loader, required this.builder});

  final Loader<T> loader;
  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: loader,
      builder: (context, _) {
        final data = loader.data;
        if (loader.error != null) {
          return StateMessage(
            icon: Icons.cloud_off_outlined,
            message: loader.error!,
            onRetry: loader.load,
          );
        }
        if (data == null) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(48),
              child: CircularProgressIndicator(semanticsLabel: 'Đang tải'),
            ),
          );
        }
        return Stack(
          children: [
            builder(context, data),
            if (loader.isLoading)
              const Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  semanticsLabel: 'Đang tải',
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Thông báo giữa màn hình khi không có dữ liệu hoặc tải lỗi.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.message,
    this.onRetry,
    this.actionLabel = 'Thử lại',
    this.isProminent = false,
  });

  final IconData icon;
  final String message;
  final VoidCallback? onRetry;
  final String actionLabel;

  /// Nút là việc chính của màn hình, không phải nút thử lại.
  final bool isProminent;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.primarySoft,
              child: Icon(icon, size: 28, color: AppColors.primaryDark),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              AppButton(
                label: actionLabel,
                isPrimary: isProminent,
                isLarge: isProminent,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Vùng cuộn của một màn hình, có thể kéo xuống để tải lại.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.onRefresh});

  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final scroll = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0) const SizedBox(height: 12),
                child,
              ],
            ],
          ),
        ),
      ),
    );
    return onRefresh == null
        ? scroll
        : RefreshIndicator(onRefresh: onRefresh!, child: scroll);
  }
}

/// Danh sách phân trang: bộ lọc ở trên, thẻ ở giữa, nút chuyển trang ở dưới.
class PagedListView<T> extends StatelessWidget {
  const PagedListView({
    super.key,
    required this.loader,
    required this.filters,
    required this.itemBuilder,
    required this.emptyMessage,
  });

  final PageLoader<T> loader;
  final List<Widget> filters;
  final Widget Function(T item) itemBuilder;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return PageBody(
      onRefresh: loader.load,
      children: [
        ...filters,
        LoadView<PageResult<T>>(
          loader: loader,
          builder: (context, result) => result.content.isEmpty
              ? SizedBox(
                  width: double.infinity,
                  child: StateMessage(
                    icon: Icons.inbox_outlined,
                    message: emptyMessage,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ResponsiveGrid(
                      children: [
                        for (final item in result.content) itemBuilder(item),
                      ],
                    ),
                    const SizedBox(height: 8),
                    PageControls(
                      page: result.page,
                      size: result.size,
                      total: result.totalElements,
                      onChanged: loader.goTo,
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class PageControls extends StatelessWidget {
  const PageControls({
    super.key,
    required this.page,
    required this.size,
    required this.total,
    required this.onChanged,
  });

  final int page;
  final int size;
  final int total;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final first = page * size + 1;
    final last = (first + size - 1).clamp(first, total);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Trang trước',
          icon: const Icon(Icons.chevron_left),
          onPressed: page == 0 ? null : () => onChanged(page - 1),
        ),
        Flexible(
          child: Text(
            '$first–$last / $total',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        IconButton(
          tooltip: 'Trang sau',
          icon: const Icon(Icons.chevron_right),
          onPressed: last >= total ? null : () => onChanged(page + 1),
        ),
      ],
    );
  }
}
