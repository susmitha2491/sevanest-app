import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';

abstract class WorkBookingRepository {
  Future<List<WorkBookingModel>> getBookings();
  Future<WorkBookingModel?> getBookingById(String id);
  Future<bool> checkIn(String bookingId);
  Future<bool> checkOut(String bookingId);
  Future<WorkBookingModel> proposeSlot(
    String bookingId, {
    required String proposedAt,
    String? note,
  });
  Future<WorkBookingModel> completeBooking(String bookingId);
  Future<WorkBookingModel> cancelBooking(
    String bookingId, {
    required String reason,
  });
  void clearCache();
}
