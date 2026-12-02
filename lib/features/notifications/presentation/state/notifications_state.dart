import 'dart:developer' as developer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';

class NotificationsState {
  const NotificationsState({
    this.notifications = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.errorMessage,
    this.serverUnreadCount,
    this.selectedFilter = 'All',
  });

  final List<NotificationItemModel> notifications;
  final bool isLoading;
  final bool isRefreshing;
  final String? errorMessage;
  final int? serverUnreadCount;
  final String selectedFilter;

  int get unreadCount =>
      serverUnreadCount ?? notifications.where((n) => !n.isRead).length;

  List<NotificationItemModel> get filteredNotifications {
    if (selectedFilter == 'All') return notifications;
    if (selectedFilter == 'Unread') {
      return notifications.where((n) => !n.isRead).toList();
    }
    if (selectedFilter == 'Booking') {
      return notifications
          .where(
            (n) =>
                n.category.contains('BOOKING') ||
                n.category.contains('JOB') ||
                n.category.contains('INTERVIEW'),
          )
          .toList();
    }
    if (selectedFilter == 'System') {
      return notifications
          .where(
            (n) =>
                n.category.contains('SYSTEM') ||
                n.category.contains('VERIF') ||
                n.category.contains('ACTIVAT'),
          )
          .toList();
    }
    if (selectedFilter == 'Support') {
      return notifications
          .where((n) => n.category.contains('SUPPORT'))
          .toList();
    }
    final upper = selectedFilter.toUpperCase();
    return notifications
        .where((n) => n.category.toUpperCase().contains(upper))
        .toList();
  }

  NotificationsState copyWith({
    List<NotificationItemModel>? notifications,
    bool? isLoading,
    bool? isRefreshing,
    String? errorMessage,
    bool clearErrors = false,
    int? serverUnreadCount,
    String? selectedFilter,
  }) {
    return NotificationsState(
      notifications: notifications ?? this.notifications,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      errorMessage: clearErrors ? null : (errorMessage ?? this.errorMessage),
      serverUnreadCount: serverUnreadCount ?? this.serverUnreadCount,
      selectedFilter: selectedFilter ?? this.selectedFilter,
    );
  }
}

class NotificationsNotifier extends Notifier<NotificationsState> {
  @override
  NotificationsState build() {
    return const NotificationsState();
  }

  Future<void> loadNotifications({bool isRefresh = false}) async {
    if (isRefresh) {
      state = state.copyWith(isRefreshing: true, clearErrors: true);
    } else {
      state = state.copyWith(isLoading: true, clearErrors: true);
    }

    final repo = ref.read(notificationsRepositoryProvider);

    try {
      final results = await Future.wait([
        repo.getNotifications(),
        repo.getUnreadCount(),
      ]);

      if (!ref.mounted) return;

      final list = results[0] as List<NotificationItemModel>;
      final unreadCount = results[1] as int;

      state = state.copyWith(
        notifications: list,
        serverUnreadCount: unreadCount,
        isLoading: false,
        isRefreshing: false,
        clearErrors: true,
      );
    } catch (e, st) {
      developer.log(
        'Failed to load notifications: $e',
        error: e,
        stackTrace: st,
        name: 'Notifications',
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage:
            'Unable to load notifications. Please check your network and try again.',
      );
    }
  }

  Future<void> refreshUnreadCount() async {
    final repo = ref.read(notificationsRepositoryProvider);
    try {
      final count = await repo.getUnreadCount();
      if (!ref.mounted) return;
      state = state.copyWith(serverUnreadCount: count);
    } catch (_) {}
  }

  Future<void> refreshInboxAndBadge() async {
    await loadNotifications(isRefresh: true);
  }

  void setFilter(String filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  Future<void> markAsRead(String id) async {
    final wasUnread = state.notifications.any((n) => n.id == id && !n.isRead);
    final updated = state.notifications.map((n) {
      if (n.id == id) return n.copyWith(isRead: true);
      return n;
    }).toList();

    final newCount =
        wasUnread &&
            state.serverUnreadCount != null &&
            state.serverUnreadCount! > 0
        ? state.serverUnreadCount! - 1
        : state.serverUnreadCount ?? 0;

    state = state.copyWith(notifications: updated, serverUnreadCount: newCount);

    final repo = ref.read(notificationsRepositoryProvider);
    try {
      await Future.wait([
        repo.markAsRead(id),
        repo.acknowledgeNotification(id, eventType: 'TAPPED'),
      ]);
    } catch (e) {
      developer.log('Error syncing markAsRead: $e', name: 'Notifications');
    }
  }

  Future<void> markAllAsRead() async {
    final updated = state.notifications
        .map((n) => n.copyWith(isRead: true))
        .toList();

    state = state.copyWith(notifications: updated, serverUnreadCount: 0);

    final repo = ref.read(notificationsRepositoryProvider);
    try {
      await repo.markAllAsRead();
    } catch (e) {
      developer.log('Error syncing markAllAsRead: $e', name: 'Notifications');
    }
  }

  Future<void> acknowledge(String id, {String eventType = 'RECEIVED'}) async {
    final repo = ref.read(notificationsRepositoryProvider);
    await repo.acknowledgeNotification(id, eventType: eventType);
  }

  void addNotification(NotificationItemModel item) {
    final newCount = (state.serverUnreadCount ?? 0) + 1;
    // Check if notification already exists in list to avoid duplicates
    final exists = state.notifications.any((n) => n.id == item.id);
    if (!exists) {
      state = state.copyWith(
        notifications: [item, ...state.notifications],
        serverUnreadCount: newCount,
      );
    }
  }

  void reset() {
    state = const NotificationsState();
  }
}

final notificationsStateProvider =
    NotifierProvider<NotificationsNotifier, NotificationsState>(
      NotificationsNotifier.new,
    );
