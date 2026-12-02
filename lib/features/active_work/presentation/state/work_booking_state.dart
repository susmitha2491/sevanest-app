import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/data/repositories/work_booking_repository_impl.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/state/wallet_state.dart';

final workBookingRepositoryProvider = Provider<WorkBookingRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return WorkBookingRepositoryImpl(apiClient);
});

class WorkBookingState {
  final bool isLoading;
  final String? errorMessage;
  final List<WorkBookingModel> bookings;
  final String selectedTab; // 'Upcoming', 'In Progress', 'Completed'
  final bool isCheckingIn;
  final bool isProcessingAction;
  final String? actionError;
  final String? actionSuccess;

  const WorkBookingState({
    this.isLoading = false,
    this.errorMessage,
    this.bookings = const [],
    this.selectedTab = 'Upcoming',
    this.isCheckingIn = false,
    this.isProcessingAction = false,
    this.actionError,
    this.actionSuccess,
  });

  WorkBookingState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<WorkBookingModel>? bookings,
    String? selectedTab,
    bool? isCheckingIn,
    bool? isProcessingAction,
    String? actionError,
    String? actionSuccess,
    bool clearActionMessages = false,
  }) {
    return WorkBookingState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      bookings: bookings ?? this.bookings,
      selectedTab: selectedTab ?? this.selectedTab,
      isCheckingIn: isCheckingIn ?? this.isCheckingIn,
      isProcessingAction: isProcessingAction ?? this.isProcessingAction,
      actionError: clearActionMessages
          ? null
          : (actionError ?? this.actionError),
      actionSuccess: clearActionMessages
          ? null
          : (actionSuccess ?? this.actionSuccess),
    );
  }
}

class WorkBookingNotifier extends Notifier<WorkBookingState> {
  @override
  WorkBookingState build() {
    return const WorkBookingState();
  }

  Future<void> loadBookings() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final repo = ref.read(workBookingRepositoryProvider);
    try {
      final list = await repo.getBookings();
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, bookings: list);
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Unable to load bookings. Please check network connection.',
      );
    }
  }

  void selectTab(String tab) {
    state = state.copyWith(selectedTab: tab);
  }

  Future<bool> checkIn(String bookingId) async {
    state = state.copyWith(isCheckingIn: true, clearActionMessages: true);
    final repo = ref.read(workBookingRepositoryProvider);
    try {
      final success = await repo.checkIn(bookingId);
      if (!ref.mounted) return false;
      if (success) {
        final updatedList = await repo.getBookings();
        if (!ref.mounted) return false;
        state = state.copyWith(
          isCheckingIn: false,
          bookings: updatedList,
          selectedTab: 'In Progress',
          actionSuccess: 'Check-in confirmed! Shift started.',
        );
        return true;
      }
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isCheckingIn: false,
        actionError: 'Check-in failed. Please retry: $e',
      );
    }
    if (!ref.mounted) return false;
    state = state.copyWith(isCheckingIn: false);
    return false;
  }

  Future<bool> checkOut(String bookingId) async {
    state = state.copyWith(isProcessingAction: true, clearActionMessages: true);
    final repo = ref.read(workBookingRepositoryProvider);
    try {
      final success = await repo.checkOut(bookingId);
      if (!ref.mounted) return false;
      if (success) {
        final updatedList = await repo.getBookings();
        if (!ref.mounted) return false;
        ref.read(walletStateProvider.notifier).refreshAll();
        state = state.copyWith(
          isProcessingAction: false,
          bookings: updatedList,
          actionSuccess: 'Check-out recorded successfully.',
        );
        return true;
      }
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isProcessingAction: false,
        actionError: 'Check-out failed: $e',
      );
    }
    if (!ref.mounted) return false;
    state = state.copyWith(isProcessingAction: false);
    return false;
  }

  Future<bool> completeBooking(String bookingId) async {
    state = state.copyWith(isProcessingAction: true, clearActionMessages: true);
    final repo = ref.read(workBookingRepositoryProvider);
    try {
      final updated = await repo.completeBooking(bookingId);
      final updatedList = state.bookings
          .map((b) => b.id == updated.id ? updated : b)
          .toList();
      ref.read(walletStateProvider.notifier).refreshAll();
      state = state.copyWith(
        isProcessingAction: false,
        bookings: updatedList,
        selectedTab: 'Completed',
        actionSuccess: 'Booking marked completed.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessingAction: false,
        actionError: 'Failed to complete booking: $e',
      );
      return false;
    }
  }

  Future<bool> cancelBooking(String bookingId, {required String reason}) async {
    state = state.copyWith(isProcessingAction: true, clearActionMessages: true);
    final repo = ref.read(workBookingRepositoryProvider);
    try {
      final updated = await repo.cancelBooking(
        bookingId,
        reason: reason.trim(),
      );
      final updatedList = state.bookings
          .map((b) => b.id == updated.id ? updated : b)
          .toList();
      state = state.copyWith(
        isProcessingAction: false,
        bookings: updatedList,
        actionSuccess: 'Booking cancelled.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessingAction: false,
        actionError: 'Failed to cancel booking: $e',
      );
      return false;
    }
  }

  Future<bool> proposeSlot(
    String bookingId, {
    required String proposedAt,
    String? note,
  }) async {
    state = state.copyWith(isProcessingAction: true, clearActionMessages: true);
    final repo = ref.read(workBookingRepositoryProvider);
    try {
      final updated = await repo.proposeSlot(
        bookingId,
        proposedAt: proposedAt,
        note: note,
      );
      final updatedList = state.bookings
          .map((b) => b.id == updated.id ? updated : b)
          .toList();
      state = state.copyWith(
        isProcessingAction: false,
        bookings: updatedList,
        actionSuccess: 'Shift reschedule proposal sent to customer.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessingAction: false,
        actionError: 'Failed to propose schedule slot: $e',
      );
      return false;
    }
  }

  void reset() {
    state = const WorkBookingState();
  }
}

final workBookingStateProvider =
    NotifierProvider<WorkBookingNotifier, WorkBookingState>(
      WorkBookingNotifier.new,
    );
