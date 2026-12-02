import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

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

class MockApiClient extends ApiClient {
  MockApiClient() : super(tokenStorage: FakeTokenStorage());

  String? lastPutPath;
  dynamic lastPutBody;
  dynamic putResponse;

  String? lastPostPath;
  dynamic lastPostBody;
  dynamic postResponse;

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
}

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

void main() {
  group('Worker App Backend Integration & Persistence Fixes', () {
    test(
      '1. WorkerProfileModel parses criminalDeclaration correctly from JSON',
      () {
        final json = {
          'id': 'w_101',
          'name': 'Ramesh Kumar',
          'mobile': '+919123456789',
          'onboardingStatus': 'DRAFT',
          'criminalDeclaration': {
            'hasCriminalRecord': false,
            'details': null,
            'acceptedAt': '2026-10-16T04:56:55.569Z',
          },
        };

        final profile = WorkerProfileModel.fromJson(json);
        expect(profile.name, 'Ramesh Kumar');
        expect(profile.criminalDeclaration, isNotNull);
        expect(profile.criminalDeclaration!.hasCriminalRecord, false);
        expect(profile.criminalDeclaration!.details, isNull);
        expect(
          profile.criminalDeclaration!.acceptedAt,
          '2026-10-16T04:56:55.569Z',
        );

        final serialized = profile.toJson();
        expect(serialized['criminalDeclaration'], isNotNull);
        expect(serialized['criminalDeclaration']['hasCriminalRecord'], false);
        expect(
          serialized['criminalDeclaration']['acceptedAt'],
          '2026-10-16T04:56:55.569Z',
        );
      },
    );

    test(
      '2. CriminalDeclarationModel with record and details parses properly',
      () {
        final json = {
          'hasCriminalRecord': true,
          'details': 'Pending traffic citation',
          'acceptedAt': '2026-10-16T04:58:00.000Z',
        };

        final model = CriminalDeclarationModel.fromJson(json);
        expect(model.hasCriminalRecord, true);
        expect(model.details, 'Pending traffic citation');
        expect(model.acceptedAt, '2026-10-16T04:58:00.000Z');

        final out = model.toJson();
        expect(out['hasCriminalRecord'], true);
        expect(out['details'], 'Pending traffic citation');
        expect(out['acceptedAt'], '2026-10-16T04:58:00.000Z');
      },
    );

    test(
      '3. OnboardingRepository.setCriminalDeclaration calls canonical PUT endpoint',
      () async {
        final mockClient = MockApiClient();
        mockClient.putResponse = {
          'id': 'w_101',
          'name': 'Ramesh Kumar',
          'criminalDeclaration': {
            'hasCriminalRecord': false,
            'details': null,
            'acceptedAt': '2026-10-16T05:00:00.000Z',
          },
        };
        final repo = OnboardingRepositoryImpl(
          apiClient: mockClient,
          draftStorage: MockDraftStorage(),
        );

        final res = await repo.setCriminalDeclaration(
          hasCriminalRecord: false,
          accepted: true,
        );

        expect(
          mockClient.lastPutPath,
          '/api/v1/workers/me/criminal-declaration',
        );
        expect(mockClient.lastPutBody!['hasCriminalRecord'], false);
        expect(mockClient.lastPutBody!['accepted'], true);
        expect(mockClient.lastPutBody!['details'], isNull);
        expect(res.criminalDeclaration?.acceptedAt, '2026-10-16T05:00:00.000Z');
      },
    );

    test(
      '4. JobsRepositoryImpl.acceptJob dispatches worker /accept without startDate',
      () async {
        final mockClient = MockApiClient();
        mockClient.postResponse = {
          'id': 'bk-9999',
          'status': 'MATCHED',
          'workerRespondedAt': '2026-11-06T10:00:00.000Z',
        };
        final jobsRepo = JobsRepositoryImpl(apiClient: mockClient);

        final accepted = await jobsRepo.acceptJob('bk-9999');

        expect(
          mockClient.lastPostPath,
          '/api/v1/workers/me/bookings/bk-9999/accept',
        );
        expect(mockClient.lastPostBody, isA<Map<String, dynamic>>());
        final body = mockClient.lastPostBody as Map<String, dynamic>;
        expect(body.containsKey('startDate'), false);
        expect(body, isEmpty);
        expect(accepted.status, 'MATCHED');
        expect(accepted.workerRespondedAt, '2026-11-06T10:00:00.000Z');
      },
    );

    test(
      '5. Verification model parses SKILL_CERTIFICATE and LICENSE checks',
      () {
        final json = {
          'level': 'IN_PROGRESS',
          'requiredChecks': ['IDENTITY'],
          'checks': [
            {
              'checkType': 'SKILL_CERTIFICATE',
              'status': 'SUBMITTED',
              'required': false,
              'submittedAt': '2026-10-16T04:56:05.591Z',
              'reviewedAt': null,
              'remarks': null,
              'recheckAt': null,
              'documents': [
                {
                  'id': 'doc_skill_01',
                  'status': 'UPLOADED',
                  'contentType': 'image/jpeg',
                  'sizeBytes': 3295,
                  'submitted': true,
                  'createdAt': '2026-10-16T04:56:03.954Z',
                },
              ],
            },
            {
              'checkType': 'LICENSE',
              'status': 'SUBMITTED',
              'required': false,
              'submittedAt': '2026-10-16T04:56:18.000Z',
              'reviewedAt': null,
              'remarks': null,
              'recheckAt': null,
              'documents': [],
            },
          ],
        };

        final statusModel = VerificationStatusModel.fromJson(json);
        expect(statusModel.checks.length, 2);
        expect(statusModel.checks[0].checkType, 'SKILL_CERTIFICATE');
        expect(statusModel.checks[0].status, 'SUBMITTED');
        expect(statusModel.checks[0].documents.length, 1);
        expect(statusModel.checks[0].documents[0].status, 'UPLOADED');
        expect(statusModel.checks[1].checkType, 'LICENSE');
        expect(statusModel.checks[1].status, 'SUBMITTED');
      },
    );
  });
}
