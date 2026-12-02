import 'package:sevanest_worker_app/features/attendance/data/models/attendance_model.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_summary_model.dart';

abstract class AttendanceRepository {
  Future<List<AttendanceRecordModel>> getAttendanceHistory(String bookingId);
  Future<bool> markAttendance(AttendanceRecordModel record);
  Future<AttendanceSummaryModel?> getAttendanceSummary(
    String bookingId, {
    String? month,
  });
  Future<AttendanceRecordModel?> checkIn(String bookingId);
  Future<AttendanceRecordModel?> checkOut(String bookingId);
}
