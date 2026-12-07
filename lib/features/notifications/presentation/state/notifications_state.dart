import 'dart:developer' as developer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';

class NotificationsState {
  const NotificationsState({
    this.notifications = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.currentPage = 1,
    this.totalCount,
    this.errorMessage,
    this.serverUnreadCount,
    this.selectedFilter = 'All',
  });

  final List<NotificationItemModel> notifications;
  final bool isLoading;
  final bool isRefreshing;
  final bool isLoadingMore;
  final bool hasMore;
  final int currentPage;
  final int? totalCount;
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
                n.isVerificationNotification ||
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
    bool? isLoadingMore,
    bool? hasMore,
    int? currentPage,
    int? totalCount,
    String? errorMessage,
    bool clearErrors = false,
    int? serverUnreadCount,
    String? selectedFilter,
  }) {
    return NotificationsState(
      notifications: notifications ?? this.notifications,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      totalCount: totalCount ?? this.totalCount,
      errorMessage: clearErrors ? null : (errorMessage ?? this.errorMessage),
      serverUnreadCount: serverUnreadCount ?? this.serverUnreadCount,
      selectedFilter: selectedFilter ?? this.selectedFilter,
    );
  }
}

class NotificationsNotifier extends Notifier<NotificationsState> {
  static const int _pageSize = 20;

  @override
  NotificationsState build() {
    return const NotificationsState();
  }

  List<NotificationItemModel> _dedupeAndSort(
    List<NotificationItemModel> rawList,
  ) {
    final seen = <String>{};
    final list = <NotificationItemModel>[];
    for (final item in rawList) {
      if (seen.add(item.id)) {
        list.add(item);
      }
    }
    list.sort((a, b) {
      final aDt = a.createdAt;
      final bDt = b.createdAt;
      if (aDt != null && bDt != null) {
        return bDt.compareTo(aDt);
      }
      if (aDt != null) return -1;
      if (bDt != null) return 1;
      return 0;
    });
    return list;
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
        repo.getNotifications(page: 1, limit: _pageSize),
        repo.getUnreadCount(),
      ]);

      if (!ref.mounted) return;

      final rawList = results[0] as List<NotificationItemModel>;
      final unreadCount = results[1] as int;
      final list = _dedupeAndSort(rawList);
      final hasMore = repo is NotificationsRepositoryImpl
          ? repo.hasMore
          : rawList.length >= _pageSize;
      final totalCount =
          repo is NotificationsRepositoryImpl ? repo.totalCount : null;

      state = state.copyWith(
        notifications: list,
        serverUnreadCount: unreadCount,
        currentPage: 1,
        hasMore: hasMore,
        totalCount: totalCount,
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

  Future<void> loadMoreNotifications() async {
    if (!state.hasMore || state.isLoadingMore || state.isLoading) return;
    state = state.copyWith(isLoadingMore: true);

    final nextPage = state.currentPage + 1;
    final repo = ref.read(notificationsRepositoryProvider);
    try {
      final rawList = await repo.getNotifications(
        page: nextPage,
        limit: _pageSize,
      );
      if (!ref.mounted) return;
      final merged = _dedupeAndSort([...state.notifications, ...rawList]);
      final hasMore = repo is NotificationsRepositoryImpl
          ? repo.hasMore
          : merged.length > state.notifications.length &&
              rawList.length >= _pageSize;
      final totalCount =
          repo is NotificationsRepositoryImpl ? repo.totalCount : null;

      state = state.copyWith(
        notifications: merged,
        currentPage: nextPage,
        hasMore: hasMore,
        totalCount: totalCount,
        isLoadingMore: false,
      );
    } catch (e) {
      developer.log('Failed to load more notifications: $e', name: 'Notifications');
      if (!ref.mounted) return;
      state = state.copyWith(isLoadingMore: false);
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
    final existingIdx = state.notifications.indexWhere((n) => n.id == item.id);
    if (existingIdx != -1) {
      return;
    }
    final baseUnread = state.serverUnreadCount ??
        state.notifications.where((n) => !n.isRead).length;
    final newCount = item.isRead ? baseUnread : baseUnread + 1;
    state = state.copyWith(
      notifications: [item, ...state.notifications],
      serverUnreadCount: newCount,
    );
  }

  void reset() {
    state = const NotificationsState();
  }
}

final notificationsStateProvider =
    NotifierProvider<NotificationsNotifier, NotificationsState>(
      NotificationsNotifier.new,
    );
