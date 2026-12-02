import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/active_work/data/repositories/work_booking_repository_impl.dart';
import 'package:sevanest_worker_app/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/interviews/data/models/interview_model.dart';
import 'package:sevanest_worker_app/features/interviews/data/repositories/interviews_repository_impl.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/ratings/data/repositories/ratings_repository_impl.dart';
import 'package:sevanest_worker_app/features/safety/data/repositories/safety_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';

class MockDraftStorage implements LocalDraftStorage {
  Map<String, dynamic>? draft;
  @override
  Future<void> clearOnboardingDraft() async => draft = null;
  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => draft;
  @override
  Future<String?> getPreferredLanguage() async => 'en';
  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> d) async => draft = d;
  @override
  Future<void> setPreferredLanguage(String lang) async {}
  bool firstLaunchCompleted = false;
  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunchCompleted;
  @override
  Future<void> setFirstLaunchCompleted() async => firstLaunchCompleted = true;
}

class FakeTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}
  @override
  Future<String?> getAccessToken() async => 'fake_access_token';
  @override
  Future<String?> getRefreshToken() async => 'fake_refresh_token';
  @override
  Future<String?> getWorkerId() async => 'fake_worker_id';
  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class TestMockApiClient extends ApiClient {
  TestMockApiClient() : super(tokenStorage: FakeTokenStorage());

  String? lastGetPath;
  Map<String, dynamic>? lastGetQueryParams;
  dynamic getResponse;
  Object? getException;

  String? lastPostPath;
  dynamic lastPostBody;
  dynamic postResponse;

  String? lastPutPath;
  dynamic lastPutBody;
  dynamic putResponse;

  String? lastDeletePath;
  Map<String, dynamic>? lastDeleteQueryParams;
  dynamic deleteResponse;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    lastGetPath = path;
    lastGetQueryParams = queryParams;
    if (getException != null) {
      throw getException!;
    }
    return getResponse ?? <String, dynamic>{};
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    lastPostPath = path;
    lastPostBody = body;
    return postResponse ?? <String, dynamic>{};
  }

  @override
  Future<dynamic> put(
    String path, {
    dynamic body,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    lastPutPath = path;
    lastPutBody = body;
    return putResponse ?? <String, dynamic>{};
  }

  @override
  Future<dynamic> delete(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    lastDeletePath = path;
    lastDeleteQueryParams = queryParams;
    return deleteResponse ?? <String, dynamic>{};
  }
}

