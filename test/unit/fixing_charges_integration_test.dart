import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/core/utils/charge_basis.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/state/work_profile_state.dart';

class _InMemoryTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'test-access-token';

  @override
  Future<String?> getRefreshToken() async => 'test-refresh-token';

  @override
  Future<String?> getWorkerId() async => 'worker-test-1';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class _InMemoryDraftStorage implements LocalDraftStorage {
  Map<String, dynamic>? _draft;
  String? _language;
  bool _firstLaunch = false;

  @override
  Future<void> clearOnboardingDraft() async => _draft = null;

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => _draft;

  @override
  Future<String?> getPreferredLanguage() async => _language;

  @override
  Future<bool> isFirstLaunchCompleted() async => _firstLaunch;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    _draft = Map<String, dynamic>.from(draft);
  }

  @override
  Future<void> setFirstLaunchCompleted() async => _firstLaunch = true;

  @override
  Future<void> setPreferredLanguage(String lang) async => _language = lang;
}

class _FakeWorkProfileRepo implements WorkProfileRepository {
  WorkProfileModel serverProfile = const WorkProfileModel(
    id: 'w-1',
    name: 'Test Worker',
    expectedSalary: 0,
  );
  bool failUpdate = false;
  int? lastUpdatedExpectedSalary;
  int? lastUpdatedExperienceYears;
  List<String>? lastUpdatedLanguages;

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => const [];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [];

  @override
  Future<WorkProfileModel> getWorkProfile() async => serverProfile;

  @override
  Future<void> updateAvailability({
    required String engagementPreference,
    required List<String> areaIds,
    required List<Map<String, dynamic>> timeWindows,
  }) async {}

  @override
  Future<void> updateProfile({
    required int experienceYears,
    required List<String> languages,
    required int expectedSalary,
  }) async {
    if (failUpdate) {
      throw Exception('HTTP 500 Update failed');
    }
    lastUpdatedExperienceYears = experienceYears;
    lastUpdatedLanguages = languages;
    lastUpdatedExpectedSalary = expectedSalary;
    serverProfile = serverProfile.copyWith(
      experienceYears: experienceYears,
      languages: languages,
      expectedSalary: expectedSalary,
    );
  }

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}
}

