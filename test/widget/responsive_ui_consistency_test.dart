import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/app.dart';
import 'package:sevanest_worker_app/app/verification_route_guard.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/register_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/profile_tab_screen.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/worker_home_screen.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/domain/repositories/jobs_repository.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/interview_schedule_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/job_requirement_summary_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/onboarding_wizard_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/personal_details_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step1_profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step2_kyc_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step3_address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step4_reference_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step5_roles_languages_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step6_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_experience_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/account_deletion_screen.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/active_sessions_screen.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';

class _TestTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'test-access';

  @override
  Future<String?> getRefreshToken() async => 'test-refresh';

  @override
  Future<String?> getWorkerId() async => 'worker-1';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class _TestDraftStorage implements LocalDraftStorage {
  Map<String, dynamic> _draft = {};

  @override
  Future<void> clearOnboardingDraft() async => _draft.clear();

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async =>
      _draft.isEmpty ? null : Map<String, dynamic>.from(_draft);

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<bool> isFirstLaunchCompleted() async => true;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    _draft = Map<String, dynamic>.from(draft);
  }

  @override
  Future<void> setFirstLaunchCompleted() async {}

  @override
  Future<void> setPreferredLanguage(String lang) async {}
}

class _TestAuthRepository implements AuthRepository {
  @override
  Future<void> cancelAccountDeletion() async {}

  @override
  Future<DeletionRequestModel?> getAccountDeletionStatus() async => null;

  @override
  Future<List<UserSessionModel>> listSessions() async => const [
    UserSessionModel(
      id: 's1',
      deviceName: 'Samsung Galaxy S24 Ultra (Android 15 Enterprise)',
      createdAt: '2026-10-01T10:00:00Z',
      lastUsedAt: '2026-11-10T08:30:00Z',
      expiresAt: '2026-12-01T10:00:00Z',
      current: true,
    ),
    UserSessionModel(
      id: 's2',
      deviceName: 'Vivo V2058 Secondary Device',
      createdAt: '2026-09-15T10:00:00Z',
      lastUsedAt: '2026-11-01T12:15:00Z',
      expiresAt: '2026-12-01T10:00:00Z',
      current: false,
    ),
  ];

  @override
  Future<void> logout() async {}

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {}

  @override
  Future<DeletionRequestModel> requestAccountDeletion({String? reason}) async =>
      const DeletionRequestModel(
        id: 'd1',
        userId: 'w1',
        status: 'REQUESTED',
        requestedAt: '2026-11-10',
      );

  @override
  Future<void> requestOtp({required String mobile}) async {}

  @override
  Future<AuthSession?> restoreSession() async => const AuthSession(
    accessToken: 'test-access',
    refreshToken: 'test-refresh',
    workerId: 'worker-1',
    mobile: '9876543210',
  );

  @override
  Future<void> revokeSession(String sessionId) async {}

  @override
  Future<void> unbindDeviceToken() async {}

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async => const AuthSession(
    accessToken: 'test-access',
    refreshToken: 'test-refresh',
    workerId: 'worker-1',
    mobile: '9876543210',
  );
}

class _TestOnboardingRepository implements OnboardingRepository {
  _TestOnboardingRepository(this.draftStorage);

  final LocalDraftStorage draftStorage;

  @override
  Future<void> clearDraft() => draftStorage.clearOnboardingDraft();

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
  Future<Map<String, dynamic>?> getDraft() => draftStorage.getOnboardingDraft();

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async => null;

  @override
  Future<WorkerProfileModel?> getProfile() async => const WorkerProfileModel(
    id: 'worker-1',
    name: 'Lakshmi Parvathi Devi',
    onboardingStatus: 'SUBMITTED',
    dateOfBirth: '1992-05-14',
    gender: 'FEMALE',
  );

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => const [];

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      const [
        {'id': 'area-1', 'name': 'Jubilee Hills'},
        {'id': 'area-2', 'name': 'Banjara Hills'},
      ];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [
    {'id': 'cat-1', 'name': 'Cook & Kitchen Helper'},
    {'id': 'cat-2', 'name': 'Housekeeping'},
  ];

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(
    String categoryId,
  ) async => null;

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'IN_PROGRESS',
        applicationReference: 'SN-APP-2026-009841',
        applicationStatus: 'ACTION_REQUIRED',
        checks: [
          CheckViewModel(
            checkType: 'IDENTITY',
            status: 'APPROVED',
            required: true,
          ),
          CheckViewModel(
            checkType: 'ADDRESS',
            status: 'ACTION_REQUIRED',
            required: true,
            remarks: 'Upload clearer address document.',
          ),
        ],
      );

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async => throw UnimplementedError();

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async => throw UnimplementedError();

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async => null;

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) =>
      draftStorage.saveOnboardingDraft(draft);

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => const WorkerProfileModel(
    id: 'worker-1',
    name: 'Lakshmi Parvathi',
    onboardingStatus: 'DRAFT',
  );

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {}

  @override
  Future<void> submitProfileForVerification([
    Map<String, dynamic>? data,
  ]) async {}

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
  }) async {}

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

