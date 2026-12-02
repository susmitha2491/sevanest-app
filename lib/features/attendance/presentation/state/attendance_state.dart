import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_model.dart';
import 'package:sevanest_worker_app/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:sevanest_worker_app/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/state/wallet_state.dart';

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AttendanceRepositoryImpl(apiClient);
});

class AttendanceState {
  final bool isLoading;
  final bool isSaving;
  final bool isCheckingIn;
  final bool isCheckingOut;
  final String? errorMessage;
  final String? actionSuccess;
  final List<AttendanceRecordModel> history;
  final String? selectedStatus; // 'PRESENT', 'ABSENT', 'HALF_DAY', 'ON_LEAVE'
  final DateTime selectedDate;
  final String notes;
  final Map<String, String> fieldErrors;
  final bool saveSuccess;

  AttendanceState({
    this.isLoading = false,
    this.isSaving = false,
    this.isCheckingIn = false,
    this.isCheckingOut = false,
    this.errorMessage,
    this.actionSuccess,
    this.history = const [],
    this.selectedStatus,
    DateTime? selectedDate,
    this.notes = '',
    this.fieldErrors = const {},
    this.saveSuccess = false,
  }) : selectedDate = selectedDate ?? DateTime.now();

  AttendanceRecordModel? get todayRecord {
    final now = DateTime.now();
    for (final r in history) {
      if (r.date.year == now.year &&
          r.date.month == now.month &&
          r.date.day == now.day) {
        return r;
      }
    }
    return null;
  }

  bool get isCheckedIn => todayRecord?.isCheckedIn ?? false;
  bool get isCheckedOut => todayRecord?.isCheckedOut ?? false;
  DateTime? get checkInAt => todayRecord?.checkInAt;
  DateTime? get checkOutAt => todayRecord?.checkOutAt;
  String? get formattedCheckInTime => todayRecord?.formattedCheckInTime;
  String? get formattedCheckOutTime => todayRecord?.formattedCheckOutTime;

  AttendanceState copyWith({
    bool? isLoading,
    bool? isSaving,
    bool? isCheckingIn,
    bool? isCheckingOut,
    String? errorMessage,
    String? actionSuccess,
    List<AttendanceRecordModel>? history,
    String? selectedStatus,
    DateTime? selectedDate,
    String? notes,
    Map<String, String>? fieldErrors,
    bool? saveSuccess,
    bool clearActionMessages = false,
  }) {
    return AttendanceState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isCheckingIn: isCheckingIn ?? this.isCheckingIn,
      isCheckingOut: isCheckingOut ?? this.isCheckingOut,
      errorMessage: clearActionMessages
          ? null
          : (errorMessage ?? this.errorMessage),
      actionSuccess: clearActionMessages
          ? null
          : (actionSuccess ?? this.actionSuccess),
      history: history ?? this.history,
      selectedStatus: selectedStatus ?? this.selectedStatus,
      selectedDate: selectedDate ?? this.selectedDate,
      notes: notes ?? this.notes,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      saveSuccess: saveSuccess ?? this.saveSuccess,
    );
  }
}

class AttendanceNotifier extends Notifier<AttendanceState> {
  String _bookingId = 'bk-7821';

  @override
  AttendanceState build() {
    return AttendanceState();
  }

  Future<void> setBookingId(String bookingId) async {
    _bookingId = bookingId;
    await loadHistory(bookingId);
  }

