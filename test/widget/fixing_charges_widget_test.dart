import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/confirmed_booking_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/my_work_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/domain/repositories/jobs_repository.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/booking_decision_result_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/job_requirement_summary_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/availability_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step6_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';

class _TestDraftStorage implements LocalDraftStorage {
  Map<String, dynamic>? draft;
  String? language;
  bool firstLaunch = false;

  @override
  Future<void> clearOnboardingDraft() async => draft = null;

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => draft;

  @override
  Future<String?> getPreferredLanguage() async => language;

  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunch;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> value) async {
    draft = Map<String, dynamic>.from(value);
  }

  @override
  Future<void> setFirstLaunchCompleted() async => firstLaunch = true;

  @override
  Future<void> setPreferredLanguage(String lang) async => language = lang;
}

class _TestOnboardingRepo implements OnboardingRepository {
  final _TestDraftStorage? draftStorage;
  WorkerProfileModel? profile;
  Map<String, dynamic>? lastUpdatedProfileStep;
  Map<String, dynamic>? pricingGuidanceResponse;
  bool failSave = false;

  _TestOnboardingRepo({this.draftStorage});

  @override
  Future<void> clearDraft() async => draftStorage?.clearOnboardingDraft();

  @override
  Future<void> confirmDocumentUpload(String documentId) async {}

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {}

  @override
  Future<Map<String, dynamic>?> getDraft() async =>
      draftStorage?.getOnboardingDraft();

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async =>
      pricingGuidanceResponse;

  @override
  Future<WorkerProfileModel?> getProfile() async => profile;

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => const [];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      const [
        {'id': 'area-1', 'name': 'Kukatpally'},
        {'id': 'area-2', 'name': 'Madhapur'},
      ];

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async =>
      null;

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [];

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(
    String categoryId,
  ) async =>
      null;

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'IN_PROGRESS',
        applicationStatus: 'DRAFT',
      );

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async =>
      const DocumentUploadInstructionModel(
        documentId: 'doc-1',
        checkType: 'IDENTITY',
        uploadUrl: 'https://example.com',
        httpMethod: 'PUT',
        contentType: 'image/jpeg',
        maxBytes: 1000000,
      );

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async =>
      const DocumentUploadInstructionModel(
        documentId: 'photo-1',
        checkType: 'PHOTO',
        uploadUrl: 'https://example.com',
        httpMethod: 'PUT',
        contentType: 'image/jpeg',
        maxBytes: 1000000,
      );

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async =>
      null;

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {
    await draftStorage?.saveOnboardingDraft(draft);
  }

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async =>
      const WorkerProfileModel(name: 'Worker');

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {}

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {}

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {
    if (failSave) {
      throw const ServerFailure(message: 'Failed to save charge settings');
    }
    lastUpdatedProfileStep = Map<String, dynamic>.from(stepData);
    final salary = stepData['expectedSalary'];
    if (salary != null) {
      profile = (profile ?? const WorkerProfileModel(name: 'Worker')).copyWith(
        expectedSalary: salary,
      );
    }
  }

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {}
}

class _TestWorkProfileRepo implements WorkProfileRepository {
  WorkProfileModel profile;
  int? updatedExpectedSalary;

  _TestWorkProfileRepo({required this.profile});

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => const [
        {'id': 'area-1', 'name': 'Madhapur'},
      ];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [
        {'id': 'cat-1', 'name': 'Cook'},
      ];

  @override
  Future<WorkProfileModel> getWorkProfile() async => profile;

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
    updatedExpectedSalary = expectedSalary;
    profile = profile.copyWith(
      experienceYears: experienceYears,
      languages: languages,
      expectedSalary: expectedSalary,
    );
  }

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}
}

class _TestJobsRepo implements JobsRepository {
  final List<JobOpportunityModel> jobs;
  _TestJobsRepo(this.jobs);

  @override
  Future<JobOpportunityModel> acceptJob(String jobId) async => jobs.first;

