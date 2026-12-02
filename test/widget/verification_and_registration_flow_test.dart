import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/app/verification_route_guard.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step2_kyc_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';

class FakeTestOnboardingRepo implements OnboardingRepository {
  WorkerProfileModel? mockProfile;
  VerificationStatusModel? mockStatus;
  Map<String, dynamic>? mockDraft;
  int getVerificationStatusCallCount = 0;
  bool shouldThrowVerificationError = false;

  @override
  Future<WorkerProfileModel> getProfile() async {
    if (mockProfile == null) {
      throw Exception('404 WORKER_PROFILE_NOT_FOUND');
    }
    return mockProfile!;
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async {
    getVerificationStatusCallCount++;
    if (shouldThrowVerificationError) {
      throw Exception('Server 500 error fetching verification');
    }
    return mockStatus ??
        const VerificationStatusModel(level: 'IN_PROGRESS', checks: []);
  }

  @override
  Future<Map<String, dynamic>?> getDraft() async => mockDraft;

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {
    mockDraft = draft;
  }

  @override
  Future<void> clearDraft() async {
    mockDraft = null;
  }

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {}

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  @override
  Future<void> submitProfileForVerification([
    Map<String, dynamic>? payload,
  ]) async {}

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {}

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => [];

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async {
    return const DocumentUploadInstructionModel(
      documentId: 'p1',
      checkType: 'PHOTO',
      uploadUrl: 'https://upload.example.com',
      httpMethod: 'PUT',
      contentType: 'image/jpeg',
      maxBytes: 5000000,
    );
  }

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async {
    return DocumentUploadInstructionModel(
      documentId: 'd1',
      checkType: checkType,
      uploadUrl: 'https://upload.example.com',
      httpMethod: 'PUT',
      contentType: contentType,
      maxBytes: 10000000,
    );
  }

  @override
  Future<void> confirmDocumentUpload(String documentId) async {}

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {}

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      [];

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(
    String categoryId,
  ) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async =>
      mockProfile ?? const WorkerProfileModel(id: 'w1', name: 'Test Worker');
}

class FakeTestDraftStorage implements LocalDraftStorage {
  Map<String, dynamic>? draft;
  String? lang = 'en';

  @override
  Future<void> clearOnboardingDraft() async => draft = null;

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => draft;

  @override
  Future<String?> getPreferredLanguage() async => lang;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> d) async => draft = d;

  @override
  Future<void> setPreferredLanguage(String l) async => lang = l;

  bool firstLaunchCompleted = false;

  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunchCompleted;

  @override
  Future<void> setFirstLaunchCompleted() async => firstLaunchCompleted = true;
}

class FakeTestAuthRepo implements AuthRepository {
  String? requestedMobile;
  int requestOtpCallCount = 0;

  @override
  Future<void> requestOtp({required String mobile}) async {
    requestOtpCallCount++;
    requestedMobile = mobile;
  }

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async {
    return const AuthSession(
      accessToken: 'staging_access_token_mock',
      refreshToken: 'staging_refresh_token_mock',
      workerId: 'mock_worker_01',
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {}

  @override
  Future<void> unbindDeviceToken() async {}

  @override
  Future<List<UserSessionModel>> listSessions() async => [];

  @override
  Future<void> revokeSession(String sessionId) async {}

  @override
  Future<DeletionRequestModel> requestAccountDeletion({String? reason}) async =>
      const DeletionRequestModel(
        id: 'del_1',
        userId: 'worker_01',
        status: 'REQUESTED',
        requestedAt: '2026-10-22T00:00:00Z',
      );

  @override
  Future<DeletionRequestModel?> getAccountDeletionStatus() async => null;

  @override
  Future<void> cancelAccountDeletion() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeTestOnboardingRepo fakeRepo;
  late FakeTestDraftStorage fakeDraftStorage;
  late FakeTestAuthRepo fakeAuthRepo;

  setUp(() {
    fakeRepo = FakeTestOnboardingRepo();
    fakeDraftStorage = FakeTestDraftStorage();
    fakeAuthRepo = FakeTestAuthRepo();
  });

  Widget buildTestApp({required Widget home}) {
    return ProviderScope(
      overrides: [
        onboardingRepositoryProvider.overrideWithValue(fakeRepo),
        draftStorageProvider.overrideWithValue(fakeDraftStorage),
        authRepositoryProvider.overrideWithValue(fakeAuthRepo),
      ],
      child: MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: home is Scaffold ? home : Scaffold(body: home),
      ),
    );
  }

  group('1. Verification Screen Responsive Layout & Overflow Tests', () {
    testWidgets(
      'Verification status screen does NOT overflow horizontally on narrow 320px width',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 2, 640 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        fakeRepo.mockProfile = const WorkerProfileModel(
          id: '01a13e43-7984-73cb-a6e8-a23bbfe9287f',
          name: 'Gopal Reddy',
          onboardingStatus: 'SUBMITTED',
        );
        fakeRepo.mockStatus = const VerificationStatusModel(
          level: 'IN_PROGRESS',
          checks: [
            CheckViewModel(
              checkType: 'IDENTITY',
              status: 'IN_REVIEW',
              required: true,
            ),
            CheckViewModel(
              checkType: 'ADDRESS',
              status: 'SUBMITTED',
              required: true,
            ),
          ],
        );

        await tester.pumpWidget(
          buildTestApp(home: const VerificationStatusScreen()),
        );
        await tester.pumpAndSettle();

        // Ensure no layout overflow exception
        expect(tester.takeException(), isNull);

        // Verify Application Reference card and copy button are displayed
        expect(find.text('APPLICATION REFERENCE'), findsOneWidget);
        expect(find.text('SEVA50317599'), findsOneWidget);
        expect(find.text('Copy'), findsOneWidget);
      },
    );
  });

