import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';

class WorkBookingRepositoryImpl implements WorkBookingRepository {
  final ApiClient _apiClient;

  WorkBookingRepositoryImpl(this._apiClient);

  List<WorkBookingModel> _cache = const [];

  @override
  void clearCache() {
    _cache = const [];
  }

  @override
  Future<List<WorkBookingModel>> getBookings() async {
    try {
      final res = await _apiClient.get('/api/v1/workers/me/bookings');
      final rawList = res is Map<String, dynamic>
          ? (res['data'] ?? res['items'])
          : res;
      if (rawList is List) {
        final list = rawList
            .map((e) => WorkBookingModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _cache = list;
        return list;
      }
    } catch (_) {
      // Fallback on network failure
    }
    return _cache;
  }

  @override
  Future<WorkBookingModel?> getBookingById(String id) async {
    try {
      final res = await _apiClient.get('/api/v1/workers/me/bookings/$id');
      final data = res is Map<String, dynamic> ? (res['data'] ?? res) : null;
      if (data is Map<String, dynamic>) {
        return WorkBookingModel.fromJson(data);
      }
    } catch (_) {}
    try {
      return _cache.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> checkIn(String bookingId) async {
    try {
      await _apiClient.post(
        '/api/v1/workers/me/attendance/bookings/$bookingId/check-in',
      );
    } catch (_) {
      // If attendance was already checked in, continue to ensure booking is in-progress
    }
    try {
      await _apiClient.post(
        '/api/v1/workers/me/bookings/$bookingId/start',
        body: {'startedAt': DateTime.now().toIso8601String()},
      );
    } catch (_) {}
    _updateLocalStatus(bookingId, 'IN_PROGRESS');
    return true;
  }

  @override
  Future<bool> checkOut(String bookingId) async {
    try {
      await _apiClient.post(
        '/api/v1/workers/me/attendance/bookings/$bookingId/check-out',
      );
      return true;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<WorkBookingModel> proposeSlot(
    String bookingId, {
    required String proposedAt,
    String? note,
  }) async {
    final res = await _apiClient.put(
      '/api/v1/workers/me/bookings/$bookingId/slot-proposal',
      body: {
        'proposedAt': proposedAt,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    final updated = WorkBookingModel.fromJson(data as Map<String, dynamic>);
    _updateLocalModel(updated);
    return updated;
  }

  @override
  Future<WorkBookingModel> completeBooking(String bookingId) async {
    final res = await _apiClient.post(
      '/api/v1/workers/me/bookings/$bookingId/complete',
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    final updated = WorkBookingModel.fromJson(data as Map<String, dynamic>);
    _updateLocalModel(updated);
    return updated;
  }

  @override
  Future<WorkBookingModel> cancelBooking(
    String bookingId, {
    required String reason,
  }) async {
    final res = await _apiClient.post(
      '/api/v1/workers/me/bookings/$bookingId/cancel',
      body: {'reason': reason.trim()},
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    final updated = WorkBookingModel.fromJson(data as Map<String, dynamic>);
    _updateLocalModel(updated);
    return updated;
  }

  void _updateLocalModel(WorkBookingModel updated) {
    _cache = _cache.map((b) => b.id == updated.id ? updated : b).toList();
  }

  void _updateLocalStatus(String bookingId, String newStatus) {
    _cache = _cache.map((b) {
      if (b.id == bookingId) {
        return b.copyWith(status: newStatus);
      }
      return b;
    }).toList();
  }
}