void main() {
  late TestMockApiClient apiClient;
  late FakeTokenStorage tokenStorage;

  setUp(() {
    apiClient = TestMockApiClient();
    tokenStorage = FakeTokenStorage();
  });

  group('1. Worker Interviews & Trials Lifecycle Endpoints', () {
    late InterviewsRepositoryImpl repository;

    setUp(() {
      repository = InterviewsRepositoryImpl(apiClient: apiClient);
    });

    test(
      'getInterviews calls GET /api/v1/workers/me/interviews and parses model list',
      () async {
        apiClient.getResponse = {
          'items': [
            {
              'id': 'interview_101',
              'bookingId': 'bk_001',
              'workerId': 'wk_001',
              'scheduledAt': '2026-10-25T10:00:00.000Z',
              'status': 'REQUESTED',
              'notes': 'Trial session for domestic help',
            },
          ],
        };

        final items = await repository.getInterviews(status: 'REQUESTED');

        expect(apiClient.lastGetPath, '/api/v1/workers/me/interviews');
        expect(apiClient.lastGetQueryParams?['status'], 'REQUESTED');
        expect(items.length, 1);
        expect(items.first.id, 'interview_101');
        expect(items.first.bookingId, 'bk_001');
        expect(items.first.status, 'REQUESTED');
      },
    );

    test(
      'acceptInterview calls POST /api/v1/workers/me/interviews/{id}/accept',
      () async {
        apiClient.postResponse = {'id': 'interview_101', 'status': 'CONFIRMED'};

        final result = await repository.acceptInterview('interview_101');

        expect(
          apiClient.lastPostPath,
          '/api/v1/workers/me/interviews/interview_101/accept',
        );
        expect(result.status, 'CONFIRMED');
      },
    );

    test('InterviewModel only allows accept for a pending request with backend '
        'allowedActions', () {
      const pending = InterviewModel(
        id: 'interview_101',
        bookingId: 'bk_001',
        type: 'INTERVIEW',
        status: 'REQUESTED',
        statusLabel: 'Action Required',
        requestedBy: 'CUSTOMER',
        preferredAt: '2026-11-07T10:00:00.000Z',
        createdAt: '2026-11-06T10:00:00.000Z',
        updatedAt: '2026-11-06T10:00:00.000Z',
        allowedActions: ['accept', 'decline', 'propose'],
      );
      expect(pending.isPending, true);
      expect(pending.canAccept, true);
      expect(pending.canDecline, true);

      final confirmed = InterviewModel.fromJson({
        ...pending.toJson(),
        'status': 'CONFIRMED',
        'statusLabel': 'Confirmed',
        'allowedActions': <String>[],
      });
      expect(confirmed.canAccept, false);
      expect(confirmed.canDecline, false);
    });

    test(
      'declineInterview calls POST /api/v1/workers/me/interviews/{id}/decline with reason',
      () async {
        apiClient.postResponse = {
          'id': 'interview_101',
          'status': 'DECLINED',
          'declineReason': 'Schedule conflict',
        };

        final result = await repository.declineInterview(
          'interview_101',
          reason: 'Schedule conflict',
        );

        expect(
          apiClient.lastPostPath,
          '/api/v1/workers/me/interviews/interview_101/decline',
        );
        expect(apiClient.lastPostBody?['reason'], 'Schedule conflict');
        expect(result.status, 'DECLINED');
      },
    );

    test(
      'proposeInterviewSlot calls POST /api/v1/workers/me/interviews/{id}/propose',
      () async {
        apiClient.postResponse = {
          'id': 'interview_101',
          'status': 'RESCHEDULE_PROPOSED',
        };

        final result = await repository.proposeInterviewSlot(
          'interview_101',
          proposedAt: '2026-10-26T14:00:00.000Z',
          note: 'Available in the afternoon',
        );

        expect(
          apiClient.lastPostPath,
          '/api/v1/workers/me/interviews/interview_101/propose',
        );
        expect(
          apiClient.lastPostBody?['proposedAt'],
          '2026-10-26T14:00:00.000Z',
        );
        expect(apiClient.lastPostBody?['note'], 'Available in the afternoon');
        expect(result.status, 'RESCHEDULE_PROPOSED');
      },
    );

    test(
      'cancelInterview calls POST /api/v1/workers/me/interviews/{id}/cancel',
      () async {
        apiClient.postResponse = {'id': 'interview_101', 'status': 'CANCELLED'};

        final result = await repository.cancelInterview(
          'interview_101',
          reason: 'Emergency',
        );

        expect(
          apiClient.lastPostPath,
          '/api/v1/workers/me/interviews/interview_101/cancel',
        );
        expect(apiClient.lastPostBody?['reason'], 'Emergency');
        expect(result.status, 'CANCELLED');
      },
    );

    test(
      'getBookingInterviews calls GET /api/v1/bookings/{bookingId}/interviews',
      () async {
        apiClient.getResponse = [
          {
            'id': 'interview_booking_1',
            'bookingId': 'bk_999',
            'status': 'CONFIRMED',
          },
        ];

        final items = await repository.getBookingInterviews('bk_999');

        expect(apiClient.lastGetPath, '/api/v1/bookings/bk_999/interviews');
        expect(items.length, 1);
        expect(items.first.id, 'interview_booking_1');
      },
    );
  });

  group('2. Support Ticket Conversation & Messaging Endpoints', () {
    late SupportRepositoryImpl repository;

    setUp(() {
      repository = SupportRepositoryImpl(apiClient: apiClient);
    });

    test(
      'getTicketMessages calls GET /api/v1/support/tickets/{id}/messages',
      () async {
        apiClient.getResponse = {
          'items': [
            {
              'id': 'msg_001',
              'ticketId': 'tkt_001',
              'authorRole': 'CUSTOMER_SUPPORT',
              'body': 'Hello, how can we assist you?',
              'createdAt': '2026-10-22T08:00:00.000Z',
            },
            {
              'id': 'msg_002',
              'ticketId': 'tkt_001',
              'authorRole': 'WORKER',
              'body': 'My document verification is pending.',
              'createdAt': '2026-10-22T08:05:00.000Z',
            },
          ],
        };

        final messages = await repository.getTicketMessages('tkt_001');

        expect(
          apiClient.lastGetPath,
          '/api/v1/support/tickets/tkt_001/messages',
        );
        expect(messages.length, 2);
        expect(messages.first.body, 'Hello, how can we assist you?');
        expect(messages.last.isFromUser, isTrue);
      },
    );

    test(
      'postTicketMessage calls POST /api/v1/support/tickets/{id}/messages with body key',
      () async {
        apiClient.postResponse = {
          'id': 'msg_003',
          'ticketId': 'tkt_001',
          'authorRole': 'WORKER',
          'body': 'Thank you for following up.',
          'createdAt': '2026-10-22T08:10:00.000Z',
        };

        final sent = await repository.postTicketMessage(
          'tkt_001',
          'Thank you for following up.',
        );

        expect(
          apiClient.lastPostPath,
          '/api/v1/support/tickets/tkt_001/messages',
        );
        expect(apiClient.lastPostBody?['body'], 'Thank you for following up.');
        expect(sent.id, 'msg_003');
        expect(sent.body, 'Thank you for following up.');
      },
    );
  });

  group('3. Multi-Device Sessions & DPDP Account Deletion Endpoints', () {
    late AuthRepositoryImpl repository;

    setUp(() {
      repository = AuthRepositoryImpl(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
      );
    });

    test('listSessions calls GET /api/v1/auth/sessions', () async {
      apiClient.getResponse = {
        'items': [
          {
            'id': 'sess_1',
            'userId': 'usr_1',
            'deviceName': 'Samsung Galaxy S22',
            'ipAddress': '192.168.1.1',
            'createdAt': '2026-10-22T00:00:00.000Z',
            'current': true,
          },
        ],
      };

      final sessions = await repository.listSessions();

      expect(apiClient.lastGetPath, '/api/v1/auth/sessions');
      expect(sessions.length, 1);
      expect(sessions.first.deviceName, 'Samsung Galaxy S22');
      expect(sessions.first.current, isTrue);
    });

    test('revokeSession calls DELETE /api/v1/auth/sessions/{id}', () async {
      apiClient.deleteResponse = {'success': true};

      await repository.revokeSession('sess_1');

      expect(apiClient.lastDeletePath, '/api/v1/auth/sessions/sess_1');
    });

    test(
      'requestAccountDeletion calls POST /api/v1/me/deletion-request',
      () async {
        apiClient.postResponse = {
          'id': 'del_req_1',
          'userId': 'usr_1',
          'status': 'PENDING',
          'reason': 'No longer need service',
          'scheduledFor': '2026-11-22T00:00:00.000Z',
        };

        final result = await repository.requestAccountDeletion(
          reason: 'No longer need service',
        );

        expect(apiClient.lastPostPath, '/api/v1/me/deletion-request');
        expect(apiClient.lastPostBody?['reason'], 'No longer need service');
        expect(result.id, 'del_req_1');
        expect(result.status, 'PENDING');
      },
    );

    test(
      'getAccountDeletionStatus calls GET /api/v1/me/deletion-request',
      () async {
        apiClient.getResponse = {
          'id': 'del_req_1',
          'status': 'PENDING',
          'reason': 'Personal reasons',
        };

        final status = await repository.getAccountDeletionStatus();

        expect(apiClient.lastGetPath, '/api/v1/me/deletion-request');
        expect(status?.id, 'del_req_1');
        expect(status?.status, 'PENDING');
      },
    );

    test(
      'cancelAccountDeletion calls DELETE /api/v1/me/deletion-request',
      () async {
        apiClient.deleteResponse = {'success': true};

        await repository.cancelAccountDeletion();

        expect(apiClient.lastDeletePath, '/api/v1/me/deletion-request');
      },
    );
  });

  group('4. Safety & Incident Reporting Endpoints', () {
    late SafetyRepositoryImpl repository;

    setUp(() {
      repository = SafetyRepositoryImpl(apiClient: apiClient);
    });

    test('blockCustomer calls POST /api/v1/safety/blocks', () async {
      apiClient.postResponse = {
        'id': 'blk_101',
        'bookingId': 'bk_456',
        'reason': 'Inappropriate behavior',
        'createdAt': '2026-10-22T09:00:00.000Z',
      };

      final block = await repository.blockCustomer(
        bookingId: 'bk_456',
        reason: 'Inappropriate behavior',
      );

      expect(apiClient.lastPostPath, '/api/v1/safety/blocks');
      expect(apiClient.lastPostBody?['bookingId'], 'bk_456');
      expect(apiClient.lastPostBody?['reason'], 'Inappropriate behavior');
      expect(block.id, 'blk_101');
    });

    test('listBlocks calls GET /api/v1/safety/blocks', () async {
      apiClient.getResponse = {
        'items': [
          {
            'id': 'blk_101',
            'bookingId': 'bk_456',
            'reason': 'Inappropriate behavior',
            'createdAt': '2026-10-22T09:00:00.000Z',
          },
        ],
      };

      final blocks = await repository.listBlocks();

      expect(apiClient.lastGetPath, '/api/v1/safety/blocks');
      expect(blocks.length, 1);
      expect(blocks.first.id, 'blk_101');
    });

    test('unblockCustomer calls DELETE /api/v1/safety/blocks/{id}', () async {
      apiClient.deleteResponse = {'success': true};

      await repository.unblockCustomer('blk_101');

      expect(apiClient.lastDeletePath, '/api/v1/safety/blocks/blk_101');
    });

    test('reportIncident calls POST /api/v1/safety/reports', () async {
      apiClient.postResponse = {
        'id': 'rep_505',
        'bookingId': 'bk_456',
        'reasonCode': 'HARASSMENT',
        'note': 'Customer was verbally abusive.',
        'createdAt': '2026-10-22T09:15:00.000Z',
      };

      final report = await repository.reportIncident(
        bookingId: 'bk_456',
        reasonCode: 'HARASSMENT',
        note: 'Customer was verbally abusive.',
      );

      expect(apiClient.lastPostPath, '/api/v1/safety/reports');
      expect(apiClient.lastPostBody?['bookingId'], 'bk_456');
      expect(apiClient.lastPostBody?['reasonCode'], 'HARASSMENT');
      expect(report.id, 'rep_505');
      expect(report.reasonCode, 'HARASSMENT');
    });
  });

  group('5. Work Booking & Attendance Lifecycle Operations', () {
    test(
      'checkOut calls POST /api/v1/workers/me/attendance/bookings/{id}/check-out',
      () async {
        final repo = WorkBookingRepositoryImpl(apiClient);
        apiClient.postResponse = {'success': true};

        final ok = await repo.checkOut('bk_123');

        expect(
          apiClient.lastPostPath,
          '/api/v1/workers/me/attendance/bookings/bk_123/check-out',
        );
        expect(ok, isTrue);
      },
    );

    test(
      'proposeSlot calls PUT /api/v1/workers/me/bookings/{id}/slot-proposal',
      () async {
        final repo = WorkBookingRepositoryImpl(apiClient);
        apiClient.putResponse = {
          'id': 'bk_123',
          'workerId': 'wk_001',
          'customerId': 'cust_001',
          'serviceName': 'Cleaning',
          'date': '2026-10-27',
          'time': '10:00 AM',
          'location': 'Bengaluru',
          'status': 'SLOT_PROPOSED',
          'price': 1500.0,
        };

        final booking = await repo.proposeSlot(
          'bk_123',
          proposedAt: '2026-10-27T09:00:00.000Z',
          note: 'Adjusted timing for festival',
        );

        expect(
          apiClient.lastPutPath,
          '/api/v1/workers/me/bookings/bk_123/slot-proposal',
        );
        expect(
          apiClient.lastPutBody?['proposedAt'],
          '2026-10-27T09:00:00.000Z',
        );
        expect(booking.id, 'bk_123');
        expect(booking.status, 'SLOT_PROPOSED');
      },
    );

    test(
      'completeBooking calls POST /api/v1/workers/me/bookings/{id}/complete',
      () async {
        final repo = WorkBookingRepositoryImpl(apiClient);
        apiClient.postResponse = {
          'id': 'bk_123',
          'workerId': 'wk_001',
          'customerId': 'cust_001',
          'serviceName': 'Cleaning',
          'date': '2026-10-27',
          'time': '10:00 AM',
          'location': 'Bengaluru',
          'status': 'COMPLETED',
          'price': 1500.0,
        };

        final booking = await repo.completeBooking('bk_123');

        expect(
          apiClient.lastPostPath,
          '/api/v1/workers/me/bookings/bk_123/complete',
        );
        expect(booking.status, 'COMPLETED');
      },
    );

    test(
      'cancelBooking calls POST /api/v1/workers/me/bookings/{id}/cancel',
      () async {
        final repo = WorkBookingRepositoryImpl(apiClient);
        apiClient.postResponse = {
          'id': 'bk_123',
          'workerId': 'wk_001',
          'customerId': 'cust_001',
          'serviceName': 'Cleaning',
          'date': '2026-10-27',
          'time': '10:00 AM',
          'location': 'Bengaluru',
          'status': 'CANCELLED',
          'price': 1500.0,
        };

        final booking = await repo.cancelBooking(
          'bk_123',
          reason: 'Worker sick leave',
        );

        expect(
          apiClient.lastPostPath,
          '/api/v1/workers/me/bookings/bk_123/cancel',
        );
        expect(apiClient.lastPostBody?['reason'], 'Worker sick leave');
        expect(booking.status, 'CANCELLED');
      },
    );

    test(
      'getAttendanceSummary calls GET /api/v1/workers/me/attendance/bookings/{id}/summary',
      () async {
        final attendanceRepo = AttendanceRepositoryImpl(apiClient);
        apiClient.getResponse = {
          'data': {
            'bookingId': 'bk_123',
            'month': '2026-10',
            'from': '2026-10-01',
            'to': '2026-10-31',
            'daysInMonth': 31,
            'present': 26,
            'absent': 2,
            'exception': 3,
            'late': 1,
            'leave': 0,
            'recorded': 31,
          },
        };

        final summary = await attendanceRepo.getAttendanceSummary(
          'bk_123',
          month: '2026-10',
        );

        expect(
          apiClient.lastGetPath,
          '/api/v1/workers/me/attendance/bookings/bk_123/summary',
        );
        expect(apiClient.lastGetQueryParams?['month'], '2026-10');
        expect(summary?.present, 26);
        expect(summary?.absent, 2);
        expect(summary?.daysInMonth, 31);
      },
    );

    test(
      'getRatingForBooking calls GET /api/v1/ratings/bookings/{bookingId}',
      () async {
        final ratingsRepo = RatingsRepositoryImpl(apiClient: apiClient);
        apiClient.getResponse = {
          'id': 'rate_101',
          'bookingId': 'bk_123',
          'score': 5,
          'comment': 'Punctual and professional!',
        };

        final rating = await ratingsRepo.getRatingForBooking('bk_123');

        expect(apiClient.lastGetPath, '/api/v1/ratings/bookings/bk_123');
        expect(rating?.score, 5.0);
        expect(rating?.remark, 'Punctual and professional!');
      },
    );
  });

  group('6. Onboarding Geolocation & Dynamic Pricing Guidance', () {
    late OnboardingRepositoryImpl onboardingRepo;

    setUp(() {
      onboardingRepo = OnboardingRepositoryImpl(
        apiClient: apiClient,
        draftStorage: MockDraftStorage(),
      );
    });

    test(
      'resolveServiceArea calls GET /api/v1/locations/service-area with coordinates',
      () async {
        apiClient.getResponse = {
          'id': 'area_koramangala',
          'name': 'Koramangala, Bengaluru',
          'city': 'Bengaluru',
        };

        final area = await onboardingRepo.resolveServiceArea(
          latitude: 12.9352,
          longitude: 77.6245,
        );

        expect(apiClient.lastGetPath, '/api/v1/locations/service-area');
        expect(apiClient.lastGetQueryParams?['latitude'], 12.9352);
        expect(apiClient.lastGetQueryParams?['longitude'], 77.6245);
        expect(area?['id'], 'area_koramangala');
        expect(area?['name'], 'Koramangala, Bengaluru');
      },
    );

    test(
      'resolveServiceArea gracefully handles 403 Forbidden and returns null',
      () async {
        apiClient.getException = const AccountRestrictedFailure(
          message: 'Forbidden resource',
          code: 'FORBIDDEN',
        );

        final area = await onboardingRepo.resolveServiceArea(
          latitude: 12.9352,
          longitude: 77.6245,
        );

        expect(area, isNull);
      },
    );

    test(
      'resolveServiceArea gracefully handles malformed response and returns null',
      () async {
        apiClient.getResponse = {'unexpectedField': 123};

        final area = await onboardingRepo.resolveServiceArea(
          latitude: 12.9352,
          longitude: 77.6245,
        );

        expect(area, isNull);
      },
    );

    test(
      'getPricingGuidance calls GET /api/v1/pricing/guidance with category and areaId',
      () async {
        apiClient.getResponse = {
          'category': 'DOMESTIC_HELP',
          'areaId': 'area_koramangala',
          'minMinor': 1200000,
          'maxMinor': 2200000,
          'currency': 'INR',
        };

        final guidance = await onboardingRepo.getPricingGuidance(
          category: 'DOMESTIC_HELP',
          areaId: 'area_koramangala',
        );

        expect(apiClient.lastGetPath, '/api/v1/pricing/guidance');
        expect(apiClient.lastGetQueryParams?['category'], 'DOMESTIC_HELP');
        expect(apiClient.lastGetQueryParams?['areaId'], 'area_koramangala');
        expect(guidance?['minMinor'], 1200000);
        expect(guidance?['currency'], 'INR');
      },
    );

    test(
      'getPricingGuidance gracefully handles 403 Forbidden and returns null',
      () async {
        apiClient.getException = const AccountRestrictedFailure(
          message: 'Forbidden resource',
          code: 'FORBIDDEN',
        );

        final guidance = await onboardingRepo.getPricingGuidance(
          category: 'DOMESTIC_HELP',
          areaId: 'area_koramangala',
        );

        expect(guidance, isNull);
      },
    );

    test(
      'getPricingGuidance gracefully handles malformed response and returns null',
      () async {
        apiClient.getResponse = {'unexpectedField': 123};

        final guidance = await onboardingRepo.getPricingGuidance(
          category: 'DOMESTIC_HELP',
          areaId: 'area_koramangala',
        );

        expect(guidance, isNull);
      },
    );
  });
}