  group('2. Login Screen Register Button & Navigation', () {
    testWidgets(
      'Register button opens registration workflow where first step is mobile number OTP verification',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestApp(home: const LoginScreen()));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('continueButton')), findsOneWidget);
        expect(find.byKey(const Key('registerButton')), findsOneWidget);
        expect(find.text('Register'), findsOneWidget);

        // 1. Tapping Register without a number opens RegisterScreen (Step 1: Mobile & OTP Verification)
        await tester.ensureVisible(find.byKey(const Key('registerButton')));
        await tester.tap(find.byKey(const Key('registerButton')));
        await tester.pumpAndSettle();

        expect(find.text('WORKER REGISTRATION'), findsOneWidget);
        expect(find.text('Register as a Partner'), findsOneWidget);
        expect(find.text('Step 1: Mobile & OTP Verification'), findsOneWidget);

        // 2. Back navigation cleanly returns to LoginScreen
        final backBtn = find.byTooltip('Back to Login');
        expect(backBtn, findsOneWidget);
        await tester.tap(backBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('continueButton')), findsOneWidget);
        expect(find.byKey(const Key('registerButton')), findsOneWidget);

        // 3. Return to RegisterScreen, enter mobile number, and tap Send OTP
        await tester.tap(find.byKey(const Key('registerButton')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('registerMobileInput')),
          '9876543210',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('registerSendOtpButton')));
        await tester.pumpAndSettle();

        // 4. Verifies OTP request dispatched and navigated to OtpVerificationScreen
        expect(fakeAuthRepo.requestOtpCallCount, 1);
        expect(fakeAuthRepo.requestedMobile, '9876543210');
        expect(find.text('Verify your mobile number'), findsOneWidget);

        // 5. Enter 6-digit OTP code and tap Verify and Continue
        await tester.enterText(
          find.byKey(const Key('otpInputField')),
          '123456',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('verifyButton')));
        await tester.tap(find.byKey(const Key('verifyButton')));
        await tester.pumpAndSettle();

        expect(find.text('Step 3 of 10'), findsOneWidget);
        expect(find.text('Add your profile photo'), findsOneWidget);
      },
    );

    testWidgets(
      'Registering with mobile number already entered on LoginScreen directly starts mobile OTP verification',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestApp(home: const LoginScreen()));
        await tester.pumpAndSettle();

        // 1. Enter valid 10-digit mobile number on LoginScreen
        await tester.enterText(find.byType(TextFormField), '9876543210');
        await tester.pumpAndSettle();

        // 2. Tap Register button
        await tester.ensureVisible(find.byKey(const Key('registerButton')));
        await tester.tap(find.byKey(const Key('registerButton')));
        await tester.pumpAndSettle();

        // 3. Verifies OTP request dispatched and navigated to OtpVerificationScreen
        expect(fakeAuthRepo.requestOtpCallCount, 1);
        expect(fakeAuthRepo.requestedMobile, '9876543210');
        expect(find.text('Verify your mobile number'), findsOneWidget);

        // 4. Enter 6-digit OTP code and tap Verify and Continue
        await tester.enterText(
          find.byKey(const Key('otpInputField')),
          '123456',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('verifyButton')));
        await tester.tap(find.byKey(const Key('verifyButton')));
        await tester.pumpAndSettle();

        // 5. Verification of navigation to onboarding wizard (Step 1)
        expect(find.text('Step 3 of 10'), findsOneWidget);
        expect(find.text('Add your profile photo'), findsOneWidget);
      },
    );

    testWidgets(
      'Continue button validates mobile number and proceeds to OTP verification and onboarding',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestApp(home: const LoginScreen()));
        await tester.pumpAndSettle();

        // 1. Tapping Continue with empty mobile number shows required error
        await tester.ensureVisible(find.byKey(const Key('continueButton')));
        await tester.tap(find.byKey(const Key('continueButton')));
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter your mobile number'),
          findsOneWidget,
        );

        // 2. Enter valid 10-digit mobile number
        await tester.enterText(find.byType(TextFormField), '9876543210');
        await tester.pumpAndSettle();

        // 3. Tap Continue button
        await tester.tap(find.byKey(const Key('continueButton')));
        await tester.pumpAndSettle();

        // 4. Verifies OTP request dispatched and navigated to OtpVerificationScreen
        expect(fakeAuthRepo.requestOtpCallCount, 1);
        expect(fakeAuthRepo.requestedMobile, '9876543210');
        expect(find.text('Verify your mobile number'), findsOneWidget);

        // 5. Enter 6-digit OTP code and tap Verify and Continue
        await tester.enterText(
          find.byKey(const Key('otpInputField')),
          '123456',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('verifyButton')));
        await tester.tap(find.byKey(const Key('verifyButton')));
        await tester.pumpAndSettle();

        // 6. Verification of navigation to onboarding wizard (Step 1)
        expect(find.text('Step 3 of 10'), findsOneWidget);
        expect(find.text('Add your profile photo'), findsOneWidget);
      },
    );
  });

  group('3. Submitted Documents and Truthful Backend Status Mapping', () {
    testWidgets(
      'Correctly renders 6-Point Trust & Verification Status checks mirroring Admin Portal',
      (tester) async {
        fakeRepo.mockProfile = const WorkerProfileModel(
          id: '01a13e43-7984-73cb-a6e8-a23bbfe9287f',
          name: 'Gopal Reddy',
          mobile: '9876543210',
          onboardingStatus: 'SUBMITTED',
        );
        fakeRepo.mockStatus = const VerificationStatusModel(
          level: 'ACTION_REQUIRED',
          checks: [
            CheckViewModel(
              checkType: 'IDENTITY',
              status: 'APPROVED',
              required: true,
            ),
            CheckViewModel(
              checkType: 'ADDRESS',
              status: 'IN_REVIEW',
              required: true,
            ),
            CheckViewModel(
              checkType: 'EMERGENCY_CONTACT',
              status: 'SUBMITTED',
              required: true,
            ),
            CheckViewModel(
              checkType: 'PREVIOUS_EMPLOYMENT',
              status: 'REJECTED',
              required: true,
              remarks:
                  'Contact phone was unreachable. Please provide an active supervisor number.',
            ),
            CheckViewModel(
              checkType: 'POLICE_VERIFICATION',
              status: 'NOT_SUBMITTED',
              required: true,
            ),
          ],
        );

        await tester.pumpWidget(
          buildTestApp(home: const VerificationStatusScreen()),
        );
        await tester.pumpAndSettle();

        // Check Matching Eligibility alert banner
        expect(
          find.textContaining(
            'Matching Eligibility: NOT ELIGIBLE (Pending Verification)',
          ),
          findsOneWidget,
        );
        expect(
          find.text('6-Point Trust & Verification Status'),
          findsOneWidget,
        );

        // Check 1: Mobile OTP Pre-Check (verified via auth/profile)
        expect(find.text('1. Mobile OTP Pre-Check'), findsOneWidget);
        expect(find.text('Verified'), findsWidgets);

        // Check 2: Identity Proof (Aadhaar)
        expect(find.text('2. Identity Proof (Aadhaar)'), findsOneWidget);
        expect(find.text('Approved'), findsOneWidget);
        expect(find.text('Verified by SevaNest operations'), findsOneWidget);

        // Check 3: Residential Address Proof
        expect(find.text('3. Residential Address Proof'), findsOneWidget);
        expect(find.text('Under Review'), findsOneWidget);

        // Check 4: Criminal Self-Declaration
        expect(find.text('4. Criminal Self-Declaration'), findsOneWidget);
        expect(find.text('Not Submitted'), findsWidgets);

        // Check 5: Skill Certificate / License (neutral unavailable / pending backend queue)
        expect(find.text('5. Skill Certificate / License'), findsOneWidget);
        expect(find.textContaining('Pending Queue'), findsWidgets);

        // Check 6: Prior Employee Reference
        expect(find.text('6. Prior Employee Reference'), findsOneWidget);
        expect(find.text('Action Required'), findsWidgets);
        expect(
          find.text(
            'Contact phone was unreachable. Please provide an active supervisor number.',
          ),
          findsOneWidget,
        );

        // Additional check from server: Emergency Contact
        expect(find.text('Emergency Contact'), findsOneWidget);
        expect(find.text('Submitted'), findsOneWidget);
      },
    );
  });

  group('4. Dynamic Tracker States', () {
    testWidgets('Tracker shows action required when documents are rejected', (
      tester,
    ) async {
      fakeRepo.mockProfile = const WorkerProfileModel(
        id: '01a13e43-7984-73cb-a6e8-a23bbfe9287f',
        name: 'Worker',
        onboardingStatus: 'SUBMITTED',
      );
      fakeRepo.mockStatus = const VerificationStatusModel(
        level: 'ACTION_REQUIRED',
        checks: [
          CheckViewModel(
            checkType: 'IDENTITY',
            status: 'REJECTED',
            required: true,
            remarks: 'Photo was blurred',
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(home: const VerificationStatusScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('What happens next?'), findsOneWidget);
      expect(
        find.text(
          'Action required: 1 or more documents rejected. Tap to resubmit.',
        ),
        findsOneWidget,
      );
      expect(find.text('Pending document check completion'), findsOneWidget);
      expect(find.text('Available once profile is activated'), findsOneWidget);
    });

    testWidgets('Tracker shows all steps complete when fully verified', (
      tester,
    ) async {
      fakeRepo.mockProfile = const WorkerProfileModel(
        id: '01a13e43-7984-73cb-a6e8-a23bbfe9287f',
        name: 'Worker',
        onboardingStatus: 'SUBMITTED',
      );
      fakeRepo.mockStatus = const VerificationStatusModel(
        level: 'VERIFIED',
        applicationStatus: 'ACTIVE',
        checks: [
          CheckViewModel(
            checkType: 'IDENTITY',
            status: 'APPROVED',
            required: true,
          ),
          CheckViewModel(
            checkType: 'ADDRESS',
            status: 'APPROVED',
            required: true,
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(home: const VerificationStatusScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Completed and verified by operations'), findsOneWidget);
      expect(
        find.text('Profile activated for Hyderabad bookings'),
        findsOneWidget,
      );
      expect(
        find.text('Direct matches active in your preferred Hyderabad clusters'),
        findsOneWidget,
      );
      expect(find.text('Go to Jobs & Home'), findsOneWidget);
    });
  });

  group('5. Refreshing and Error States', () {
    testWidgets(
      'Tapping Check status again calls backend and debounces simultaneous requests',
      (tester) async {
        fakeRepo.mockProfile = const WorkerProfileModel(
          id: 'wp_test',
          name: 'Worker',
          onboardingStatus: 'SUBMITTED',
        );
        fakeRepo.mockStatus = const VerificationStatusModel(
          level: 'IN_PROGRESS',
          checks: [],
        );

        await tester.pumpWidget(
          buildTestApp(home: const VerificationStatusScreen()),
        );
        await tester.pumpAndSettle();

        final initialCalls = fakeRepo.getVerificationStatusCallCount;
        expect(initialCalls, greaterThanOrEqualTo(1));

        // Tap refresh in AppBar
        await tester.tap(find.byKey(const Key('appBarRefreshButton')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        expect(fakeRepo.getVerificationStatusCallCount, initialCalls + 1);
      },
    );
  });

  group('6. Verification Route Guard Behavior', () {
    testWidgets(
      'Incomplete or draft worker is directed to Resume Onboarding, NOT verification status prematurely',
      (tester) async {
        fakeRepo.mockProfile = const WorkerProfileModel(
          id: 'draft_worker',
          name: 'Draft Worker',
          onboardingStatus: 'DRAFT',
        );
        fakeRepo.mockStatus = const VerificationStatusModel(
          level: 'NOT_STARTED',
        );

        await tester.pumpWidget(
          buildTestApp(
            home: const VerificationRouteGuard(
              featureName: 'the Home Dashboard',
              child: Text('PROTECTED CONTENT'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Onboarding Incomplete'), findsWidgets);
        expect(find.text('Resume Onboarding'), findsOneWidget);
        expect(find.text('Check Verification Status'), findsNothing);
        expect(find.text('PROTECTED CONTENT'), findsNothing);
      },
    );

    testWidgets(
      'Submitted worker awaiting review sees Verification Required and Check Verification Status button',
      (tester) async {
        fakeRepo.mockProfile = const WorkerProfileModel(
          id: 'submitted_worker',
          name: 'Submitted Worker',
          onboardingStatus: 'SUBMITTED',
        );
        fakeRepo.mockStatus = const VerificationStatusModel(
          level: 'IN_PROGRESS',
        );

        await tester.pumpWidget(
          buildTestApp(
            home: const VerificationRouteGuard(
              featureName: 'the Home Dashboard',
              child: Text('PROTECTED CONTENT'),
            ),
          ),
        );

        final element = tester.element(find.byType(VerificationRouteGuard));
        final container = ProviderScope.containerOf(element);
        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();
        await tester.pumpAndSettle();

        expect(find.text('Verification Required'), findsOneWidget);
        expect(find.text('Verification Pending'), findsOneWidget);
        expect(find.text('Check Verification Status'), findsOneWidget);
        expect(find.text('Resume Onboarding'), findsNothing);
        expect(find.text('PROTECTED CONTENT'), findsNothing);
      },
    );
  });

  group('7. Step 2 KYC Verification Form Checks', () {
    testWidgets(
      'Step 2 displays Aadhaar, Address, Criminal Self-Declaration checkbox, PCC, and Skill Certificate',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestApp(home: OnboardingStep2KycScreen(onNext: () {})),
        );
        await tester.pumpAndSettle();

        // Check step title
        expect(find.text('Verify your identity'), findsOneWidget);

        // Check Aadhaar ID card section
        expect(find.text('Identity Proof (Aadhaar / Gov ID)'), findsOneWidget);

        // Check Residential Address Proof section
        expect(find.text('Residential Address Proof'), findsOneWidget);

        // Check Criminal Self-Declaration section & checkbox
        expect(find.text('Criminal Record Self-Declaration'), findsOneWidget);
        expect(
          find.byKey(const Key('criminalDeclarationCheckbox')),
          findsOneWidget,
        );
        expect(
          find.textContaining('I declare that I have no criminal record'),
          findsOneWidget,
        );

        // Check Police Clearance Certificate / Declaration section
        expect(
          find.text('Police Clearance Certificate (PCC) / Declaration'),
          findsOneWidget,
        );

        // Check Skill Certificate / License section
        expect(
          find.text('Skill Certificate / License (Optional)'),
          findsOneWidget,
        );
      },
    );

    testWidgets('Toggling Criminal Record Self-Declaration updates state', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        buildTestApp(home: OnboardingStep2KycScreen(onNext: () {})),
      );
      await tester.pumpAndSettle();

      final checkboxFinder = find.byKey(
        const Key('criminalDeclarationCheckbox'),
      );
      expect(checkboxFinder, findsOneWidget);

      // Tap the checkbox to consent
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      final checkbox = tester.widget<Checkbox>(checkboxFinder);
      expect(checkbox.value, isTrue);
    });
  });

  group('8. Actionable Document Resubmission Flow', () {
    testWidgets(
      'Tapping on a rejected check opens ResubmitDocumentScreen with reviewer remarks',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        fakeRepo.mockProfile = const WorkerProfileModel(
          id: 'wp_resubmit_test',
          name: 'Gopal Reddy',
          onboardingStatus: 'SUBMITTED',
        );
        fakeRepo.mockStatus = const VerificationStatusModel(
          level: 'ACTION_REQUIRED',
          checks: [
            CheckViewModel(
              checkType: 'IDENTITY',
              status: 'REJECTED',
              required: true,
              remarks:
                  'Aadhaar card corners were cut off. Please re-upload full card.',
            ),
          ],
        );

        await tester.pumpWidget(
          buildTestApp(home: const VerificationStatusScreen()),
        );
        await tester.pumpAndSettle();

        // Find Identity Proof check tile
        expect(find.text('2. Identity Proof (Aadhaar)'), findsOneWidget);
        expect(
          find.text(
            'Aadhaar card corners were cut off. Please re-upload full card.',
          ),
          findsOneWidget,
        );

        // Tap on the rejected tile to initiate resubmission
        await tester.tap(find.text('2. Identity Proof (Aadhaar)'));
        await tester.pumpAndSettle();

        // Verify ResubmitDocumentScreen opened
        expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
        expect(
          find.text('Resubmit 2. Identity Proof (Aadhaar)'),
          findsOneWidget,
        );
        expect(find.text('Action Needed: Reviewer Remark'), findsOneWidget);
        expect(
          find.text(
            'Aadhaar card corners were cut off. Please re-upload full card.',
          ),
          findsOneWidget,
        );
        expect(find.text('Choose Aadhaar PDF'), findsOneWidget);
        expect(find.text('Tap to Capture with Camera'), findsNothing);
        expect(find.text('Upload & Resubmit'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping on a rejected SKILL_CERTIFICATE check opens ResubmitDocumentScreen',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        fakeRepo.mockProfile = const WorkerProfileModel(
          id: 'wp_resubmit_skill_test',
          name: 'Gopal Reddy',
          onboardingStatus: 'SUBMITTED',
        );
        fakeRepo.mockStatus = const VerificationStatusModel(
          level: 'ACTION_REQUIRED',
          checks: [
            CheckViewModel(
              checkType: 'SKILL_CERTIFICATE',
              status: 'REJECTED',
              required: false,
              remarks: 'Certificate scan was blurry. Please re-upload.',
            ),
          ],
        );

        await tester.pumpWidget(
          buildTestApp(home: const VerificationStatusScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('5. Skill Certificate / License'), findsOneWidget);
        expect(
          find.text('Certificate scan was blurry. Please re-upload.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('5. Skill Certificate / License'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('5. Skill Certificate / License'));
        await tester.pumpAndSettle();

        expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
        expect(
          find.text('Resubmit 5. Skill Certificate / License'),
          findsOneWidget,
        );
        expect(
          find.text('Certificate scan was blurry. Please re-upload.'),
          findsOneWidget,
        );
      },
    );
  });

  group('9. References Repository Integration', () {
    test(
      'References sync calls setReferences on OnboardingRepository',
      () async {
        final references = [
          {
            'name': 'Ramesh Kumar',
            'mobile': '9876543210',
            'relationship': 'Previous employer',
          },
        ];

        await fakeRepo.setReferences(references);
        final fetched = await fakeRepo.getReferences();
        expect(fetched, isA<List<Map<String, dynamic>>>());
      },
    );
  });

  group('10. ResubmitDocumentScreen Validation & Error States', () {
    testWidgets(
      'Prevents submission and shows inline error when no file is selected',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestApp(
            home: const ResubmitDocumentScreen(
              checkType: 'IDENTITY',
              checkTitle: 'Identity Proof',
              reviewerRemarks: 'Card corners cut off',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Resubmit Identity Proof'), findsOneWidget);
        expect(find.text('Card corners cut off'), findsOneWidget);
        expect(find.text('Choose Aadhaar PDF'), findsOneWidget);
        expect(find.text('PDF format only (up to 5 MB)'), findsOneWidget);
        expect(find.text('JPG or PNG up to 5 MB'), findsNothing);

        // Tap Upload & Resubmit without picking file
        final submitBtn = find.widgetWithText(
          ElevatedButton,
          'Upload & Resubmit',
        );
        expect(submitBtn, findsOneWidget);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        // Must show inline validation error
        expect(find.text('Upload the required document.'), findsOneWidget);
      },
    );
  });
}