class _TestJobsRepository implements JobsRepository {
  static const sampleJobs = <JobOpportunityModel>[
    JobOpportunityModel(
      id: 'job_01',
      bookingNumber: 'BK-2026-0912',
      serviceTitle: 'Morning Household Cook & Kitchen Helper',
      serviceCategory: 'COOKING',
      customerName: 'Sunita Ramamurthy (Villa 14)',
      areaName: 'Jubilee Hills Road 45',
      city: 'Hyderabad',
      monthlyRate: 12500,
      engagementType: 'PART_TIME',
      timings: '07:00 AM - 10:30 AM',
      status: 'INTERVIEW_SET',
      requirementNote: 'Vegetarian home cooking with kitchen upkeep.',
      interviewDate: 'Tomorrow, Oct 24, 2026',
      interviewTime: '10:00 AM',
      interviewLocation: 'Villa 14, Road 45, Jubilee Hills, Hyderabad',
    ),
    JobOpportunityModel(
      id: 'job_02',
      bookingNumber: 'BK-2026-0918',
      serviceTitle: 'Full-Time Elderly Companion & Care Support',
      serviceCategory: 'ELDER_CARE',
      customerName: 'Raghavendra Rao',
      areaName: 'Madhapur',
      city: 'Hyderabad',
      monthlyRate: 18500,
      engagementType: 'FULL_TIME',
      timings: '08:00 AM - 06:00 PM',
      status: 'NEW',
      requirementNote: 'Daytime support and meal reminders.',
    ),
  ];

  @override
  Future<JobOpportunityModel> acceptJob(String jobId) async => sampleJobs.first;

  @override
  Future<void> declineJob(String jobId, {String? reason}) async {}

  @override
  Future<JobOpportunityModel?> getJobDetails(String jobId) async =>
      sampleJobs.first;

  @override
  Future<List<JobOpportunityModel>> getOpportunities() async => sampleJobs;
}

class _TestWorkProfileRepository implements WorkProfileRepository {
  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => const [
    {'id': 'a1', 'name': 'Jubilee Hills'},
    {'id': 'a2', 'name': 'Banjara Hills'},
    {'id': 'a3', 'name': 'Madhapur'},
  ];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [
    {'id': 'c1', 'name': 'Cook & Kitchen Helper'},
    {'id': 'c2', 'name': 'Housekeeping'},
    {'id': 'c3', 'name': 'Elder Companion'},
  ];

  @override
  Future<WorkProfileModel> getWorkProfile() async => const WorkProfileModel(
    name: 'Lakshmi Parvathi',
    categoryIds: ['c1', 'c3'],
    categoryNames: ['Cook & Kitchen Helper', 'Elder Companion'],
    experienceYears: 5,
    languages: ['Telugu', 'Hindi', 'English'],
    areaIds: ['a1', 'a2'],
    areaNames: ['Jubilee Hills', 'Banjara Hills'],
    expectedSalary: 16500,
    timeWindows: [
      {'start': '07:00 AM', 'end': '05:00 PM'},
    ],
    engagementPreference: 'FULL_TIME',
  );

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
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}
}

