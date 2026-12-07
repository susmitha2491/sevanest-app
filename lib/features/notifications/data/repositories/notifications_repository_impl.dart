import 'dart:developer' as developer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/domain/repositories/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  final apiClient = ref.watch(apiClientProvider);
  return NotificationsRepositoryImpl(apiClient: apiClient);
});

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl({required this.apiClient});

  final ApiClient apiClient;

  // Active in-memory session cache of fetched notifications & pagination state
  final List<NotificationItemModel> _inboxCache = [];
  bool _hasMore = false;
  int? _totalCount;

  bool get hasMore => _hasMore;
  int? get totalCount => _totalCount;

  void clearCache() {
    _inboxCache.clear();
    _hasMore = false;
    _totalCount = null;
  }

  @override
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (unreadOnly == true) {
      queryParams['unreadOnly'] = 'true';
    }

    final queryString = Uri(queryParameters: queryParams).query;
    final path = '/api/v1/notifications?$queryString';

    try {
      final response = await apiClient.get(path);
      if (response != null && response is Map<String, dynamic>) {
        final list =
            response['data'] ?? response['notifications'] ?? response['items'];
        if (list is List) {
          final parsed = list
              .whereType<Map>()
              .map(
                (item) => NotificationItemModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList();

          if (page <= 1) {
            _inboxCache.clear();
          }
          final seenIds = _inboxCache.map((e) => e.id).toSet();
          for (final item in parsed) {
            if (seenIds.add(item.id)) {
              _inboxCache.add(item);
            }
          }

          final meta = response['meta'];
          if (meta is Map) {
            final total = meta['total'];
            if (total is num) {
              _totalCount = total.toInt();
              _hasMore = _inboxCache.length < _totalCount!;
            } else {
              _hasMore = parsed.length >= limit;
            }
          } else {
            _totalCount = null;
            _hasMore = parsed.length >= limit;
          }
          return List.unmodifiable(_inboxCache);
        }
      }
      _hasMore = false;
      return List.unmodifiable(_inboxCache);
    } catch (e, st) {
      developer.log(
        'Error fetching notifications: $e',
        error: e,
        stackTrace: st,
        name: 'Notifications',
      );
      rethrow;
    }
  }

  @override
  Future<int> getUnreadCount() async {
    try {
      final response = await apiClient.get(
        '/api/v1/notifications/unread-count',
      );
      if (response != null) {
        if (response is Map<String, dynamic>) {
          final count =
              response['count'] ??
              response['unread'] ??
              (response['data'] is Map ? response['data']['count'] : null) ??
              (response['data'] is num ? response['data'] : null);
          if (count is num) {
            return count.toInt();
          }
        } else if (response is num) {
          return response.toInt();
        }
      }
      return 0;
    } catch (e, st) {
      developer.log(
        'Error fetching unread count: $e',
        error: e,
        stackTrace: st,
        name: 'Notifications',
      );
      rethrow;
    }
  }

  @override
  Future<void> markAsRead(String id) async {
    try {
      await apiClient.post('/api/v1/notifications/$id/read');
      final idx = _inboxCache.indexWhere((n) => n.id == id);
      if (idx != -1) {
        _inboxCache[idx] = _inboxCache[idx].copyWith(isRead: true);
      }
    } catch (e, st) {
      developer.log(
        'Error marking notification $id read: $e',
        error: e,
        stackTrace: st,
        name: 'Notifications',
      );
      rethrow;
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await apiClient.post('/api/v1/notifications/read-all');
      for (int i = 0; i < _inboxCache.length; i++) {
        _inboxCache[i] = _inboxCache[i].copyWith(isRead: true);
      }
    } catch (e, st) {
      developer.log(
        'Error marking all notifications read: $e',
        error: e,
        stackTrace: st,
        name: 'Notifications',
      );
      rethrow;
    }
  }

  @override
  Future<void> acknowledgeNotification(
    String id, {
    String eventType = 'RECEIVED',
  }) async {
    try {
      await apiClient.post(
        '/api/v1/notifications/$id/ack',
        body: {'eventType': eventType.toUpperCase()},
      );
    } catch (e) {
      developer.log(
        'Notification ack failed ($id, $eventType): $e',
        name: 'Notifications',
      );
      // Ack is best-effort telemetry, do not crash UI if it fails
    }
  }

  @override
  Future<void> registerDeviceToken(String token, {String? platform}) async {
    final targetPlatform = platform ?? 'ANDROID';
    await apiClient.put(
      '/api/v1/auth/device-token',
      body: {'token': token, 'platform': targetPlatform.toUpperCase()},
    );
  }

  @override
  Future<void> unbindDeviceToken() async {
    await apiClient.delete('/api/v1/auth/device-token');
  }

  @override
  Future<dynamic> sendTestPushNotification({
    required String token,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    final response = await apiClient.post(
      '/api/v1/notifications/test-push',
      body: {'token': token, 'title': title, 'body': body, 'data': data},
    );
    return response;
  }
}
