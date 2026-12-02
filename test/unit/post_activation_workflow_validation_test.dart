import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<String?> getAccessToken() async => 'fake_token';
  @override
  Future<String?> getRefreshToken() async => 'fake_refresh';
  @override
  Future<String?> getWorkerId() async => 'worker_01';
  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
  @override
  Future<void> clearTokens() async {}
}

class _MockWorkBookingRepository implements WorkBookingRepository {
  List<WorkBookingModel> bookings = [
    const WorkBookingModel(
      id: 'bk-101',
      referenceId: '#BK-101',
      title: 'Cook & Kitchen Helper',
      customerName: 'Sunita R.',
      area: 'Jubilee Hills',
      scheduleTime: '07:00 AM - 11:00 AM',
      dateDescription: 'Today',
      monthlyRetainer: 9500,
      status: 'UPCOMING',
    ),
  ];

  @override
  Future<List<WorkBookingModel>> getBookings() async => bookings;

  @override
  Future<WorkBookingModel?> getBookingById(String id) async =>
      bookings.firstWhere((b) => b.id == id);

  @override
  Future<bool> checkIn(String bookingId) async {
    bookings = bookings
        .map((b) => b.id == bookingId ? b.copyWith(status: 'IN_PROGRESS') : b)
        .toList();
    return true;
  }

  @override
  Future<bool> checkOut(String bookingId) async {
    return true;
  }

  @override
  Future<WorkBookingModel> completeBooking(String bookingId) async {
    final updated = bookings
        .firstWhere((b) => b.id == bookingId)
        .copyWith(status: 'COMPLETED');
    bookings = bookings.map((b) => b.id == bookingId ? updated : b).toList();
    return updated;
  }

  @override
  Future<WorkBookingModel> cancelBooking(
    String bookingId, {
    required String reason,
  }) async {
    final updated = bookings
        .firstWhere((b) => b.id == bookingId)
        .copyWith(status: 'CANCELLED');
    bookings = bookings.map((b) => b.id == bookingId ? updated : b).toList();
    return updated;
  }

  @override
  Future<WorkBookingModel> proposeSlot(
    String bookingId, {
    required String proposedAt,
    String? note,
  }) async {
    final updated = bookings.firstWhere((b) => b.id == bookingId);
    return updated;
  }

  @override
  void clearCache() {
    bookings = [];
  }
}

void main() {
  group('Post-Activation Workflow & Form Validation Tests', () {
    test('ApiClient extracts fieldErrors from 400/422 responses', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'code': 'VALIDATION_FAILED',
            'message': [
              'reason should not be empty',
              'proposedAt must be future date',
            ],
            'errors': {
              'reason': 'Reason is required for cancellation.',
              'proposedAt': 'Selected date and time must be in future.',
            },
          }),
          422,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(
        httpClient: mockClient,
        tokenStorage: _FakeTokenStorage(),
      );

      try {
        await apiClient.post('/api/v1/workers/me/bookings/bk-1/cancel');
        fail('Should throw ValidationFailure');
      } on ValidationFailure catch (e) {
        expect(e.statusCode, 422);
        expect(e.fieldErrors.containsKey('reason'), isTrue);
        expect(e.fieldErrors['reason'], 'Reason is required for cancellation.');
        expect(e.fieldErrors.containsKey('proposedAt'), isTrue);
      }
    });

    test('ApiClient extracts fieldErrors from missing list in 400', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'code': 'MISSING_FIELDS',
            'missing': ['startDate', 'reason'],
          }),
          400,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(
        httpClient: mockClient,
        tokenStorage: _FakeTokenStorage(),
      );

      try {
        await apiClient.post('/api/v1/workers/me/bookings/bk-1/action');
        fail('Should throw ValidationFailure');
      } on ValidationFailure catch (e) {
        expect(e.statusCode, 400);
        expect(e.fieldErrors['startDate'], 'startDate is required');
        expect(e.fieldErrors['reason'], 'reason is required');
      }
    });

    test('JobsRepositoryImpl.declineJob sends custom reason', () async {
      String? sentBody;
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/decline')) {
          sentBody = request.body;
          return http.Response(
            jsonEncode({'status': 'DECLINED'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(
        httpClient: mockClient,
        tokenStorage: _FakeTokenStorage(),
      );

      final repo = JobsRepositoryImpl(apiClient: apiClient);
      await repo.declineJob(
        'bk-7821',
        reason: 'Schedule clash with morning shift',
      );

      expect(sentBody, isNotNull);
      final decoded = jsonDecode(sentBody!) as Map<String, dynamic>;
      expect(decoded['reason'], 'Schedule clash with morning shift');
    });

    test(
      'WorkBookingNotifier handles checkIn, checkOut, complete, and cancel',
      () async {
        final mockRepo = _MockWorkBookingRepository();
        final container = ProviderContainer(
          overrides: [
            workBookingRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );

        final notifier = container.read(workBookingStateProvider.notifier);

        // Load bookings
        await notifier.loadBookings();
        expect(container.read(workBookingStateProvider).bookings.length, 1);
        expect(
          container.read(workBookingStateProvider).bookings.first.status,
          'UPCOMING',
        );

        // 1. Check in
        final checkInSuccess = await notifier.checkIn('bk-101');
        expect(checkInSuccess, isTrue);
        expect(
          container.read(workBookingStateProvider).bookings.first.status,
          'IN_PROGRESS',
        );
        expect(
          container.read(workBookingStateProvider).actionSuccess,
          'Check-in confirmed! Shift started.',
        );

        // 2. Check out
        final checkOutSuccess = await notifier.checkOut('bk-101');
        expect(checkOutSuccess, isTrue);
        expect(
          container.read(workBookingStateProvider).actionSuccess,
          'Check-out recorded successfully.',
        );

        // 3. Propose Slot
        final proposeSuccess = await notifier.proposeSlot(
          'bk-101',
          proposedAt: '2026-10-28T09:00:00Z',
          note: 'Requested 30 mins delay',
        );
        expect(proposeSuccess, isTrue);

        // 4. Complete Booking
        final completeSuccess = await notifier.completeBooking('bk-101');
        expect(completeSuccess, isTrue);
        expect(
          container.read(workBookingStateProvider).bookings.first.status,
          'COMPLETED',
        );

        // 5. Cancel Booking
        final cancelSuccess = await notifier.cancelBooking(
          'bk-101',
          reason: 'Family emergency',
        );
        expect(cancelSuccess, isTrue);
        expect(
          container.read(workBookingStateProvider).bookings.first.status,
          'CANCELLED',
        );
      },
    );
  });
}
