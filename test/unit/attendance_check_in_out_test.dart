import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_model.dart';
import 'package:sevanest_worker_app/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/state/attendance_state.dart';

class FakeTestTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}
  @override
  Future<String?> getAccessToken() async => 'fake_token';
  @override
  Future<String?> getRefreshToken() async => 'fake_refresh_token';
  @override
  Future<String?> getWorkerId() async => 'worker_1';
  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class FakeAttendanceApiClient extends ApiClient {
  FakeAttendanceApiClient()
      : super(tokenStorage: FakeTestTokenStorage(), httpClient: null);

  String? lastPath;
  String? lastMethod;
  dynamic mockResponse;
  Object? throwError;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    lastMethod = 'GET';
    if (throwError != null) throw throwError!;
    return mockResponse;
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    lastMethod = 'POST';
    if (throwError != null) throw throwError!;
    return mockResponse;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AttendanceRecordModel - Authoritative Timestamp Parsing', () {
    test('parses checkInAt and checkOutAt ISO strings from backend AttendanceView', () {
      final json = {
        'id': 'att_101',
        'bookingId': 'bk_7821',
        'bookingReference': '#BK-7821',
        'date': '2026-11-30',
        'status': 'PRESENT',
        'note': 'On-time arrival',
        'checkInAt': '2026-11-30T10:30:00.000Z',
        'checkOutAt': '2026-11-30T18:30:00.000Z',
        'recordedBy': 'WORKER',
        'idempotencyKey': 'idemp_101',
      };

      final model = AttendanceRecordModel.fromJson(json);

      expect(model.id, 'att_101');
      expect(model.bookingId, 'bk_7821');
      expect(model.status, 'PRESENT');
      expect(model.notes, 'On-time arrival');
      expect(model.checkInAt, isNotNull);
      expect(model.checkInAt!.toUtc().hour, 10);
      expect(model.checkInAt!.toUtc().minute, 30);
      expect(model.checkOutAt, isNotNull);
      expect(model.checkOutAt!.toUtc().hour, 18);
      expect(model.checkOutAt!.toUtc().minute, 30);
      expect(model.isCheckedIn, isTrue);
      expect(model.isCheckedOut, isTrue);
      expect(model.formattedCheckInTime, isNotNull);
      expect(model.formattedCheckOutTime, isNotNull);
    });

    test('handles null checkInAt and checkOutAt without fabricating timestamps', () {
      final json = {
        'id': 'att_102',
        'bookingId': 'bk_7821',
        'date': '2026-11-30',
        'status': 'ABSENT',
        'note': 'Medical emergency',
        'checkInAt': null,
        'checkOutAt': null,
      };

      final model = AttendanceRecordModel.fromJson(json);

      expect(model.checkInAt, isNull);
      expect(model.checkOutAt, isNull);
      expect(model.checkInTime, isNull);
      expect(model.checkOutTime, isNull);
      expect(model.isCheckedIn, isFalse);
      expect(model.isCheckedOut, isFalse);
    });

    test('toJson preserves checkInAt, checkOutAt, and recordedBy', () {
      final model = AttendanceRecordModel(
        id: 'att_103',
        bookingId: 'bk_7821',
        bookingReference: '#BK-7821',
        date: DateTime(2026, 11, 30),
        status: 'PRESENT',
        checkInAt: DateTime.utc(2026, 11, 30, 9, 0),
        checkOutAt: DateTime.utc(2026, 11, 30, 17, 0),
        recordedBy: 'WORKER',
        idempotencyKey: 'idemp_103',
      );

      final json = model.toJson();

      expect(json['checkInAt'], '2026-11-30T09:00:00.000Z');
      expect(json['checkOutAt'], '2026-11-30T17:00:00.000Z');
      expect(json['recordedBy'], 'WORKER');
      expect(json['status'], 'PRESENT');
    });
  });

  group('AttendanceRepositoryImpl - Dedicated Check-In and Check-Out Endpoints', () {
    late FakeAttendanceApiClient apiClient;
    late AttendanceRepositoryImpl repo;

    setUp(() {
      apiClient = FakeAttendanceApiClient();
      repo = AttendanceRepositoryImpl(apiClient);
    });

    test('checkIn calls POST /api/v1/workers/me/attendance/bookings/{id}/check-in', () async {
      apiClient.mockResponse = {
        'id': 'att_checkin',
        'bookingId': 'bk_test_1',
        'date': '2026-11-30',
        'status': 'PRESENT',
        'checkInAt': '2026-11-30T09:15:00.000Z',
        'checkOutAt': null,
      };

      final result = await repo.checkIn('bk_test_1');

      expect(apiClient.lastPath, '/api/v1/workers/me/attendance/bookings/bk_test_1/check-in');
      expect(apiClient.lastMethod, 'POST');
      expect(result?.checkInAt, isNotNull);
      expect(result?.isCheckedIn, isTrue);
      expect(result?.isCheckedOut, isFalse);
    });

    test('checkOut calls POST /api/v1/workers/me/attendance/bookings/{id}/check-out', () async {
      apiClient.mockResponse = {
        'id': 'att_checkout',
        'bookingId': 'bk_test_1',
        'date': '2026-11-30',
        'status': 'PRESENT',
        'checkInAt': '2026-11-30T09:15:00.000Z',
        'checkOutAt': '2026-11-30T17:30:00.000Z',
      };

      final result = await repo.checkOut('bk_test_1');

      expect(apiClient.lastPath, '/api/v1/workers/me/attendance/bookings/bk_test_1/check-out');
      expect(apiClient.lastMethod, 'POST');
      expect(result?.checkOutAt, isNotNull);
      expect(result?.isCheckedOut, isTrue);
    });

    test('checkIn rethrows ServerFailure without fabricating timestamp', () async {
      apiClient.throwError = const ServerFailure(
        message: 'ATTENDANCE_ALREADY_RECORDED',
        code: 'ATTENDANCE_ALREADY_RECORDED',
        statusCode: 409,
      );

      expect(() => repo.checkIn('bk_conflict'), throwsA(isA<ServerFailure>()));
    });

    test('checkOut rethrows 409 CHECK_IN_REQUIRED when checked out prematurely', () async {
      apiClient.throwError = const ServerFailure(
        message: 'CHECK_IN_REQUIRED',
        code: 'CHECK_IN_REQUIRED',
        statusCode: 409,
      );

      expect(() => repo.checkOut('bk_no_checkin'), throwsA(isA<ServerFailure>()));
    });
  });

  group('AttendanceNotifier - State Management & Edge Cases', () {
    test('initial state has no checked-in status', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(attendanceStateProvider);
      expect(state.isCheckedIn, isFalse);
      expect(state.isCheckedOut, isFalse);
      expect(state.isCheckingIn, isFalse);
      expect(state.isCheckingOut, isFalse);
    });

    test('disallows check-out before check-in', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(attendanceStateProvider.notifier);
      final ok = await notifier.checkOut(bookingId: 'bk_unstarted');

      expect(ok, isFalse);
      final state = container.read(attendanceStateProvider);
      expect(state.errorMessage, contains('Check-in is required before checking out'));
    });

    test('disallows duplicate check-in if already checked in locally', () async {
      final apiClient = FakeAttendanceApiClient();
      final container = ProviderContainer(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(
            AttendanceRepositoryImpl(apiClient),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(attendanceStateProvider.notifier);

      // Simulate existing checked-in state
      apiClient.mockResponse = {
        'id': 'att_today',
        'bookingId': 'bk_1',
        'date': DateTime.now().toIso8601String().split('T').first,
        'status': 'PRESENT',
        'checkInAt': DateTime.now().toIso8601String(),
        'checkOutAt': null,
      };

      final checkIn1 = await notifier.checkIn(bookingId: 'bk_1');
      expect(checkIn1, isTrue);
      expect(container.read(attendanceStateProvider).isCheckedIn, isTrue);

      // Attempt second check-in
      final checkIn2 = await notifier.checkIn(bookingId: 'bk_1');
      expect(checkIn2, isFalse);
      expect(
        container.read(attendanceStateProvider).errorMessage,
        contains('already been recorded'),
      );
    });

    test('disallows duplicate check-out when already checked out', () async {
      final apiClient = FakeAttendanceApiClient();
      final container = ProviderContainer(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(
            AttendanceRepositoryImpl(apiClient),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(attendanceStateProvider.notifier);

      // Check-in first
      apiClient.mockResponse = {
        'id': 'att_today',
        'bookingId': 'bk_1',
        'date': DateTime.now().toIso8601String().split('T').first,
        'status': 'PRESENT',
        'checkInAt': DateTime.now().subtract(const Duration(hours: 4)).toIso8601String(),
        'checkOutAt': null,
      };
      await notifier.checkIn(bookingId: 'bk_1');

      // Check-out
      apiClient.mockResponse = {
        'id': 'att_today',
        'bookingId': 'bk_1',
        'date': DateTime.now().toIso8601String().split('T').first,
        'status': 'PRESENT',
        'checkInAt': DateTime.now().subtract(const Duration(hours: 4)).toIso8601String(),
        'checkOutAt': DateTime.now().toIso8601String(),
      };
      final ok1 = await notifier.checkOut(bookingId: 'bk_1');
      expect(ok1, isTrue);
      expect(container.read(attendanceStateProvider).isCheckedOut, isTrue);

      // Second check-out attempt
      final ok2 = await notifier.checkOut(bookingId: 'bk_1');
      expect(ok2, isFalse);
      expect(
        container.read(attendanceStateProvider).errorMessage,
        contains('already been checked out'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });

    test('rapid concurrent checkIn calls debounce and prevent duplicate submissions', () async {
      final apiClient = FakeAttendanceApiClient();
      final container = ProviderContainer(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(
            AttendanceRepositoryImpl(apiClient),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(attendanceStateProvider.notifier);

      apiClient.mockResponse = {
        'id': 'att_today',
        'bookingId': 'bk_rapid',
        'date': DateTime.now().toIso8601String().split('T').first,
        'status': 'PRESENT',
        'checkInAt': DateTime.now().toIso8601String(),
        'checkOutAt': null,
      };

      // Fire 3 simultaneous checkIn requests
      final results = await Future.wait([
        notifier.checkIn(bookingId: 'bk_rapid'),
        notifier.checkIn(bookingId: 'bk_rapid'),
        notifier.checkIn(bookingId: 'bk_rapid'),
      ]);

      // Exactly one request must succeed, others are debounced/blocked
      expect(results.where((r) => r == true).length, 1);
      expect(results.where((r) => r == false).length, 2);
    });

    test('timed-out request triggers authoritative backend attendance refresh before retry', () async {
      final apiClient = FakeAttendanceApiClient();
      final container = ProviderContainer(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(
            AttendanceRepositoryImpl(apiClient),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(attendanceStateProvider.notifier);

      // Simulate a network failure on initial request
      apiClient.throwError = const NetworkFailure(code: 'TIMEOUT_ERROR');
      final failResult = await notifier.checkIn(bookingId: 'bk_retry');
      expect(failResult, isFalse);
      expect(container.read(attendanceStateProvider).isCheckedIn, isFalse);

      // Backend actually stamped it during the timeout
      apiClient.throwError = null;
      apiClient.mockResponse = {
        'data': [
          {
            'id': 'att_retry',
            'bookingId': 'bk_retry',
            'date': DateTime.now().toIso8601String().split('T').first,
            'status': 'PRESENT',
            'checkInAt': '2026-11-30T10:00:00.000Z',
            'checkOutAt': null,
          }
        ]
      };

      // Worker retries: notifier checks authoritative backend history first
      final retryResult = await notifier.checkIn(bookingId: 'bk_retry');
      expect(retryResult, isTrue);
      expect(container.read(attendanceStateProvider).isCheckedIn, isTrue);
      expect(container.read(attendanceStateProvider).actionSuccess, contains('Checked in successfully'));
    });

    test('attendance records restored correctly after app restart from backend history', () async {
      final apiClient = FakeAttendanceApiClient();
      final container = ProviderContainer(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(
            AttendanceRepositoryImpl(apiClient),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Simulate existing backend records returned upon app restart / screen load
      apiClient.mockResponse = {
        'data': [
          {
            'id': 'att_saved',
            'bookingId': 'bk_restored',
            'date': DateTime.now().toIso8601String().split('T').first,
            'status': 'PRESENT',
            'checkInAt': DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
            'checkOutAt': null,
          }
        ]
      };

      final notifier = container.read(attendanceStateProvider.notifier);
      await notifier.setBookingId('bk_restored');

      final state = container.read(attendanceStateProvider);
      expect(state.isCheckedIn, isTrue);
      expect(state.isCheckedOut, isFalse);
      expect(state.checkInAt, isNotNull);
    });

    test('UTC timestamps are converted to local device time for display and preserved in ISO format', () {
      final utcCheckIn = '2026-11-30T04:30:00.000Z'; // 10:00 AM in IST (UTC+5:30)
      final utcCheckOut = '2026-11-30T12:30:00.000Z'; // 06:00 PM in IST (UTC+5:30)

      final model = AttendanceRecordModel.fromJson({
        'id': 'att_tz',
        'bookingId': 'bk_tz',
        'date': '2026-11-30',
        'status': 'PRESENT',
        'checkInAt': utcCheckIn,
        'checkOutAt': utcCheckOut,
      });

      // Display formatting converts to local device time
      expect(model.formattedCheckInTime, isNotNull);
      expect(model.formattedCheckOutTime, isNotNull);

      // Model serialization preserves exact UTC ISO 8601 timestamp string
      final json = model.toJson();
      expect(json['checkInAt'], utcCheckIn);
      expect(json['checkOutAt'], utcCheckOut);
    });

    test('handles 409 ATTENDANCE_ALREADY_RECORDED cleanly without faking time', () async {
      final apiClient = FakeAttendanceApiClient();
      final container = ProviderContainer(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(
            AttendanceRepositoryImpl(apiClient),
          ),
        ],
      );
      addTearDown(container.dispose);

      apiClient.throwError = const ServerFailure(
        message: 'ATTENDANCE_ALREADY_RECORDED',
        code: 'ATTENDANCE_ALREADY_RECORDED',
        statusCode: 409,
      );

      final notifier = container.read(attendanceStateProvider.notifier);
      final ok = await notifier.checkIn(bookingId: 'bk_conflict');

      expect(ok, isFalse);
      final state = container.read(attendanceStateProvider);
      expect(state.isCheckedIn, isFalse);
      expect(state.errorMessage, contains('Attendance or check-in has already been recorded'));
    });

    test('handles NetworkFailure and preserves error message for retry', () async {
      final apiClient = FakeAttendanceApiClient();
      final container = ProviderContainer(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(
            AttendanceRepositoryImpl(apiClient),
          ),
        ],
      );
      addTearDown(container.dispose);

      apiClient.throwError = const NetworkFailure();

      final notifier = container.read(attendanceStateProvider.notifier);
      final ok = await notifier.checkIn(bookingId: 'bk_net_fail');

      expect(ok, isFalse);
      final state = container.read(attendanceStateProvider);
      expect(state.errorMessage, contains('Network connection issue'));
      expect(state.isCheckedIn, isFalse);
    });

    test('saveAttendance for absence/leave does not fabricate check-in timestamps', () async {
      final apiClient = FakeAttendanceApiClient();
      final container = ProviderContainer(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(
            AttendanceRepositoryImpl(apiClient),
          ),
        ],
      );
      addTearDown(container.dispose);

      apiClient.mockResponse = {
        'id': 'att_leave',
        'bookingId': 'bk-7821',
        'date': DateTime.now().toIso8601String().split('T').first,
        'status': 'ON_LEAVE',
        'note': 'Attending family function',
        'checkInAt': null,
        'checkOutAt': null,
      };

      final notifier = container.read(attendanceStateProvider.notifier);
      notifier.setStatus('ON_LEAVE');
      notifier.setNotes('Attending family function');

      final ok = await notifier.saveAttendance(bookingReference: '#BK-7821');
      expect(ok, isTrue);

      final state = container.read(attendanceStateProvider);
      expect(state.isCheckedIn, isFalse);
      expect(state.isCheckedOut, isFalse);
      expect(state.checkInAt, isNull);
      expect(state.checkOutAt, isNull);
    });
  });
}
