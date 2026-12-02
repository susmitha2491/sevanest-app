import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';

abstract class NotificationsRepository {
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  });

  Future<int> getUnreadCount();

  Future<void> markAsRead(String id);

  Future<void> markAllAsRead();

  Future<void> acknowledgeNotification(
    String id, {
    String eventType = 'RECEIVED',
  });

  Future<void> registerDeviceToken(String token, {String? platform});

  Future<void> unbindDeviceToken();

  Future<dynamic> sendTestPushNotification({
    required String token,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  });
}
