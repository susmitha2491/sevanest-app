import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/onboarding_flow.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_summary_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_transaction_item_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/repositories/earnings_repository_impl.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}
  @override
  Future<String?> getAccessToken() async => 'test-token';
  @override
  Future<String?> getRefreshToken() async => 'test-refresh';
  @override
  Future<String?> getWorkerId() async => 'test-worker-id';
  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class _MockApiClient extends ApiClient {
  _MockApiClient() : super(tokenStorage: _FakeTokenStorage());

  String? lastGetPath;
  String? lastPostPath;
  dynamic lastPostBody;

  dynamic mockGetResponse;
  dynamic mockPostResponse;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastGetPath = path;
    return mockGetResponse;
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    lastPostPath = path;
    lastPostBody = body;
    return mockPostResponse;
  }
}

class _InMemoryDraftStorage implements LocalDraftStorage {
  Map<String, dynamic> _data = {};
  String? _lang;
  bool _firstLaunchDone = false;

  @override
  Future<void> clearOnboardingDraft() async => _data.clear();
  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => Map.from(_data);
  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    _data = Map.from(draft);
  }

  @override
  Future<String?> getPreferredLanguage() async => _lang;
  @override
  Future<void> setPreferredLanguage(String lang) async => _lang = lang;

  @override
  Future<bool> isFirstLaunchCompleted() async => _firstLaunchDone;
  @override
  Future<void> setFirstLaunchCompleted() async => _firstLaunchDone = true;
}