void main() {
  group('ChargeBasis parsing, validation, and formatting', () {
    test('parses canonical, UI, and legacy cadence tokens accurately', () {
      expect(ChargeBasis.tryParse('DAY'), ChargeBasis.daily);
      expect(ChargeBasis.tryParse('Daily'), ChargeBasis.daily);
      expect(ChargeBasis.tryParse('Per Day'), ChargeBasis.daily);

      expect(ChargeBasis.tryParse('HOUR'), ChargeBasis.hourly);
      expect(ChargeBasis.tryParse('Hourly'), ChargeBasis.hourly);
      expect(ChargeBasis.tryParse('Per Hour'), ChargeBasis.hourly);

      expect(ChargeBasis.tryParse('MONTH'), ChargeBasis.monthly);
      expect(ChargeBasis.tryParse('Monthly'), ChargeBasis.monthly);
      expect(ChargeBasis.tryParse('Per Month'), ChargeBasis.monthly);

      expect(ChargeBasis.tryParse('ONE_TIME'), ChargeBasis.oneTime);
    });

    test('returns null on null, empty, or unknown basis (no monthly lock-in)', () {
      expect(ChargeBasis.tryParse(null), isNull);
      expect(ChargeBasis.tryParse(''), isNull);
      expect(ChargeBasis.tryParse('   '), isNull);
      expect(ChargeBasis.tryParse('WEEKLY'), isNull);
    });

    test('rejects decimals, zeros, negatives, malformed strings without gluing digits', () {
      expect(ChargeBasis.parsePositiveRupeeAmount(''), isNull);
      expect(ChargeBasis.parsePositiveRupeeAmount('0'), isNull);
      expect(ChargeBasis.parsePositiveRupeeAmount('-500'), isNull);
      // Previously 500.50 became 50050 via RegExp(r'\D') -> now rejected!
      expect(ChargeBasis.parsePositiveRupeeAmount('500.50'), isNull);
      expect(ChargeBasis.parsePositiveRupeeAmount('12abc'), isNull);
      expect(ChargeBasis.parsePositiveRupeeAmount('₹ 18,000'), 18000);
      expect(ChargeBasis.parsePositiveRupeeAmount('650'), 650);

      expect(
        ChargeBasis.validateAmount(
          basis: ChargeBasis.daily,
          rawAmount: '500.50',
        ),
        'Enter a whole rupee amount without decimals',
      );
      expect(
        ChargeBasis.validateAmount(
          basis: ChargeBasis.hourly,
          rawAmount: '',
        ),
        'Enter your hourly charge',
      );
      expect(
        ChargeBasis.validateAmount(
          basis: ChargeBasis.monthly,
          rawAmount: '900000',
        ),
        contains('exceeds'),
      );
    });

    test('formats amounts neutrally when basis is null and with unit when known', () {
      expect(ChargeBasis.formatAmount(amount: 0, basis: ChargeBasis.daily), 'Not specified');
      expect(ChargeBasis.formatAmount(amount: 600, basis: null), '₹600');
      expect(ChargeBasis.formatAmount(amount: 600, basis: ChargeBasis.daily), '₹600 / day');
      expect(ChargeBasis.formatAmount(amount: 150, basis: ChargeBasis.hourly), '₹150 / hr');
      expect(ChargeBasis.formatAmount(amount: 18000, basis: ChargeBasis.monthly), '₹18000 / mo');
      expect(ChargeBasis.formatAmount(amount: 800, basis: ChargeBasis.oneTime), '₹800 fixed');
    });
  });

  group('Worker profile models preserve backend period honesty', () {
    test('WorkerProfileModel & WorkProfileModel stay null for missing period, parse when provided', () {
      final liveBackendJson = <String, dynamic>{
        'id': 'w-live-1',
        'name': 'Kavitha Devi',
        'expectedSalary': 600,
      };
      final workerNoPeriod = WorkerProfileModel.fromJson(liveBackendJson);
      expect(workerNoPeriod.expectedSalary, 600);
      expect(workerNoPeriod.salaryPeriod, isNull);
      expect(workerNoPeriod.chargeBasis, isNull);

      final workNoPeriod = WorkProfileModel.fromJson(liveBackendJson);
      expect(workNoPeriod.expectedSalary, 600);
      expect(workNoPeriod.salaryPeriod, isNull);
      expect(workNoPeriod.formattedExpectedCharge, '₹600');
      expect(workNoPeriod.expectedChargeLabel, 'Expected Charge');

      final futureDailyJson = <String, dynamic>{
        'id': 'w-future-1',
        'name': 'Kavitha Devi',
        'expectedSalary': 600,
        'salaryPeriod': 'DAY',
      };
      final workerDaily = WorkerProfileModel.fromJson(futureDailyJson);
      expect(workerDaily.salaryPeriod, 'DAY');
      expect(workerDaily.chargeBasis, ChargeBasis.daily);

      final workDaily = WorkProfileModel.fromJson(futureDailyJson);
      expect(workDaily.salaryPeriod, 'DAY');
      expect(workDaily.formattedExpectedCharge, '₹600 / day');
      expect(workDaily.expectedChargeLabel, 'Expected Daily Charge');
    });
  });

  group('Booking & Job models map OpenAPI budgetPeriod dynamically', () {
    test('JobOpportunityModel resolves DAY / HOUR / MONTH / ONE_TIME / omitted cleanly', () {
      final dailyJob = JobOpportunityModel.fromJson({
        'id': 'bk-day',
        'serviceTitle': 'Cook',
        'areaName': 'Banjara Hills',
        'budgetMinMinor': 60000,
        'budgetPeriod': 'DAY',
        'engagement': 'DAILY',
        'status': 'MATCHED',
      });
      expect(dailyJob.monthlyRate, 600);
      expect(dailyJob.budgetPeriod, 'DAY');
      expect(dailyJob.formattedRate, '₹600 / day');
      expect(dailyJob.rateTitle, 'Daily Rate');

      final hourlyJob = JobOpportunityModel.fromJson({
        'id': 'bk-hr',
        'serviceTitle': 'Kitchen Cleaning',
        'areaName': 'Madhapur',
        'budgetMinMinor': 15000,
        'budgetPeriod': 'HOUR',
        'engagement': 'HOURLY',
        'status': 'MATCHED',
      });
      expect(hourlyJob.monthlyRate, 150);
      expect(hourlyJob.budgetPeriod, 'HOUR');
      expect(hourlyJob.formattedRate, '₹150 / hr');
      expect(hourlyJob.rateTitle, 'Hourly Rate');

      final monthlyJob = JobOpportunityModel.fromJson({
        'id': 'bk-mo',
        'serviceTitle': 'Full Time Nanny',
        'areaName': 'Jubilee Hills',
        'budgetMinMinor': 1800000,
        'budgetPeriod': 'MONTHLY', // alias from OpenAPI CreateBookingDto docs
        'engagement': 'FULL_TIME',
        'status': 'MATCHED',
      });
      expect(monthlyJob.monthlyRate, 18000);
      expect(monthlyJob.budgetPeriod, 'MONTH');
      expect(monthlyJob.formattedRate, '₹18000 / mo');
      expect(monthlyJob.rateTitle, 'Monthly Retainer');

      final emptyJob = JobOpportunityModel.fromJson({
        'id': 'bk-empty',
        'status': 'NEW',
      });
      expect(emptyJob.monthlyRate, 0);
      expect(emptyJob.budgetPeriod, isNull);
      expect(emptyJob.formattedRate, 'Not specified');
    });

    test('WorkBookingModel resolves DAY / HOUR / MONTH budgetPeriod cleanly', () {
      final dailyBooking = WorkBookingModel.fromJson({
        'id': 'wb-1',
        'title': 'Daily Cook',
        'area': 'Gachibowli',
        'budgetMinMinor': 70000,
        'budgetPeriod': 'DAY',
        'status': 'CONFIRMED',
      });
      expect(dailyBooking.monthlyRetainer, 700);
      expect(dailyBooking.budgetPeriod, 'DAY');
      expect(dailyBooking.formattedRate, '₹700 / day');
      expect(dailyBooking.rateLongUnit, 'per day');

      final hourlyBooking = WorkBookingModel.fromJson({
        'id': 'wb-2',
        'title': 'Hourly Dishwashing',
        'area': 'Kondapur',
        'budgetMinMinor': 20000,
        'budgetPeriod': 'HOUR',
        'status': 'UPCOMING',
      });
      expect(hourlyBooking.monthlyRetainer, 200);
      expect(hourlyBooking.formattedRate, '₹200 / hr');
      expect(hourlyBooking.rateLongUnit, 'per hour');
    });
  });

  group('Onboarding & WorkProfile state backend contract integration', () {
    test('saveAvailability submits documented expectedSalary payload only & stores canonical draft basis', () async {
      final recordedRequests = <({String method, String path, Map<String, dynamic>? body})>[];
      int serverExpectedSalary = 0;

      final mockClient = MockClient((request) async {
        final body = request.body.isNotEmpty
            ? jsonDecode(request.body) as Map<String, dynamic>
            : null;
        recordedRequests.add((
          method: request.method,
          path: request.url.path,
          body: body,
        ));
        if (request.method == 'PATCH' && request.url.path == '/api/v1/workers/me') {
          serverExpectedSalary = (body!['expectedSalary'] as num).toInt();
          return http.Response(
            jsonEncode({'id': 'w-1', 'name': 'Rani', 'expectedSalary': serverExpectedSalary}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'PATCH' &&
            request.url.path == '/api/v1/workers/me/availability') {
          return http.Response('{"success":true}', 200);
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/workers/me') {
          return http.Response(
            jsonEncode({'id': 'w-1', 'name': 'Rani', 'expectedSalary': serverExpectedSalary}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 200);
      });

      final draftStorage = _InMemoryDraftStorage();
      final repo = OnboardingRepositoryImpl(
        apiClient: ApiClient(
          tokenStorage: _InMemoryTokenStorage(),
          httpClient: mockClient,
        ),
        draftStorage: draftStorage,
      );
      final container = ProviderContainer(
        overrides: [
          draftStorageProvider.overrideWithValue(draftStorage),
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(onboardingStateProvider.notifier);

      // Submit Daily 600
      final dailyOk = await notifier.saveAvailability(
        shifts: const ['Morning'],
        days: const ['Mon', 'Tue'],
        salaryCadence: 'DAY',
        expectedSalary: 600,
        timeWindows: const [
          {'start': '06:00', 'end': '12:00'},
        ],
      );
      expect(dailyOk, isTrue);

      final profilePatch = recordedRequests.firstWhere(
        (r) => r.method == 'PATCH' && r.path == '/api/v1/workers/me',
      );
      // Strict contract check: do not invent unsupported period keys on UpdateWorkerProfileDto
      expect(profilePatch.body, equals({'expectedSalary': 600}));

      final st = container.read(onboardingStateProvider);
      expect(st.draftData['salaryPeriod'], 'DAY');
      expect(st.draftData['salaryCadence'], 'Per Day');
      expect(st.draftData['expectedSalary'], 600);
      expect(st.profile?.expectedSalary, 600);
      // Backend still omits salaryPeriod -> remains null rather than fabricated
      expect(st.profile?.salaryPeriod, isNull);

      // Update to Hourly 150
      final hourlyOk = await notifier.saveAvailability(
        shifts: const ['Evening'],
        days: const ['Wed'],
        salaryCadence: 'Hourly',
        expectedSalary: 150,
        timeWindows: const [
          {'start': '17:00', 'end': '22:00'},
        ],
      );
      expect(hourlyOk, isTrue);
      expect(container.read(onboardingStateProvider).draftData['salaryPeriod'], 'HOUR');
      expect(container.read(onboardingStateProvider).profile?.expectedSalary, 150);

      // Reject invalid basis & non-positive amount without backend request
      final beforeCount = recordedRequests.length;
      final invalidBasisOk = await notifier.saveAvailability(
        shifts: const ['Morning'],
        days: const ['Mon'],
        salaryCadence: 'INVALID',
        expectedSalary: 500,
        timeWindows: const [
          {'start': '06:00', 'end': '12:00'},
        ],
      );
      expect(invalidBasisOk, isFalse);
      expect(recordedRequests.length, beforeCount);
      expect(
        container.read(onboardingStateProvider).fieldErrors['salaryPeriod'],
        isNotNull,
      );
    });

    test('saveAvailability surfaces HTTP error without false success when backend rejects request', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'Database error saving salary'}),
          500,
          headers: {'content-type': 'application/json'},
        );
      });

      final draftStorage = _InMemoryDraftStorage();
      final repo = OnboardingRepositoryImpl(
        apiClient: ApiClient(
          tokenStorage: _InMemoryTokenStorage(),
          httpClient: mockClient,
        ),
        draftStorage: draftStorage,
      );
      final container = ProviderContainer(
        overrides: [
          draftStorageProvider.overrideWithValue(draftStorage),
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final ok = await container
          .read(onboardingStateProvider.notifier)
          .saveAvailability(
            shifts: const ['Morning'],
            days: const ['Mon'],
            salaryCadence: 'DAY',
            expectedSalary: 600,
            timeWindows: const [
              {'start': '06:00', 'end': '12:00'},
            ],
          );

      expect(ok, isFalse);
      expect(container.read(onboardingStateProvider).errorMessage, isNotEmpty);
    });

    test('WorkProfileNotifier validates positive amount, records local basis honesty, and fails cleanly', () async {
      final fakeRepo = _FakeWorkProfileRepo();
      final container = ProviderContainer(
        overrides: [workProfileRepositoryProvider.overrideWithValue(fakeRepo)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(workProfileStateProvider.notifier);

      // Invalid zero salary
      final badOk = await notifier.updateProfileDetails(
        experienceYears: 2,
        languages: const ['en'],
        expectedSalary: 0,
        salaryPeriod: 'DAY',
      );
      expect(badOk, isFalse);
      expect(fakeRepo.lastUpdatedExpectedSalary, isNull);

      // Valid Daily save
      final ok = await notifier.updateProfileDetails(
        experienceYears: 2,
        languages: const ['en'],
        expectedSalary: 700,
        salaryPeriod: 'DAY',
      );
      expect(ok, isTrue);
      expect(fakeRepo.lastUpdatedExpectedSalary, 700);
      final stateAfterSave = container.read(workProfileStateProvider);
      expect(stateAfterSave.profile.expectedSalary, 700);
      expect(stateAfterSave.resolvedChargeBasis, ChargeBasis.daily);
      expect(stateAfterSave.isChargeBasisPersistedOnBackend, isFalse);
      expect(
        stateAfterSave.successMessage,
        contains('backend profile schema does not yet store charge period'),
      );

      // Failed update keeps state intact & exposes error
      fakeRepo.failUpdate = true;
      final failOk = await notifier.updateProfileDetails(
        experienceYears: 3,
        languages: const ['en'],
        expectedSalary: 900,
        salaryPeriod: 'MONTH',
      );
      expect(failOk, isFalse);
      final stateAfterFail = container.read(workProfileStateProvider);
      expect(stateAfterFail.profile.expectedSalary, 700);
      expect(stateAfterFail.errorMessage, contains('Failed to update profile details'));
    });
  });
}