  Future<void> loadHistory([String? bookingId]) async {
    final bId = bookingId ?? _bookingId;
    state = state.copyWith(isLoading: true, clearActionMessages: true);
    final repo = ref.read(attendanceRepositoryProvider);
    try {
      final list = await repo.getAttendanceHistory(bId);
      state = state.copyWith(isLoading: false, history: list);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load attendance records.',
      );
    }
  }

  void setStatus(String status) {
    final updatedErrors = Map<String, String>.from(state.fieldErrors);
    updatedErrors.remove('status');

    if (status == 'PRESENT' || status == 'HALF_DAY') {
      updatedErrors.remove('notes');
    }

    state = state.copyWith(
      selectedStatus: status,
      fieldErrors: updatedErrors,
      saveSuccess: false,
    );
  }

  void setNotes(String notes) {
    final updatedErrors = Map<String, String>.from(state.fieldErrors);
    if ((state.selectedStatus == 'ABSENT' ||
            state.selectedStatus == 'ON_LEAVE') &&
        notes.trim().length >= 5) {
      updatedErrors.remove('notes');
    }
    state = state.copyWith(
      notes: notes,
      fieldErrors: updatedErrors,
      saveSuccess: false,
    );
  }

  void setDate(DateTime date) {
    final updatedErrors = Map<String, String>.from(state.fieldErrors);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final chosen = DateTime(date.year, date.month, date.day);

    if (!chosen.isAfter(today)) {
      updatedErrors.remove('date');
    }
    state = state.copyWith(
      selectedDate: date,
      fieldErrors: updatedErrors,
      saveSuccess: false,
    );
  }

  bool validateAll() {
    final errors = <String, String>{};

    // 1. Status validation
    if (state.selectedStatus == null || state.selectedStatus!.trim().isEmpty) {
      errors['status'] = 'Please select an attendance status before saving.';
    }

    // 2. Reason validation for ABSENT or ON_LEAVE
    if (state.selectedStatus == 'ABSENT' ||
        state.selectedStatus == 'ON_LEAVE') {
      if (state.notes.trim().isEmpty) {
        errors['notes'] = 'Please enter a valid reason for absence or leave.';
      } else if (state.notes.trim().length < 5) {
        errors['notes'] = 'Reason must be at least 5 characters long.';
      }
    }

    // 3. Date validation
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final chosen = DateTime(
      state.selectedDate.year,
      state.selectedDate.month,
      state.selectedDate.day,
    );
    if (chosen.isAfter(today)) {
      errors['date'] = 'Attendance cannot be logged for future dates.';
    }

    state = state.copyWith(fieldErrors: errors);
    return errors.isEmpty;
  }

  Future<bool> saveAttendance({String bookingReference = '#BK-7821'}) async {
    if (!validateAll()) {
      return false;
    }

    state = state.copyWith(
      isSaving: true,
      clearActionMessages: true,
      saveSuccess: false,
    );
    final repo = ref.read(attendanceRepositoryProvider);

    // Note: Do not fabricate check-in timestamps locally; check-in timestamps are authoritative from backend check-in endpoint.
    final record = AttendanceRecordModel(
      id: 'att-${DateTime.now().millisecondsSinceEpoch}',
      bookingId: _bookingId,
      bookingReference: bookingReference,
      date: state.selectedDate,
      status: state.selectedStatus!,
      notes: state.notes.trim().isNotEmpty ? state.notes.trim() : null,
      idempotencyKey: 'idemp-${DateTime.now().millisecondsSinceEpoch}',
    );

    try {
      final success = await repo.markAttendance(record);
      if (success) {
        final list = await repo.getAttendanceHistory(_bookingId);
        state = state.copyWith(
          isSaving: false,
          history: list,
          saveSuccess: true,
          actionSuccess: 'Attendance recorded successfully.',
          notes: '',
          selectedStatus: null,
          fieldErrors: {},
        );
        return true;
      } else {
        state = state.copyWith(
          isSaving: false,
          errorMessage: 'Failed to save attendance. Please retry.',
        );
      }
    } catch (e) {
      String userMessage =
          'Network error while recording attendance. Please retry.';
      if (e is Failure && e.message.isNotEmpty) {
        userMessage = e.message;
      }
      state = state.copyWith(
        isSaving: false,
        errorMessage: userMessage,
      );
    }
    return false;
  }

  Future<bool> checkIn({required String bookingId}) async {
    // 1. Guard against duplicate check-in or concurrent in-flight requests
    if (state.isCheckedIn) {
      state = state.copyWith(
        errorMessage: 'Check-in has already been recorded for today.',
      );
      return false;
    }
    if (state.isCheckingIn) {
      return false;
    }

    state = state.copyWith(
      isCheckingIn: true,
      isSaving: true,
      clearActionMessages: true,
    );
    final repo = ref.read(attendanceRepositoryProvider);

    // 2. Authoritative backend refresh before submission (handles retries after timeouts)
    try {
      final latestHistory = await repo.getAttendanceHistory(bookingId);
      final now = DateTime.now();
      final todayRec = latestHistory.where((r) =>
          r.bookingId == bookingId &&
          r.date.year == now.year &&
          r.date.month == now.month &&
          r.date.day == now.day).firstOrNull;

      if (todayRec != null && todayRec.isCheckedIn) {
        state = state.copyWith(
          isCheckingIn: false,
          isSaving: false,
          history: latestHistory,
          saveSuccess: true,
          actionSuccess:
              '✓ Checked in successfully at ${todayRec.formattedCheckInTime ?? 'now'}.',
        );
        return true;
      }
    } catch (_) {
      // Continue to check-in endpoint if history check is inconclusive
    }

    try {
      final rec = await repo.checkIn(bookingId);
      final list = await repo.getAttendanceHistory(bookingId);
      final updatedList = List<AttendanceRecordModel>.from(list);
      if (rec != null) {
        final now = rec.date;
        final idx = updatedList.indexWhere((e) =>
            e.bookingId == bookingId &&
            e.date.year == now.year &&
            e.date.month == now.month &&
            e.date.day == now.day);
        if (idx >= 0) {
          updatedList[idx] = rec;
        } else {
          updatedList.insert(0, rec);
        }
      }
      final timeDisplay = rec?.formattedCheckInTime ?? 'now';
      state = state.copyWith(
        isCheckingIn: false,
        isSaving: false,
        history: updatedList,
        saveSuccess: true,
        actionSuccess: '✓ Checked in successfully at $timeDisplay.',
      );
      return true;
    } catch (e) {
      String userMessage = 'Check-in failed. Please verify booking status.';
      if (e is Failure) {
        if (e.code == 'ATTENDANCE_ALREADY_RECORDED' ||
            (e.statusCode == 409 &&
                e.message.contains('ATTENDANCE_ALREADY_RECORDED'))) {
          userMessage =
              'Attendance or check-in has already been recorded for today.';
        } else if (e.code == 'BOOKING_NOT_ACTIVE' ||
            (e.statusCode == 409 &&
                e.message.contains('BOOKING_NOT_ACTIVE'))) {
          userMessage = 'This booking is not active yet.';
        } else if (e.statusCode == 404) {
          userMessage = 'Booking not found or not assigned to you.';
        } else if (e is NetworkFailure) {
          userMessage =
              'Network connection issue. Please check your internet and retry.';
        } else if (e.message.isNotEmpty) {
          userMessage = e.message;
        }
      }
      state = state.copyWith(
        isCheckingIn: false,
        isSaving: false,
        errorMessage: userMessage,
      );
      return false;
    }
  }

  Future<bool> checkOut({required String bookingId}) async {
    // 1. Disallow check-out before check-in
    if (!state.isCheckedIn) {
      state = state.copyWith(
        errorMessage: 'Check-in is required before checking out.',
      );
      return false;
    }
    // 2. Disallow duplicate check-out or concurrent in-flight requests
    if (state.isCheckedOut) {
      state = state.copyWith(
        errorMessage: 'Shift has already been checked out for today.',
      );
      return false;
    }
    if (state.isCheckingOut) {
      return false;
    }

    state = state.copyWith(
      isCheckingOut: true,
      isSaving: true,
      clearActionMessages: true,
    );
    final repo = ref.read(attendanceRepositoryProvider);

    // 3. Authoritative backend refresh before submission (handles retries after timeouts)
    try {
      final latestHistory = await repo.getAttendanceHistory(bookingId);
      final now = DateTime.now();
      final todayRec = latestHistory.where((r) =>
          r.bookingId == bookingId &&
          r.date.year == now.year &&
          r.date.month == now.month &&
          r.date.day == now.day).firstOrNull;

      if (todayRec != null && todayRec.isCheckedOut) {
        try {
          ref.read(walletStateProvider.notifier).refreshAll();
        } catch (_) {}
        state = state.copyWith(
          isCheckingOut: false,
          isSaving: false,
          history: latestHistory,
          saveSuccess: true,
          actionSuccess:
              '✓ Shift completed! Checked out at ${todayRec.formattedCheckOutTime ?? 'now'}.',
        );
        return true;
      }
    } catch (_) {
      // Continue to check-out endpoint if history check is inconclusive
    }

    try {
      final rec = await repo.checkOut(bookingId);
      final list = await repo.getAttendanceHistory(bookingId);
      final updatedList = List<AttendanceRecordModel>.from(list);
      if (rec != null) {
        final now = rec.date;
        final idx = updatedList.indexWhere((e) =>
            e.bookingId == bookingId &&
            e.date.year == now.year &&
            e.date.month == now.month &&
            e.date.day == now.day);
        if (idx >= 0) {
          updatedList[idx] = rec;
        } else {
          updatedList.insert(0, rec);
        }
      }
      try {
        ref.read(walletStateProvider.notifier).refreshAll();
      } catch (_) {}
      final timeDisplay = rec?.formattedCheckOutTime ?? 'now';
      state = state.copyWith(
        isCheckingOut: false,
        isSaving: false,
        history: updatedList,
        saveSuccess: true,
        actionSuccess: '✓ Shift completed! Checked out at $timeDisplay.',
      );
      return true;
    } catch (e) {
      String userMessage = 'Check-out failed. Please verify check-in status.';
      if (e is Failure) {
        if (e.code == 'CHECK_IN_REQUIRED' ||
            (e.statusCode == 409 &&
                e.message.contains('CHECK_IN_REQUIRED'))) {
          userMessage = 'Check-in is required before checking out.';
        } else if (e.code == 'BOOKING_NOT_ACTIVE' ||
            (e.statusCode == 409 &&
                e.message.contains('BOOKING_NOT_ACTIVE'))) {
          userMessage = 'This booking is not active yet.';
        } else if (e.statusCode == 404) {
          userMessage = 'Booking not found.';
        } else if (e is NetworkFailure) {
          userMessage =
              'Network connection issue. Please check your internet and retry.';
        } else if (e.message.isNotEmpty) {
          userMessage = e.message;
        }
      }
      state = state.copyWith(
        isCheckingOut: false,
        isSaving: false,
        errorMessage: userMessage,
      );
      return false;
    }
  }

  void reset() {
    state = AttendanceState();
  }
}

final attendanceStateProvider =
    NotifierProvider<AttendanceNotifier, AttendanceState>(
      AttendanceNotifier.new,
    );