void main() {
  group('Requirement 1 & 2: Mandatory Profile Photo and Persistence Tests', () {
    test(
      'OnboardingFlow requires confirmed profile photo or photo path to advance',
      () {
        // Empty draft starts at profile photo
        expect(
          OnboardingFlow.resumeRoute(const <String, dynamic>{}, null),
          RouteNames.profilePhoto,
        );

        // Draft with profilePhotoSkipped alone does NOT bypass to personal details
        expect(
          OnboardingFlow.resumeRoute(const {'profilePhotoSkipped': true}, null),
          RouteNames.profilePhoto,
        );

        // Valid confirmed photo advances to personal details
        expect(
          OnboardingFlow.resumeRoute(const {
            'profilePhotoConfirmed': true,
            'profilePhotoPath': '/storage/emulated/0/DCIM/photo.jpg',
          }, null),
          RouteNames.personalDetails,
        );
      },
    );

    test(
      'OnboardingRepository.getPhotoUrl retrieves active photo link from backend',
      () async {
        final mockClient = _MockApiClient();
        final draftStorage = _InMemoryDraftStorage();
        final repo = OnboardingRepositoryImpl(
          apiClient: mockClient,
          draftStorage: draftStorage,
        );

        mockClient.mockGetResponse = {
          'url': 'https://s3.ap-south-1.amazonaws.com/sevanest/small.webp',
          'largeUrl': 'https://s3.ap-south-1.amazonaws.com/sevanest/large.webp',
          'expiresAt': '2026-11-08T18:00:00Z',
          'cacheKey': 'cache_abc123',
        };

        final photoUrl = await repo.getPhotoUrl();

        expect(mockClient.lastGetPath, '/api/v1/workers/me/photo');
        expect(
          photoUrl,
          'https://s3.ap-south-1.amazonaws.com/sevanest/large.webp',
        );
      },
    );

    test(
      'OnboardingRepository.getPhotoUrl returns null when worker has no photo',
      () async {
        final mockClient = _MockApiClient();
        final draftStorage = _InMemoryDraftStorage();
        final repo = OnboardingRepositoryImpl(
          apiClient: mockClient,
          draftStorage: draftStorage,
        );

        mockClient.mockGetResponse = null;
        final photoUrl = await repo.getPhotoUrl();
        expect(photoUrl, isNull);
      },
    );
  });

  group('Requirement 3: Work Type Selection & Shifts Logic Tests', () {
    test(
      'OnboardingFlow routes FULL_TIME to availability for shift selection',
      () {
        final route = OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'FULL_TIME',
          'areaIds': ['indiranagar', 'koramangala'],
        }, null);
        expect(route, RouteNames.availability);
      },
    );

    test(
      'OnboardingFlow routes LIVE_IN to availability for shift selection',
      () {
        final route = OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'LIVE_IN',
          'areaIds': ['whitefield'],
        }, null);
        expect(route, RouteNames.availability);
      },
    );

    test(
      'OnboardingFlow routes PART_TIME to availability to collect shifts and hours',
      () {
        final route = OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'PART_TIME',
          'areaIds': ['hsr-layout'],
          'shifts': ['Morning'],
        }, null);
        expect(route, RouteNames.availability);
      },
    );

    test(
      'OnboardingFlow routes HOURLY to availability to collect shifts and hours',
      () {
        final route = OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'HOURLY',
          'areaIds': ['hsr-layout'],
          'salaryCadence': 'Per Hour',
        }, null);
        expect(route, RouteNames.availability);
      },
    );
  });

  group('Requirement 4: Wallet Completed and Paid Work Reflection Tests', () {
    test(
      'WalletSummaryModel accurately parses both suffixed and standard fields',
      () {
        final summary = WalletSummaryModel.fromJson({
          'availableBalanceMinor': 250000,
          'pendingEarningsMinor': 75000,
          'totalEarningsMinor': 325000,
          'totalPaidMinor': 50000,
          'currency': 'INR',
        });

        expect(summary.availableBalanceMinor, 250000);
        expect(summary.availableBalanceRupees, 2500.0);
        expect(summary.pendingEarningsRupees, 750.0);
        expect(summary.totalEarningsRupees, 3250.0);
        expect(summary.totalPaidRupees, 500.0);
      },
    );

    test(
      'WalletSummaryModel falls back to un-suffixed integer keys without losing precision',
      () {
        final summary = WalletSummaryModel.fromJson({
          'availableBalance': 180000,
          'pendingEarnings': 20000,
          'totalEarnings': 200000,
          'totalPaid': 0,
        });

        expect(summary.availableBalanceMinor, 180000);
        expect(summary.availableBalanceRupees, 1800.0);
        expect(summary.pendingEarningsRupees, 200.0);
        expect(summary.totalEarningsRupees, 2000.0);
        expect(summary.totalPaidRupees, 0.0);
      },
    );

    test(
      'WalletTransactionPageResponse accurately parses items and distinguishes states',
      () {
        final response = WalletTransactionPageResponse.fromJson({
          'data': [
            {
              'id': 'txn_1',
              'amountMinor': 120000,
              'type': 'CREDIT',
              'status': 'SETTLED',
              'description': 'Deep Cleaning Shift',
              'referenceType': 'BOOKING',
              'createdAt': '2026-11-08T10:00:00Z',
            },
            {
              'id': 'txn_2',
              'amountMinor': 50000,
              'type': 'CREDIT',
              'status': 'PENDING',
              'description': 'Cooking Shift - In Escrow',
              'referenceType': 'BOOKING',
              'createdAt': '2026-11-08T11:00:00Z',
            },
          ],
        });

        expect(response.data.length, 2);
        expect(response.data[0].isCredit, isTrue);
        expect(response.data[0].isSettled, isTrue);
        expect(response.data[0].amountRupees, 1200.0);

        expect(response.data[1].isCredit, isTrue);
        expect(response.data[1].isPending, isTrue);
        expect(response.data[1].amountRupees, 500.0);
      },
    );

    test(
      'EarningsRepositoryImpl.getWalletSummary handles network errors gracefully',
      () async {
        final mockClient = _MockApiClient();
        final repo = EarningsRepositoryImpl(apiClient: mockClient);

        mockClient.mockGetResponse = null;
        final summary = await repo.getWalletSummary();

        expect(summary.availableBalanceMinor, 0);
        expect(summary.totalEarningsMinor, 0);
      },
    );
  });
}