Future<void> _pumpAcrossDevice({
  required WidgetTester tester,
  required Widget child,
  required Size size,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final capturedErrors = <FlutterErrorDetails>[];
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    capturedErrors.add(details);
  };

  final tokenStorage = _TestTokenStorage();
  final draftStorage = _TestDraftStorage();

  try {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(tokenStorage),
          draftStorageProvider.overrideWithValue(draftStorage),
          authRepositoryProvider.overrideWithValue(_TestAuthRepository()),
          onboardingRepositoryProvider.overrideWithValue(
            _TestOnboardingRepository(draftStorage),
          ),
          jobsRepositoryProvider.overrideWithValue(_TestJobsRepository()),
          workProfileRepositoryProvider.overrideWithValue(
            _TestWorkProfileRepository(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: widget!,
          ),
          home: child,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  } finally {
    FlutterError.onError = originalOnError;
  }

  expect(tester.takeException(), isNull);
  expect(
    capturedErrors,
    isEmpty,
    reason:
        'Unexpected Flutter/layout error at ${size.width}x${size.height} '
        'scale=$textScale:\n'
        '${capturedErrors.map((e) => e.exceptionAsString()).join('\n')}',
  );
}

void main() {
  const deviceProfiles = <(String, Size, double)>[
    ('Compact 320dp 1.0x', Size(320, 568), 1.0),
    ('Compact 320dp 1.5x', Size(320, 568), 1.5),
    ('Compact 320dp 1.8x', Size(320, 568), 1.8),
    ('Narrow 340dp 1.3x', Size(340, 844), 1.3),
    ('Standard 360dp 1.0x', Size(360, 800), 1.0),
    ('Large 430dp 1.5x', Size(430, 932), 1.5),
    ('Tablet 800dp 1.0x', Size(800, 1024), 1.0),
  ];

  group('Theme & Typography Configuration', () {
    testWidgets('SevaNestWorkerApp configures AppTheme.light with Inter font', (
      tester,
    ) async {
      await tester.pumpWidget(const SevaNestWorkerApp());
      await tester.pump();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.theme?.textTheme.bodyMedium?.fontFamily, 'Inter');
      expect(
        materialApp.theme?.textTheme.displayLarge?.fontFamily,
        'Source Serif 4',
      );
      expect(materialApp.theme?.visualDensity, VisualDensity.standard);
      expect(materialApp.theme?.inputDecorationTheme.filled, isTrue);
    });
  });

  group('Multi-Device & Accessibility Text-Scale Zero-Overflow Audit', () {
    final screenBuilders = <String, Widget Function()>{
      'LoginScreen': () => const LoginScreen(),
      'RegisterScreen': () => const RegisterScreen(),
      'OtpVerificationScreen': () =>
          const OtpVerificationScreen(mobileNumber: '9876543210'),
      'ProfilePhotoScreen': () => const ProfilePhotoScreen(),
      'PersonalDetailsScreen': () => const PersonalDetailsScreen(),
      'AddressScreen': () => const AddressScreen(),
      'WorkExperienceScreen': () => const WorkExperienceScreen(),
      'OnboardingWizardScreen': () => const OnboardingWizardScreen(),
      'Step1ProfilePhoto': () =>
          Scaffold(body: OnboardingStep1ProfilePhotoScreen(onNext: () {})),
      'Step2Kyc': () => Scaffold(
        body: OnboardingStep2KycScreen(onNext: () {}, onBack: () {}),
      ),
      'Step3Address': () => Scaffold(
        body: OnboardingStep3AddressScreen(onNext: () {}, onBack: () {}),
      ),
      'Step4Reference': () => Scaffold(
        body: OnboardingStep4ReferenceScreen(onNext: () {}, onBack: () {}),
      ),
      'Step5RolesLanguages': () => Scaffold(
        body: OnboardingStep5RolesLanguagesScreen(onNext: () {}, onBack: () {}),
      ),
      'Step6Preferences': () => Scaffold(
        body: OnboardingStep6PreferencesScreen(onSubmit: () {}, onBack: () {}),
      ),
      'VerificationStatusScreen': () => const VerificationStatusScreen(),
      'DocumentsVerificationScreen': () => const DocumentsVerificationScreen(),
      'ResubmitDocumentScreen': () => const ResubmitDocumentScreen(
        checkType: 'ADDRESS',
        checkTitle: 'Address Proof',
        reviewerRemarks: 'Please upload a clearer scan showing full pincode.',
      ),
      'JobsOpportunityListScreen': () => const JobsOpportunityListScreen(),
      'JobRequirementSummaryScreen': () => JobRequirementSummaryScreen(
        job: _TestJobsRepository.sampleJobs.first,
      ),
      'InterviewScheduleScreen': () =>
          InterviewScheduleScreen(job: _TestJobsRepository.sampleJobs.first),
      'WorkerHomeScreen': () => const WorkerHomeScreen(),
      'ProfileTabScreen': () => const ProfileTabScreen(),
      'WorkProfileScreen': () => const WorkProfileScreen(),
      'AccountDeletionScreen': () => const AccountDeletionScreen(),
      'ActiveSessionsScreen': () => const ActiveSessionsScreen(),
      'VerificationRouteGuard': () => const VerificationRouteGuard(
        featureName: 'Job Opportunities',
        child: SizedBox.shrink(),
      ),
    };

    for (final entry in screenBuilders.entries) {
      for (final profile in deviceProfiles) {
        testWidgets('${entry.key} has zero overflow on ${profile.$1}', (
          tester,
        ) async {
          await _pumpAcrossDevice(
            tester: tester,
            child: entry.value(),
            size: profile.$2,
            textScale: profile.$3,
          );
          expect(find.byType(Scaffold), findsWidgets);
        });
      }
    }

    testWidgets(
      'PersonalDetailsScreen DOB bottom sheet fits compact screen cleanly',
      (tester) async {
        await _pumpAcrossDevice(
          tester: tester,
          child: const PersonalDetailsScreen(),
          size: const Size(320, 568),
          textScale: 1.5,
        );

        await tester.ensureVisible(find.text('Select your date of birth'));
        await tester.tap(find.text('Select your date of birth'));
        await tester.pumpAndSettle();

        expect(find.text('Done'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ProfileTabScreen logout confirmation dialog opens cleanly on compact scaled device',
      (tester) async {
        await _pumpAcrossDevice(
          tester: tester,
          child: const ProfileTabScreen(),
          size: const Size(320, 568),
          textScale: 1.5,
        );

        await tester.ensureVisible(find.text('Logout from SevaNest'));
        await tester.tap(find.text('Logout from SevaNest'));
        await tester.pumpAndSettle();

        expect(find.text('Logout Confirmation'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
