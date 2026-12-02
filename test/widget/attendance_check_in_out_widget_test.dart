import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_model.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_summary_model.dart';
import 'package:sevanest_worker_app/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/screens/attendance_status_screen.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/state/attendance_state.dart';

class MockAttendanceRepositoryForWidget implements AttendanceRepository {
  List<AttendanceRecordModel> history = [];
  bool shouldFailCheckIn = false;
  bool shouldFailCheckOut = false;

  @override
  Future<List<AttendanceRecordModel>> getAttendanceHistory(String bookingId) async {
    return List.unmodifiable(history);
  }

  @override
  Future<bool> markAttendance(AttendanceRecordModel record) async {
    history.insert(0, record);
    return true;
  }

  @override
  Future<AttendanceSummaryModel?> getAttendanceSummary(
    String bookingId, {
    String? month,
  }) async =>
      null;

  @override
  Future<AttendanceRecordModel?> checkIn(String bookingId) async {
    if (shouldFailCheckIn) throw Exception('Check-in error');
    final rec = AttendanceRecordModel(
      id: 'att_checkin_1',
      bookingId: bookingId,
      bookingReference: '#BK-7821',
      date: DateTime.now(),
      status: 'PRESENT',
      checkInAt: DateTime.now(),
      idempotencyKey: 'idem_checkin',
    );
    final idx = history.indexWhere((e) => e.bookingId == bookingId);
    if (idx >= 0) {
      history[idx] = rec;
    } else {
      history.insert(0, rec);
    }
    return rec;
  }

  @override
  Future<AttendanceRecordModel?> checkOut(String bookingId) async {
    if (shouldFailCheckOut) throw Exception('Check-out error');
    final checkInTime = history.isNotEmpty ? history.first.checkInAt : DateTime.now().subtract(const Duration(hours: 4));
    final rec = AttendanceRecordModel(
      id: 'att_checkout_1',
      bookingId: bookingId,
      bookingReference: '#BK-7821',
      date: DateTime.now(),
      status: 'PRESENT',
      checkInAt: checkInTime,
      checkOutAt: DateTime.now(),
      idempotencyKey: 'idem_checkout',
    );
    final idx = history.indexWhere((e) => e.bookingId == bookingId);
    if (idx >= 0) {
      history[idx] = rec;
    } else {
      history.insert(0, rec);
    }
    return rec;
  }
}

void main() {
  Widget createTestWidget(MockAttendanceRepositoryForWidget mockRepo) {
    return ProviderScope(
      overrides: [
        attendanceRepositoryProvider.overrideWithValue(mockRepo),
      ],
      child: const MaterialApp(
        home: AttendanceStatusScreen(
          bookingId: 'bk-7821',
          bookingReference: '#BK-7821',
          customerName: 'Sita Devi',
          categoryTitle: 'All-Round Cook',
          locality: 'Madhapur, Hyderabad',
          shiftTiming: '08:00 AM – 12:00 PM',
        ),
      ),
    );
  }

  testWidgets('State 1: Renders Check-In CTA and Map when not checked in', (tester) async {
    final mockRepo = MockAttendanceRepositoryForWidget();

    await tester.pumpWidget(createTestWidget(mockRepo));
    await tester.pumpAndSettle();

    // Check-In button is visible
    expect(find.text('Verify Location & Check-In'), findsOneWidget);
    // Check-Out button is NOT visible
    expect(find.text('Complete Shift & Check Out'), findsNothing);
    // Shift in progress is NOT visible
    expect(find.text('SHIFT IN PROGRESS'), findsNothing);
    // Status pills are present
    expect(find.text('Attendance Status'), findsOneWidget);
  });

  testWidgets('State 2: Renders Shift In Progress and Check-Out CTA when checked in', (tester) async {
    final mockRepo = MockAttendanceRepositoryForWidget();
    mockRepo.history = [
      AttendanceRecordModel(
        id: 'att_active',
        bookingId: 'bk-7821',
        bookingReference: '#BK-7821',
        date: DateTime.now(),
        status: 'PRESENT',
        checkInAt: DateTime.now().subtract(const Duration(minutes: 30)),
        idempotencyKey: 'idem_active',
      ),
    ];

    await tester.pumpWidget(createTestWidget(mockRepo));
    await tester.pumpAndSettle();

    // Shift in progress banner is visible
    expect(find.text('SHIFT IN PROGRESS'), findsOneWidget);
    // Check-Out CTA is visible
    expect(find.text('Complete Shift & Check Out'), findsOneWidget);
    // Check-In button is NOT visible
    expect(find.text('Verify Location & Check-In'), findsNothing);
  });

  testWidgets('State 3: Renders Shift Completed summary and disabled button when checked out', (tester) async {
    final mockRepo = MockAttendanceRepositoryForWidget();
    mockRepo.history = [
      AttendanceRecordModel(
        id: 'att_done',
        bookingId: 'bk-7821',
        bookingReference: '#BK-7821',
        date: DateTime.now(),
        status: 'PRESENT',
        checkInAt: DateTime.now().subtract(const Duration(hours: 4)),
        checkOutAt: DateTime.now(),
        idempotencyKey: 'idem_done',
      ),
    ];

    await tester.pumpWidget(createTestWidget(mockRepo));
    await tester.pumpAndSettle();

    // Completed banner is visible
    expect(find.text('SHIFT COMPLETED TODAY'), findsOneWidget);
    // Disabled completion button is visible
    expect(find.text('Shift Attendance Completed for Today'), findsOneWidget);
    // Check-in and check-out headers
    expect(find.text('Check-In'), findsOneWidget);
    expect(find.text('Check-Out'), findsOneWidget);
    // Live in-progress or check-in buttons are NOT visible
    expect(find.text('Complete Shift & Check Out'), findsNothing);
    expect(find.text('Verify Location & Check-In'), findsNothing);
  });

  testWidgets('Workflow: Tapping Check-In invokes backend check-in and transitions to in-progress', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockRepo = MockAttendanceRepositoryForWidget();

    await tester.pumpWidget(createTestWidget(mockRepo));
    await tester.pumpAndSettle();

    final checkInButton = find.text('Verify Location & Check-In');
    expect(checkInButton, findsOneWidget);

    await tester.ensureVisible(checkInButton);
    await tester.tap(checkInButton);
    await tester.pumpAndSettle();

    // Transitions to in-progress
    expect(find.text('SHIFT IN PROGRESS'), findsOneWidget);
    expect(find.text('Complete Shift & Check Out'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('Workflow: Tapping Complete Shift invokes backend check-out and transitions to completed', (tester) async {
    final mockRepo = MockAttendanceRepositoryForWidget();
    mockRepo.history = [
      AttendanceRecordModel(
        id: 'att_active',
        bookingId: 'bk-7821',
        bookingReference: '#BK-7821',
        date: DateTime.now(),
        status: 'PRESENT',
        checkInAt: DateTime.now().subtract(const Duration(hours: 1)),
        idempotencyKey: 'idem_active',
      ),
    ];

    await tester.pumpWidget(createTestWidget(mockRepo));
    await tester.pumpAndSettle();

    final checkOutButton = find.text('Complete Shift & Check Out');
    expect(checkOutButton, findsOneWidget);

    await tester.tap(checkOutButton);
    await tester.pumpAndSettle();

    // Transitions to completed
    expect(find.text('SHIFT COMPLETED TODAY'), findsOneWidget);
    expect(find.text('Shift Attendance Completed for Today'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
