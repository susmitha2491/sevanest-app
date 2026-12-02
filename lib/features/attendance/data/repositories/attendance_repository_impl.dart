import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_model.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_summary_model.dart';
import 'package:sevanest_worker_app/features/attendance/domain/repositories/attendance_repository.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  final ApiClient _apiClient;

  AttendanceRepositoryImpl(this._apiClient);

  final List<AttendanceRecordModel> _history = [];

  void clearCache() {
    _history.clear();
  }

  void _updateHistory(AttendanceRecordModel rec) {
    final idx = _history.indexWhere(
      (e) =>
          e.bookingId == rec.bookingId &&
          e.date.year == rec.date.year &&
          e.date.month == rec.date.month &&
          e.date.day == rec.date.day,
    );
    if (idx >= 0) {
      _history[idx] = rec;
    } else {
      _history.insert(0, rec);
    }
  }

  @override
  Future<List<AttendanceRecordModel>> getAttendanceHistory(
    String bookingId,
  ) async {
    try {
      final res = await _apiClient.get(
        '/api/v1/workers/me/attendance/bookings/$bookingId',
      );
      final rawList = res is Map<String, dynamic>
          ? (res['data'] ?? res['items'])
          : res;
      if (rawList is List) {
        final list = rawList
            .map(
              (e) => AttendanceRecordModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
        _history
          ..clear()
          ..addAll(list);
        return list;
      }
    } catch (_) {
      // Return cached history on network failure
    }
    return List.unmodifiable(_history);
  }

  @override
  Future<bool> markAttendance(AttendanceRecordModel record) async {
    // Map status to backend RecordAttendanceDto enum: PRESENT, ABSENT, EXCEPTION
    String backendStatus = record.status.toUpperCase();
    String? note = record.notes;
    if (backendStatus != 'PRESENT' && backendStatus != 'ABSENT') {
      backendStatus = 'EXCEPTION';
      note = note != null && note.isNotEmpty
          ? '${record.status}: $note'
          : record.status;
    }

    try {
      final res = await _apiClient.post(
        '/api/v1/workers/me/attendance/bookings/${record.bookingId}',
        body: {
          'status': backendStatus,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      if (res is Map<String, dynamic>) {
        final data = res['data'] ?? res;
        if (data is Map<String, dynamic>) {
          final serverRec = AttendanceRecordModel.fromJson(data);
          _updateHistory(serverRec);
          return true;
        }
      }
      _updateHistory(record);
      return true;
    } catch (e) {
      // Propagate error instead of swallowing failure
      rethrow;
    }
  }

  @override
  Future<AttendanceSummaryModel?> getAttendanceSummary(
    String bookingId, {
    String? month,
  }) async {
    final effectiveMonth =
        month ??
        '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';
    try {
      final res = await _apiClient.get(
        '/api/v1/workers/me/attendance/bookings/$bookingId/summary',
        queryParams: {'month': effectiveMonth},
      );
      if (res != null && res is Map<String, dynamic>) {
        final data = res['data'] ?? res;
        return AttendanceSummaryModel.fromJson(data as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<AttendanceRecordModel?> checkIn(String bookingId) async {
    final res = await _apiClient.post(
      '/api/v1/workers/me/attendance/bookings/$bookingId/check-in',
      requiresAuth: true,
    );
    if (res is Map<String, dynamic>) {
      final data = res['data'] ?? res;
      if (data is Map<String, dynamic>) {
        final rec = AttendanceRecordModel.fromJson(data);
        _updateHistory(rec);
        return rec;
      }
    }
    return null;
  }

  @override
  Future<AttendanceRecordModel?> checkOut(String bookingId) async {
    final res = await _apiClient.post(
      '/api/v1/workers/me/attendance/bookings/$bookingId/check-out',
      requiresAuth: true,
    );
    if (res is Map<String, dynamic>) {
      final data = res['data'] ?? res;
      if (data is Map<String, dynamic>) {
        final rec = AttendanceRecordModel.fromJson(data);
        _updateHistory(rec);
        return rec;
      }
    }
    return null;
  }
}
