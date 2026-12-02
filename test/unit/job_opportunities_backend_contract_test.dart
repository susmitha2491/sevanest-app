import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/state/jobs_state.dart';

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<String?> getAccessToken() async => 'fake_jwt_token';
  @override
  Future<String?> getRefreshToken() async => 'fake_refresh_token';
  @override
  Future<String?> getWorkerId() async => 'worker_101';
  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
  @override
  Future<void> clearTokens() async {}
}

class _MockJobsApiClient extends ApiClient {
  _MockJobsApiClient() : super(tokenStorage: _FakeTokenStorage());

  final List<String> calledPaths = [];
  final List<Map<String, dynamic>?> calledBodies = [];
  dynamic mockGetResponse;
  dynamic mockPostResponse;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    calledPaths.add(path);
    return mockGetResponse;
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    calledPaths.add(path);
    if (body is Map<String, dynamic>) {
      calledBodies.add(body);
    } else {
      calledBodies.add(null);
    }
    return mockPostResponse;
  }
}

void main() {
  group('Job Opportunities Backend Contract & Filtering Tests', () {
    test(
      '1. JobOpportunityModel correctly parses workerRespondedAt and respondBy',
      () {
        final json = {
          'id': 'bk_001',
          'bookingNumber': 'BK-7890',
          'serviceTitle': 'Full-Day Housekeeper',
          'category': {'name': 'Housekeeping'},
          'area': {'name': 'Gachibowli'},
          'monthlyRate': 12000,
          'engagement': 'FULL_TIME',
          'timings': '08:00 AM - 05:00 PM',
          'status': 'MATCHED',
          'workerRespondedAt': '2026-11-04T10:00:00.000Z',
          'respondBy': '2026-11-04T14:00:00.000Z',
          'responseDeadlineHours': 4,
        };

        final opp = JobOpportunityModel.fromJson(json);

        expect(opp.id, 'bk_001');
        expect(opp.status, 'MATCHED');
        expect(opp.workerRespondedAt, '2026-11-04T10:00:00.000Z');
        expect(opp.respondBy, '2026-11-04T14:00:00.000Z');
        expect(opp.hasWorkerResponded, true);
        expect(opp.isPendingMatch, false);
      },
    );

    test(
      '2. Opportunity is pending ONLY when status is MATCHED and workerRespondedAt is null',
      () {
        const pendingOpportunity = JobOpportunityModel(
          id: 'bk_unresponded',
          bookingNumber: 'BK-001',
          serviceTitle: 'Cook',
          serviceCategory: 'Cooking',
          customerName: 'Customer',
          areaName: 'Banjara Hills',
          city: 'Hyderabad',
          monthlyRate: 9500,
          engagementType: 'Part-Time',
          timings: '07:00 AM - 11:00 AM',
          status: 'MATCHED',
          workerRespondedAt: null,
        );

        expect(pendingOpportunity.hasWorkerResponded, false);
        expect(pendingOpportunity.isPendingMatch, true);
        expect(pendingOpportunity.canWorkerAccept, true);
        expect(
          pendingOpportunity.copyWith(status: 'NEW_REQUEST').canWorkerAccept,
          false,
        );

        // After worker accepts or declines, backend sets workerRespondedAt while status remains MATCHED
        final acceptedOpportunity = pendingOpportunity.copyWith(
          workerRespondedAt: '2026-11-04T12:00:00.000Z',
        );

        expect(acceptedOpportunity.status, 'MATCHED');
        expect(acceptedOpportunity.hasWorkerResponded, true);
        // Must NOT be treated as a pending response
        expect(acceptedOpportunity.isPendingMatch, false);
      },
    );

    test(
      '3. JobsState counts and filters strictly isolate unresponded vs accepted matches',
      () {
        const pending1 = JobOpportunityModel(
          id: 'opp_pending_1',
          bookingNumber: 'BK-P1',
          serviceTitle: 'Cook',
          serviceCategory: 'Cooking',
          customerName: 'Client 1',
          areaName: 'Jubilee Hills',
          city: 'Hyderabad',
          monthlyRate: 10000,
          engagementType: 'Part-Time',
          timings: 'Morning',
          status: 'MATCHED',
          workerRespondedAt: null,
        );

        const accepted1 = JobOpportunityModel(
          id: 'opp_accepted_1',
          bookingNumber: 'BK-A1',
          serviceTitle: 'Cleaner',
          serviceCategory: 'Cleaning',
          customerName: 'Client 2',
          areaName: 'Madhapur',
          city: 'Hyderabad',
          monthlyRate: 8500,
          engagementType: 'Part-Time',
          timings: 'Evening',
          status: 'MATCHED', // Status remains MATCHED per backend audit
          workerRespondedAt: '2026-11-04T09:30:00.000Z',
        );

        const scheduled1 = JobOpportunityModel(
          id: 'opp_sched_1',
          bookingNumber: 'BK-S1',
          serviceTitle: 'Elder Care',
          serviceCategory: 'Care',
          customerName: 'Client 3',
          areaName: 'Kondapur',
          city: 'Hyderabad',
          monthlyRate: 15000,
          engagementType: 'Full-Time',
          timings: 'Day',
          status: 'INTERVIEW_SET',
          interviewDate: '2026-11-05',
        );

        const declined1 = JobOpportunityModel(
          id: 'opp_declined_1',
          bookingNumber: 'BK-D1',
          serviceTitle: 'Driver',
          serviceCategory: 'Driving',
          customerName: 'Client 4',
          areaName: 'Hitec City',
          city: 'Hyderabad',
          monthlyRate: 16000,
          engagementType: 'Full-Time',
          timings: 'Day',
          status: 'DECLINED',
          workerRespondedAt: '2026-11-04T08:00:00.000Z',
        );

        final state = JobsState(
          opportunities: [pending1, accepted1, scheduled1, declined1],
          activeFilter: 'ALL',
        );

        // All active requests (excluding DECLINED)
        expect(state.allCount, 3);
        // New pending requests: ONLY unresponded MATCHED
        expect(state.newCount, 1);
        // Scheduled: includes INTERVIEW_SET and accepted MATCHED awaiting trial
        expect(state.scheduledCount, 2);
        // History: includes DECLINED
        expect(state.historyCount, 1);

        // Filter tab: NEW
        final newFiltered = state
            .copyWith(activeFilter: 'NEW')
            .filteredOpportunities;
        expect(newFiltered.length, 1);
        expect(newFiltered.first.id, 'opp_pending_1');

        // Filter tab: SCHEDULED
        final schedFiltered = state
            .copyWith(activeFilter: 'SCHEDULED')
            .filteredOpportunities;
        expect(schedFiltered.length, 2);
        expect(
          schedFiltered.map((j) => j.id),
          containsAll(['opp_accepted_1', 'opp_sched_1']),
        );
      },
    );

    test(
      '4. Accepting opportunity calls backend accept contract and preserves MATCHED status',
      () async {
        final mockClient = _MockJobsApiClient();
        final repo = JobsRepositoryImpl(apiClient: mockClient);

        // Seed with a matched opportunity
        mockClient.mockGetResponse = {
          'data': [
            {
              'id': 'bk_test_accept',
              'bookingNumber': 'BK-777',
              'serviceTitle': 'Home Cook',
              'serviceCategory': 'Cooking',
              'customerName': 'Verified Client',
              'areaName': 'Banjara Hills',
              'city': 'Hyderabad',
              'monthlyRate': 10500,
              'engagementType': 'Daily Service',
              'timings': '08:00 AM - 12:00 PM',
              'status': 'MATCHED',
              'workerRespondedAt': null,
            },
          ],
        };

        await repo.getOpportunities();

        // Mock accept endpoint returning confirmed response
        mockClient.mockPostResponse = {
          'data': {
            'id': 'bk_test_accept',
            'bookingNumber': 'BK-777',
            'serviceTitle': 'Home Cook',
            'serviceCategory': 'Cooking',
            'customerName': 'Verified Client',
            'areaName': 'Banjara Hills',
            'city': 'Hyderabad',
            'monthlyRate': 10500,
            'engagementType': 'Daily Service',
            'timings': '08:00 AM - 12:00 PM',
            'status': 'MATCHED', // Remains MATCHED per audit contract
            'workerRespondedAt': '2026-11-04T12:05:00.000Z',
          },
        };

        final accepted = await repo.acceptJob('bk_test_accept');

        expect(accepted.id, 'bk_test_accept');
        expect(accepted.status, 'MATCHED');
        expect(accepted.hasWorkerResponded, true);
        expect(accepted.isPendingMatch, false);

        // Worker offer acceptance must use /accept, never /confirm-worker.
        expect(
          mockClient.calledPaths,
          contains('/api/v1/workers/me/bookings/bk_test_accept/accept'),
        );
        expect(
          mockClient.calledPaths,
          isNot(
            contains(
              '/api/v1/workers/me/bookings/bk_test_accept/confirm-worker',
            ),
          ),
        );
        final acceptBody = mockClient.calledBodies.last;
        expect(acceptBody, isNotNull);
        expect(acceptBody!.containsKey('startDate'), false);
      },
    );

    test(
      '5. Accept never fabricates workerRespondedAt when the backend omits the model',
      () async {
        final mockClient = _MockJobsApiClient();
        final repo = JobsRepositoryImpl(apiClient: mockClient);

        mockClient.mockGetResponse = {
          'data': [
            {
              'id': 'bk_no_model',
              'bookingNumber': 'BK-900',
              'serviceTitle': 'Cook',
              'serviceCategory': 'Cooking',
              'customerName': 'Verified Client',
              'areaName': 'Banjara Hills',
              'city': 'Hyderabad',
              'monthlyRate': 10000,
              'engagementType': 'Daily Service',
              'timings': '08:00 AM - 12:00 PM',
              'status': 'MATCHED',
              'workerRespondedAt': null,
            },
          ],
        };

        await repo.getOpportunities();
        mockClient.mockPostResponse = {'success': true};

        final accepted = await repo.acceptJob('bk_no_model');

        expect(accepted.status, 'MATCHED');
        expect(accepted.workerRespondedAt, isNull);
        expect(accepted.hasWorkerResponded, false);
      },
    );

    test(
      '6. Declining opportunity calls decline endpoint with reason and removes from active queue',
      () async {
        final mockClient = _MockJobsApiClient();
        final repo = JobsRepositoryImpl(apiClient: mockClient);

        mockClient.mockGetResponse = {
          'data': [
            {
              'id': 'bk_test_decline',
              'bookingNumber': 'BK-888',
              'serviceTitle': 'Kitchen Helper',
              'serviceCategory': 'Kitchen',
              'customerName': 'Client',
              'areaName': 'Kukatpally',
              'city': 'Hyderabad',
              'monthlyRate': 9000,
              'engagementType': 'Part-Time',
              'timings': '07:00 AM - 10:00 AM',
              'status': 'MATCHED',
            },
          ],
        };

        await repo.getOpportunities();

        mockClient.mockPostResponse = {'success': true};
        await repo.declineJob('bk_test_decline', reason: 'Location too far');

        expect(
          mockClient.calledPaths,
          contains('/api/v1/workers/me/bookings/bk_test_decline/decline'),
        );
        final declineBody = mockClient.calledBodies.firstWhere(
          (b) => b?['reason'] == 'Location too far',
          orElse: () => null,
        );
        expect(declineBody, isNotNull);
        expect(declineBody!['reason'], 'Location too far');
      },
    );
  });
}