  @override
  Future<void> declineJob(String jobId, {String? reason}) async {}

  @override
  Future<JobOpportunityModel?> getJobDetails(String jobId) async =>
      jobs.firstWhere((j) => j.id == jobId);

  @override
  Future<List<JobOpportunityModel>> getOpportunities() async => jobs;
}

class _TestBookingsRepo implements WorkBookingRepository {
  final List<WorkBookingModel> bookings;
  _TestBookingsRepo(this.bookings);

  @override
  Future<WorkBookingModel> cancelBooking(
    String bookingId, {
    required String reason,
  }) async =>
      bookings.first;

  @override
  Future<bool> checkIn(String bookingId) async => true;

  @override
  Future<bool> checkOut(String bookingId) async => true;

  @override
  void clearCache() {}

  @override
  Future<WorkBookingModel> completeBooking(String bookingId) async =>
      bookings.first;

  @override
  Future<WorkBookingModel?> getBookingById(String id) async => bookings.first;

  @override
  Future<List<WorkBookingModel>> getBookings() async => bookings;

  @override
  Future<WorkBookingModel> proposeSlot(
    String bookingId, {
    required String proposedAt,
    String? note,
  }) async =>
      bookings.first;
}

void main() {
  group('AvailabilityScreen charge basis & validation widget tests', () {
    testWidgets(
      'requires explicit basis selection, clears stale amount when switching bases, and submits Daily charge',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final draftStorage = _TestDraftStorage();
        final repo = _TestOnboardingRepo(draftStorage: draftStorage);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              draftStorageProvider.overrideWithValue(draftStorage),
              onboardingRepositoryProvider.overrideWithValue(repo),
            ],
            child: MaterialApp(
              routes: {
                '/': (_) => const AvailabilityScreen(),
                RouteNames.kycUpload: (_) =>
                    const Scaffold(body: Text('KYC Upload Target')),
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // All 3 bases displayed; none forced to Monthly
        expect(find.text('Daily'), findsOneWidget);
        expect(find.text('Hourly'), findsOneWidget);
        expect(find.text('Monthly'), findsOneWidget);

        // Select Morning shift and submit without basis/amount -> validation blocks
        await tester.tap(find.text('Morning'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please select Daily, Hourly, or Monthly basis'),
          findsOneWidget,
        );
        expect(find.text('Enter your expected charge'), findsOneWidget);
        expect(find.text('KYC Upload Target'), findsNothing);

        // Pick Monthly, type 18000
        await tester.tap(find.text('Monthly'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '18000');
        await tester.pumpAndSettle();
        expect(find.text('18000'), findsOneWidget);

        // Switch to Daily -> stale 18000 must clear, NOT leak into Daily
        await tester.tap(find.text('Daily'));
        await tester.pumpAndSettle();
        expect(find.text('18000'), findsNothing);

        // Type Daily amount 650
        await tester.enterText(find.byType(TextField), '650');
        await tester.pumpAndSettle();

        // Switch back to Monthly -> restores Monthly 18000 cleanly
        await tester.tap(find.text('Monthly'));
        await tester.pumpAndSettle();
        expect(find.text('18000'), findsOneWidget);

        // Switch back to Daily -> restores Daily 650 and submits
        await tester.tap(find.text('Daily'));
        await tester.pumpAndSettle();
        expect(find.text('650'), findsOneWidget);

        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(repo.lastUpdatedProfileStep, equals({'expectedSalary': 650}));
        expect(draftStorage.draft?['salaryPeriod'], 'DAY');
        expect(draftStorage.draft?['expectedSalary'], 650);
        expect(find.text('KYC Upload Target'), findsOneWidget);
      },
    );

    testWidgets(
      'reopens AvailabilityScreen with saved Daily basis & amount hydrated',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final draftStorage = _TestDraftStorage()
          ..draft = {
            'shifts': ['Evening'],
            'days': ['Mon', 'Wed'],
            'salaryPeriod': 'HOUR',
            'salaryCadence': 'Per Hour',
            'expectedSalary': 225,
          };
        final repo = _TestOnboardingRepo(draftStorage: draftStorage);

        final container = ProviderContainer(
          overrides: [
            draftStorageProvider.overrideWithValue(draftStorage),
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        await container.read(onboardingStateProvider.notifier).loadInitialProgress();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: AvailabilityScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('225'), findsOneWidget);
        expect(find.text('/ hr'), findsOneWidget);
      },
    );

    testWidgets(
      'keeps worker on AvailabilityScreen and shows error on failed backend save',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final draftStorage = _TestDraftStorage();
        final repo = _TestOnboardingRepo()..failSave = true;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              draftStorageProvider.overrideWithValue(draftStorage),
              onboardingRepositoryProvider.overrideWithValue(repo),
            ],
            child: MaterialApp(
              routes: {
                '/': (_) => const AvailabilityScreen(),
                RouteNames.kycUpload: (_) =>
                    const Scaffold(body: Text('KYC Upload Target')),
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Morning'));
        await tester.tap(find.text('Hourly'));
        await tester.enterText(find.byType(TextField), '180');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('KYC Upload Target'), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
      },
    );
  });

  group('OnboardingStep6PreferencesScreen live guidance & basis tests', () {
    testWidgets(
      'displays Hourly pricing guidance unit and Daily/Hourly/Monthly options',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final draftStorage = _TestDraftStorage();
        final repo = _TestOnboardingRepo()
          ..pricingGuidanceResponse = {
            'minMinor': 15000,
            'maxMinor': 30000,
            'period': 'HOUR',
            'basis': 'City Hourly Index',
          };

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              draftStorageProvider.overrideWithValue(draftStorage),
              onboardingRepositoryProvider.overrideWithValue(repo),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: OnboardingStep6PreferencesScreen(onSubmit: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Daily'), findsOneWidget);
        expect(find.text('Hourly'), findsOneWidget);
        expect(find.text('Monthly'), findsOneWidget);
        expect(
          find.text('Live market guide: ₹150 – ₹300 / hr (City Hourly Index)'),
          findsOneWidget,
        );
      },
    );
  });

  group('WorkProfileScreen charge display & update flow tests', () {
    testWidgets(
      'does not show dummy 18000 Monthly fallback when salary is 0 and updates Hourly cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _TestWorkProfileRepo(
          profile: const WorkProfileModel(
            id: 'w-1',
            name: 'Meena Kumari',
            categoryIds: ['cat-1'],
            categoryNames: ['Cook'],
            areaIds: ['area-1'],
            areaNames: ['Madhapur'],
            languages: ['Hindi'],
            expectedSalary: 0,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [workProfileRepositoryProvider.overrideWithValue(repo)],
            child: const MaterialApp(home: WorkProfileScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Not specified'), findsOneWidget);
        expect(find.textContaining('18,000'), findsNothing);
        expect(find.text('Expected Monthly Salary'), findsNothing);

        // Tap Edit on Languages & Fixing Charge card
        await tester.tap(find.text('Edit').at(1));
        await tester.pumpAndSettle();

        // Select Hourly & enter 220
        await tester.tap(find.text('Hourly'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), '220');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Details'));
        await tester.pumpAndSettle();

        expect(repo.updatedExpectedSalary, 220);
        expect(find.text('Expected Hourly Charge'), findsOneWidget);
        expect(find.text('₹220 / hr'), findsOneWidget);
      },
    );
  });

  group('Booking & Job charge basis display tests', () {
    const dailyJob = JobOpportunityModel(
      id: 'job-day',
      bookingNumber: 'BK-DAY-1',
      serviceTitle: 'Daily Cook',
      serviceCategory: 'COOKING',
      customerName: 'A. Nair',
      areaName: 'Banjara Hills',
      city: 'Hyderabad',
      monthlyRate: 600,
      budgetPeriod: 'DAY',
      engagementType: 'DAILY',
      timings: '08:00 - 11:00',
      status: 'MATCHED',
    );

    const dailyBooking = WorkBookingModel(
      id: 'wb-day',
      referenceId: '#BK-DAY-1',
      title: 'Daily Cook',
      customerName: 'A. Nair',
      area: 'Banjara Hills',
      scheduleTime: '08:00 AM - 11:00 AM',
      dateDescription: 'Daily Shift',
      monthlyRetainer: 600,
      budgetPeriod: 'DAY',
      status: 'CONFIRMED',
    );

    const hourlyBooking = WorkBookingModel(
      id: 'wb-hr',
      referenceId: '#BK-HR-2',
      title: 'Hourly Kitchen Helper',
      customerName: 'S. Rao',
      area: 'Madhapur',
      scheduleTime: '04:00 PM - 06:00 PM',
      dateDescription: 'Hourly Shift',
      monthlyRetainer: 150,
      budgetPeriod: 'HOUR',
      status: 'UPCOMING',
    );

    testWidgets(
      'JobRequirementSummaryScreen and BookingDecisionResultScreen display Daily rate dynamically',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              jobsRepositoryProvider.overrideWithValue(
                _TestJobsRepo(const [dailyJob]),
              ),
            ],
            child: const MaterialApp(
              home: JobRequirementSummaryScreen(job: dailyJob),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Daily Rate'), findsOneWidget);
        expect(find.text('₹600 / day'), findsOneWidget);
        expect(find.text('Monthly Retainer'), findsNothing);
        expect(find.textContaining('/ mo'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: BookingDecisionResultScreen(
                job: dailyJob,
                resultType: DecisionResultType.approved,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('₹600', findRichText: true), findsWidgets);
        expect(find.textContaining('/ day', findRichText: true), findsWidgets);
        expect(find.textContaining('/mo', findRichText: true), findsNothing);
      },
    );

    testWidgets(
      'ConfirmedBookingScreen and MyWorkScreen render Daily & Hourly periods dynamically',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: ConfirmedBookingScreen(booking: dailyBooking),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('₹600'), findsOneWidget);
        expect(find.text('per day'), findsOneWidget);
        expect(find.text('per month'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              workBookingRepositoryProvider.overrideWithValue(
                _TestBookingsRepo(const [dailyBooking, hourlyBooking]),
              ),
            ],
            child: const MaterialApp(home: MyWorkScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('₹600 / day'), findsOneWidget);
        expect(find.text('₹150 / hr'), findsOneWidget);
        expect(find.text('Offer breakdown'), findsOneWidget);
        expect(find.text('2 mixed plans'), findsOneWidget);
        expect(find.text('Monthly offer total'), findsNothing);
      },
    );

    testWidgets(
      'JobsOpportunityListScreen displays Hourly and Daily rate suffixes instead of / mo',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        const hourlyJob = JobOpportunityModel(
          id: 'job-hr',
          bookingNumber: 'BK-HR-1',
          serviceTitle: 'Hourly Dishwashing',
          serviceCategory: 'CLEANING',
          customerName: 'P. Verma',
          areaName: 'Kondapur',
          city: 'Hyderabad',
          monthlyRate: 150,
          budgetPeriod: 'HOUR',
          engagementType: 'HOURLY',
          timings: '09:00 - 11:00',
          status: 'MATCHED',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              jobsRepositoryProvider.overrideWithValue(_TestJobsRepo(const [hourlyJob])),
            ],
            child: const MaterialApp(home: JobsOpportunityListScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('₹150', findRichText: true), findsWidgets);
        expect(find.textContaining('/ hr', findRichText: true), findsWidgets);
        expect(find.textContaining('/ mo', findRichText: true), findsNothing);
      },
    );
  });
}
