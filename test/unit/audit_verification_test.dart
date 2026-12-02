import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/features/active_work/data/repositories/work_booking_repository_impl.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_model.dart';
import 'package:sevanest_worker_app/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/earnings/data/repositories/earnings_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';

class MockAuditTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'mock_token';

  @override
  Future<String?> getRefreshToken() async => 'mock_refresh';

  @override
  Future<String?> getWorkerId() async => 'mock_worker_id';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class MockAuditApiClient extends ApiClient {
  MockAuditApiClient() : super(tokenStorage: MockAuditTokenStorage());

  final List<String> paths = [];
  String? lastPath;
  String? lastMethod;
  dynamic lastBody;
  Map<String, dynamic>? lastQueryParams;

  dynamic mockResponse;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    paths.add(path);
    lastMethod = 'GET';
    lastQueryParams = queryParams;
    return mockResponse;
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    lastMethod = 'POST';
    lastBody = body;
    lastQueryParams = queryParams;
    return mockResponse;
  }

  @override
  Future<dynamic> put(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    lastMethod = 'PUT';
    lastBody = body;
    lastQueryParams = queryParams;
    return mockResponse;
  }

  @override
  Future<dynamic> patch(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    lastMethod = 'PATCH';
    lastBody = body;
    return mockResponse;
  }

  @override
  Future<dynamic> uploadFileToSignedUrl({
    required String signedUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async => true;
}

void main() {
  group('Backend API Contracts & Model Parsing Audit', () {
    test(
      'JobOpportunityModel parses live WorkerBookingView format accurately',
      () {
        final backendJson = {
          'id': 'bk_123',
          'category': {'name': 'House Cook'},
          'area': {'name': 'Kukatpally'},
          'budgetMinMinor': 1500000,
          'engagement': 'FULL_TIME',
          'availableFrom': '08:00',
          'availableTo': '17:00',
          'scheduledAt': '2026-10-20T08:00:00Z',
          'notes': 'Vegetarian household',
          'status': 'MATCHED',
        };

        final job = JobOpportunityModel.fromJson(backendJson);
        expect(job.id, 'bk_123');
        expect(job.serviceTitle, 'House Cook');
        expect(job.areaName, 'Kukatpally');
        expect(job.monthlyRate, 15000);
        expect(job.engagementType, 'FULL_TIME');
        expect(job.timings, '08:00 - 17:00');
        expect(job.startDate, '2026-10-20');
        expect(job.status, 'MATCHED');
      },
    );

    test(
      'JobsRepositoryImpl queries /api/v1/workers/me/opportunities and accepts booking',
      () async {
        final mockClient = MockAuditApiClient();
        final repo = JobsRepositoryImpl(apiClient: mockClient);

        mockClient.mockResponse = {
          'items': [
            {
              'id': 'bk_456',
              'serviceTitle': 'Elderly Care',
              'areaName': 'Madhapur',
              'monthlyRate': 18000,
              'timings': '08:00 - 18:00',
              'startDate': 'Immediate',
              'engagementType': 'FULL_TIME',
              'status': 'MATCHED',
            },
          ],
        };

        final jobs = await repo.getOpportunities();
        expect(mockClient.paths, contains('/api/v1/workers/me/opportunities'));
        expect(mockClient.paths, contains('/api/v1/workers/me/bookings'));
        expect(jobs.length, 1);
        expect(jobs.first.id, 'bk_456');

        mockClient.mockResponse = {'success': true};
        await repo.acceptJob('bk_456');
        expect(
          mockClient.lastPath,
          '/api/v1/workers/me/bookings/bk_456/accept',
        );
        expect(mockClient.lastMethod, 'POST');
        expect(mockClient.lastBody, isEmpty);

        await repo.declineJob('bk_456');
        expect(
          mockClient.lastPath,
          '/api/v1/workers/me/bookings/bk_456/decline',
        );
        expect(mockClient.lastMethod, 'POST');
      },
    );

    test(
      'JobsRepositoryImpl.getJobDetails queries /api/v1/workers/me/bookings/{id} and handles CANCELLED status safely',
      () async {
        final mockClient = MockAuditApiClient();
        final repo = JobsRepositoryImpl(apiClient: mockClient);

        mockClient.mockResponse = {
          'data': {
            'id': 'bk_999',
            'bookingNumber': 'BK-999',
            'serviceTitle': 'House Cleaning',
            'status': 'CANCELLED',
            'monthlyRate': 12000,
            'areaName': 'Gachibowli',
            'city': 'Hyderabad',
            'timings': '09:00 - 13:00',
            'engagement': 'PART_TIME',
          },
        };

        final job = await repo.getJobDetails('bk_999');
        expect(mockClient.lastPath, '/api/v1/workers/me/bookings/bk_999');
        expect(mockClient.lastMethod, 'GET');
        expect(job, isNotNull);
        expect(job!.id, 'bk_999');
        expect(job.status, 'CANCELLED');
        expect(job.areaName, 'Gachibowli');
      },
    );

    test(
      'AttendanceModel parses live AttendanceView and handles note/notes safely',
      () {
        final backendJson = {
          'id': 'att_789',
          'bookingId': 'bk_123',
          'date': '2026-10-14',
          'status': 'PRESENT',
          'note': 'Logged on time with household',
          'verifiedAt': '2026-10-14T09:00:00Z',
        };

        final record = AttendanceRecordModel.fromJson(backendJson);
        expect(record.id, 'att_789');
        expect(record.bookingId, 'bk_123');
        expect(record.status, 'PRESENT');
        expect(record.notes, 'Logged on time with household');
      },
    );

    test(
      'AttendanceRepositoryImpl queries and marks /api/v1/workers/me/attendance/bookings',
      () async {
        final mockClient = MockAuditApiClient();
        final repo = AttendanceRepositoryImpl(mockClient);

        mockClient.mockResponse = {
          'items': [
            {
              'id': 'att_101',
              'bookingId': 'bk_123',
              'date': '2026-10-14T08:00:00Z',
              'status': 'PRESENT',
              'note': 'Regular shift',
            },
          ],
        };

        final history = await repo.getAttendanceHistory('bk_123');
        expect(
          mockClient.lastPath,
          '/api/v1/workers/me/attendance/bookings/bk_123',
        );
        expect(history.length, 1);

        mockClient.mockResponse = {
          'id': 'att_102',
          'bookingId': 'bk_123',
          'date': '2026-10-15T08:00:00Z',
          'status': 'PRESENT',
        };
        final testRecord = AttendanceRecordModel(
          id: 'att_102',
          bookingId: 'bk_123',
          bookingReference: '#BK-123',
          date: DateTime.parse('2026-10-15'),
          status: 'PRESENT',
          notes: 'Done',
          idempotencyKey: 'idemp_102',
        );
        await repo.markAttendance(testRecord);
        expect(
          mockClient.lastPath,
          '/api/v1/workers/me/attendance/bookings/bk_123',
        );
        expect(mockClient.lastMethod, 'POST');
        expect(mockClient.lastBody['status'], 'PRESENT');
      },
    );

    test(
      'WorkBookingRepositoryImpl uses /api/v1/workers/me/bookings',
      () async {
        final mockClient = MockAuditApiClient();
        final repo = WorkBookingRepositoryImpl(mockClient);

        mockClient.mockResponse = {
          'items': [
            {
              'id': 'bk_active',
              'customerName': 'Suresh Reddy',
              'customerPhone': '+919876543210',
              'address': 'Flat 302, Green Meadows',
              'serviceType': 'Housekeeper',
              'status': 'CONFIRMED',
              'monthlySalary': '₹16,000/mo',
              'startDate': '2026-10-01',
              'timings': '09:00 - 18:00',
            },
          ],
        };

        final bookings = await repo.getBookings();
        expect(mockClient.lastPath, '/api/v1/workers/me/bookings');
        expect(bookings.length, 1);
        expect(bookings.first.id, 'bk_active');

        mockClient.mockResponse = {'success': true};
        await repo.checkIn('bk_active');
        expect(
          mockClient.lastPath,
          '/api/v1/workers/me/bookings/bk_active/start',
        );
        expect(mockClient.lastMethod, 'POST');
      },
    );

    test(
      'NotificationItemModel parses readAt timestamp into boolean isRead',
      () {
        final unreadJson = {
          'id': 'notif_1',
          'title': 'New Booking Offer',
          'message': 'You have a new matching opportunity',
          'category': 'JOB_OFFER',
          'time': 'Just now',
          'createdAt': '2026-10-14T09:00:00Z',
          'readAt': null,
        };
        final unread = NotificationItemModel.fromJson(unreadJson);
        expect(unread.isRead, false);

        final readJson = {
          'id': 'notif_2',
          'title': 'Payment Credited',
          'message': 'Your weekly payout has been processed',
          'category': 'SYSTEM',
          'time': '2h ago',
          'createdAt': '2026-10-14T08:00:00Z',
          'readAt': '2026-10-14T08:15:00Z',
        };
        final read = NotificationItemModel.fromJson(readJson);
        expect(read.isRead, true);
      },
    );

    test(
      'NotificationsRepositoryImpl registers device token at PUT /api/v1/auth/device-token',
      () async {
        final mockClient = MockAuditApiClient();
        final repo = NotificationsRepositoryImpl(apiClient: mockClient);

        mockClient.mockResponse = {'success': true};
        await repo.registerDeviceToken('fcm_sample_token_xyz');
        expect(mockClient.lastPath, '/api/v1/auth/device-token');
        expect(mockClient.lastMethod, 'PUT');
        expect(mockClient.lastBody['token'], 'fcm_sample_token_xyz');
      },
    );

    test('SupportRepositoryImpl uses live CreateTicketDto contract', () async {
      final mockClient = MockAuditApiClient();
      final repo = SupportRepositoryImpl(apiClient: mockClient);

      mockClient.mockResponse = {
        'id': 'tkt_999',
        'subject': 'Payout Query',
        'description': 'My bank transfer is still showing pending after 3 days',
        'category': 'PAYMENT',
        'status': 'OPEN',
        'priority': 'MEDIUM',
        'createdAt': '2026-10-14T10:00:00Z',
      };

      final ticket = await repo.createTicket(
        subject: 'Payout Query',
        description: 'My bank transfer is still showing pending after 3 days',
        category: 'PAYMENT',
      );

      expect(mockClient.lastPath, '/api/v1/support/tickets');
      expect(mockClient.lastMethod, 'POST');
      expect(mockClient.lastBody['categoryId'], 'PAYMENT');
      expect(mockClient.lastBody['subject'], 'Payout Query');
      expect(
        mockClient.lastBody['description'],
        'My bank transfer is still showing pending after 3 days',
      );
      expect(ticket.id, 'tkt_999');
      expect(ticket.subject, 'Payout Query');
    });

    test(
      'SupportRepositoryImpl handles optional null subject and separate description',
      () async {
        final mockClient = MockAuditApiClient();
        final repo = SupportRepositoryImpl(apiClient: mockClient);

        mockClient.mockResponse = {
          'id': 'tkt_1000',
          'subject': null,
          'description': 'General question without explicit subject',
          'category': 'GENERAL',
          'status': 'OPEN',
          'createdAt': '2026-10-14T11:00:00Z',
        };

        final ticket = await repo.createTicket(
          category: 'GENERAL',
          description: 'General question without explicit subject',
        );

        expect(mockClient.lastPath, '/api/v1/support/tickets');
        expect(mockClient.lastMethod, 'POST');
        expect(mockClient.lastBody['categoryId'], 'GENERAL');
        expect(mockClient.lastBody.containsKey('subject'), isFalse);
        expect(
          mockClient.lastBody['description'],
          'General question without explicit subject',
        );
        expect(ticket.id, 'tkt_1000');
        expect(ticket.subject, isNull);
        expect(ticket.displaySubject, 'Support Request');
      },
    );

    test(
      'RatingSummaryModel and RatingItemModel parse live backend metrics and reviews',
      () {
        final summaryJson = {'average': 4.85, 'count': 24};
        final summary = RatingSummaryModel.fromJson(summaryJson);
        expect(summary.overallScore, 4.85);
        expect(summary.totalReviews, 24);

        final ratingJson = {
          'id': 'rate_1',
          'score': 5.0,
          'review': 'Excellent punctuality and very thorough cooking.',
          'customerName': 'Meera K.',
          'categoryName': 'Chef',
          'createdAt': '2026-10-12T10:00:00Z',
        };
        final item = RatingItemModel.fromJson(ratingJson);
        expect(item.id, 'rate_1');
        expect(item.score, 5.0);
        expect(item.remark, 'Excellent punctuality and very thorough cooking.');
        expect(item.customerAlias, 'Meera K.');
      },
    );

    test(
      'WorkerEarningsViewModel parses live WorkerEarningsView and EarningsRepositoryImpl queries /api/v1/workers/me/earnings',
      () async {
        final mockClient = MockAuditApiClient();
        final repo = EarningsRepositoryImpl(apiClient: mockClient);

        mockClient.mockResponse = {
          'data': [
            {
              'id': 'wage_01',
              'bookingId': 'bk_123',
              'amountMinor': 950000,
              'currency': 'INR',
              'periodLabel': 'October 2026',
              'method': 'BANK_TRANSFER',
              'referenceText': 'Monthly Retainer Disbursed',
              'recordedAt': '2026-10-31T18:30:00.000Z',
            },
          ],
          'meta': {'page': 1, 'limit': 20, 'total': 1},
          'totals': {
            'currency': 'INR',
            'amountMinor': 950000,
            'paymentCount': 1,
          },
        };

        final result = await repo.getEarnings();
        expect(mockClient.lastPath, '/api/v1/workers/me/earnings');
        expect(mockClient.lastMethod, 'GET');
        expect(result.data.length, 1);
        expect(result.data.first.amountRupees, 9500.0);
        expect(result.data.first.method, 'BANK_TRANSFER');
        expect(result.totals.totalRupees, 9500.0);
        expect(result.totals.paymentCount, 1);
      },
    );

    test(
      'AttendanceRepositoryImpl.checkIn and checkOut call live dedicated worker attendance endpoints',
      () async {
        final mockClient = MockAuditApiClient();
        final repo = AttendanceRepositoryImpl(mockClient);

        mockClient.mockResponse = {
          'id': 'att_01',
          'bookingId': 'bk_123',
          'status': 'PRESENT',
          'checkInTime': '08:00',
        };

        final checkInResult = await repo.checkIn('bk_123');
        expect(
          mockClient.lastPath,
          '/api/v1/workers/me/attendance/bookings/bk_123/check-in',
        );
        expect(mockClient.lastMethod, 'POST');
        expect(checkInResult?.status, 'PRESENT');

        mockClient.mockResponse = {
          'id': 'att_01',
          'bookingId': 'bk_123',
          'status': 'PRESENT',
          'checkInTime': '08:00',
          'checkOutTime': '16:00',
        };

        final checkOutResult = await repo.checkOut('bk_123');
        expect(
          mockClient.lastPath,
          '/api/v1/workers/me/attendance/bookings/bk_123/check-out',
        );
        expect(mockClient.lastMethod, 'POST');
        expect(checkOutResult?.status, 'PRESENT');
      },
    );
  });
}
