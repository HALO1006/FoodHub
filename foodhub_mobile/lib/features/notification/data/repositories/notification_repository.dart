import '../../../../shared/models/page_result.dart';
import '../models/app_notification.dart';

abstract interface class NotificationRepository {
  Future<int> unreadCount();
  Future<PageResult<AppNotification>> notifications({
    bool unreadOnly = false,
    int page = 0,
  });
  Future<void> markRead(String id);
  Future<void> markAllRead();
}
