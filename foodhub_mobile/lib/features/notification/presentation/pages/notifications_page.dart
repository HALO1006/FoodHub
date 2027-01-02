import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/state/loader.dart';
import '../../../../shared/widgets/action_dialogs.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_parts.dart';
import '../../../../shared/widgets/filters.dart';
import '../../../../shared/widgets/load_view.dart';
import '../../../customer/data/repositories/customer_repository.dart';
import '../../../customer/presentation/state/customer_store.dart';
import '../../../order/presentation/pages/order_detail_page.dart';
import '../../data/models/app_notification.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, required this.store});

  final CustomerStore store;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage>
    with ActionRunner {
  CustomerRepository get _repository => widget.store.repository;
  bool _unreadOnly = false;
  late final _notifications = PageLoader<AppNotification>(
    (page) => _repository.notifications(unreadOnly: _unreadOnly, page: page),
  )..load();

  @override
  void dispose() {
    _notifications.dispose();
    super.dispose();
  }

  Future<void> _reload() =>
      Future.wait([_notifications.load(), widget.store.unread.load()]);

  Future<void> _markAllRead() async {
    final done = await perform(() async {
      await _repository.markAllRead();
      return true;
    }, success: 'Đã đánh dấu tất cả là đã đọc');
    if (done != null && mounted) await _reload();
  }

  Future<void> _open(AppNotification notification) async {
    if (!notification.isRead) {
      try {
        await _repository.markRead(notification.id);
      } on ApiException {
        // Vẫn mở nội dung; lần sau thông báo còn ở trạng thái chưa đọc.
      }
      if (!mounted) return;
    }
    final orderId = notification.orderId;
    if (orderId != null) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => OrderDetailPage(store: widget.store, id: orderId),
        ),
      );
    }
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        actions: [
          IconButton(
            tooltip: 'Đánh dấu tất cả là đã đọc',
            icon: const Icon(Icons.done_all),
            onPressed: isBusy ? null : _markAllRead,
          ),
        ],
      ),
      body: PagedListView<AppNotification>(
        loader: _notifications,
        emptyMessage: 'Không có thông báo nào',
        filters: [
          FilterChips<bool>(
            options: const {false: 'Tất cả', true: 'Chưa đọc'},
            selected: _unreadOnly,
            onSelected: (value) {
              setState(() => _unreadOnly = value);
              _notifications.loadFirst();
            },
          ),
        ],
        itemBuilder: (notification) => _NotificationCard(
          key: ValueKey(notification.id),
          notification: notification,
          onTap: () => _open(notification),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isRead = notification.isRead;
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            notification.orderId == null
                ? Icons.local_offer_outlined
                : Icons.receipt_long_outlined,
            color: isRead ? AppColors.textSecondary : AppColors.primaryDark,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: TextStyle(
                    fontWeight: isRead ? FontWeight.w400 : FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notification.body,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      Formatters.dateTime(notification.createdAt),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (!isRead) const AppBadge('Mới', BadgeTone.waiting),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
