import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_model.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_summary_model.dart';
import 'package:sevanest_worker_app/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/screens/attendance_status_screen.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/state/attendance_state.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/widgets/attendance_map_template.dart';

class _MockAttendanceRepo implements AttendanceRepository {
  List<AttendanceRecordModel> records = [];

  @override
  Future<AttendanceRecordModel?> checkIn(String bookingId) async {
    return AttendanceRecordModel(
      id: 'rec_1',
      bookingId: bookingId,
      bookingReference: '#BK-101',
      date: DateTime.now(),
      status: 'PRESENT',
      checkInTime: DateTime.now().toIso8601String(),
      idempotencyKey: 'idem_checkin',
    );
  }

  @override
  Future<AttendanceRecordModel?> checkOut(String bookingId) async {
    return AttendanceRecordModel(
      id: 'rec_1',
      bookingId: bookingId,
      bookingReference: '#BK-101',
      date: DateTime.now(),
      status: 'COMPLETED',
      checkInTime: DateTime.now().subtract(const Duration(hours: 4)).toIso8601String(),
      idempotencyKey: 'idem_checkout',
    );
  }

  @override
  Future<List<AttendanceRecordModel>> getAttendanceHistory(String bookingId) async {
    return records;
  }

  @override
  Future<AttendanceSummaryModel?> getAttendanceSummary(
    String bookingId, {
    String? month,
  }) async {
    return const AttendanceSummaryModel(
      bookingId: 'bk_101',
      month: '2026-11',
      from: '2026-11-01',
      to: '2026-11-30',
      daysInMonth: 30,
      present: 10,
      absent: 0,
      exception: 0,
      lateDays: 0,
      leave: 0,
      recorded: 10,
    );
  }

  @override
  Future<bool> markAttendance(AttendanceRecordModel record) async {
    records.add(record);
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Shift Attendance Map Template & Get Directions Widget Tests', () {
    testWidgets('1. Renders OpenStreetMap-inspired Map Template and Get Directions button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            attendanceRepositoryProvider.overrideWithValue(_MockAttendanceRepo()),
          ],
          child: const MaterialApp(
            home: AttendanceStatusScreen(
              bookingId: 'bk_hyd_101',
              bookingReference: 'BK-101',
              customerName: 'Ananya Sharma',
              categoryTitle: 'Cook / Chef',
              locality: 'Madhapur',
              shiftTiming: '08:00 AM – 12:00 PM',
              customerAddress: 'Flat 402, Block B, Jayabheri Silicon County, Madhapur, Hyderabad',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify that AttendanceMapTemplate is rendered
      expect(find.byType(AttendanceMapTemplate), findsOneWidget);

      // Verify OpenStreetMap style attribution and markers
      expect(find.text('© OpenStreetMap style preview'), findsOneWidget);
      expect(find.text('Madhapur'), findsNWidgets(2)); // Job card and map pin callout
      expect(find.text('You (Verified)'), findsOneWidget);
      expect(find.text('100 m'), findsOneWidget);

      // Verify Get Directions button is present directly below map
      expect(find.text('Get Directions'), findsOneWidget);
      expect(find.byIcon(Icons.directions_rounded), findsOneWidget);

      // Verify all other existing attendance screen components are preserved
      expect(find.text('Attendance Status'), findsOneWidget);
      expect(find.text('Present'), findsOneWidget);
      expect(find.text('Half Day'), findsOneWidget);
      expect(find.text('On Leave'), findsOneWidget);
      expect(find.text('Verify Location & Check-In'), findsOneWidget);
      expect(find.text('Report Safety Concern or Incident'), findsOneWidget);
    });

    testWidgets('2. Displays "Customer address is unavailable" when address and locality are missing/empty',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            attendanceRepositoryProvider.overrideWithValue(_MockAttendanceRepo()),
          ],
          child: const MaterialApp(
            home: AttendanceStatusScreen(
              bookingId: 'bk_hyd_empty',
              bookingReference: 'BK-999',
              customerName: 'Protected Client',
              categoryTitle: 'Housekeeping',
              locality: '',
              customerAddress: '',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Get Directions button
      await tester.tap(find.text('Get Directions'));
      await tester.pump();

      // Verify error SnackBar is displayed
      expect(find.text('Customer address is unavailable'), findsOneWidget);
    });

    testWidgets('3. Attendance Status pill selection and check-in flow remain intact',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            attendanceRepositoryProvider.overrideWithValue(_MockAttendanceRepo()),
          ],
          child: const MaterialApp(
            home: AttendanceStatusScreen(
              bookingId: 'bk_hyd_101',
              bookingReference: 'BK-101',
              customerName: 'Ananya Sharma',
              categoryTitle: 'Cook / Chef',
              locality: 'Madhapur',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Half Day
      await tester.tap(find.text('Half Day'));
      await tester.pump();

      // Tap Check-In
      await tester.tap(find.text('Verify Location & Check-In'));
      await tester.pumpAndSettle();

      // Check-in succeeds and shows Live Shift Timer
      expect(find.text('SHIFT IN PROGRESS'), findsOneWidget);
      expect(find.text('Live Shift Duration'), findsOneWidget);
      expect(find.text('Complete Shift & Check Out'), findsOneWidget);
    });
  });
}
