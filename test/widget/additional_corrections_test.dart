import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _FakeTokenStorage implements TokenStorage {
  String? accessToken = 'mock_access_token';
  String? refreshToken = 'mock_refresh_token';
  String? workerId = 'worker_123';

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
    workerId = null;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<String?> getWorkerId() async => workerId;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.workerId = workerId;
  }
}

class _FakeDraftStorage implements LocalDraftStorage {
  Map<String, dynamic>? draft = {
    'step': 9,
    'timeWindows': [
      {'start': '08:00', 'end': '12:00', 'days': ['Mon', 'Tue']},
    ],
  };
  bool firstLaunchCompleted = true;
  String? lang;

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

  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunchCompleted;

  @override
  Future<void> setFirstLaunchCompleted() async => firstLaunchCompleted = true;
}

class _MockOnboardingRepo implements OnboardingRepository {
  @override
  Future<WorkerProfileModel?> getProfile() async => null;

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
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async => const DocumentUploadInstructionModel(
    documentId: 'photo_mock',
    checkType: 'PHOTO',
    uploadUrl: 'https://mock.upload/photo',
    httpMethod: 'PUT',
    contentType: 'image/jpeg',
    maxBytes: 5242880,
  );

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async => const DocumentUploadInstructionModel(
    documentId: 'doc_mock',
    checkType: 'IDENTITY',
    uploadUrl: 'https://mock.upload/doc',
    httpMethod: 'PUT',
    contentType: 'image/jpeg',
    maxBytes: 5242880,
  );

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {}

  @override
  Future<void> confirmDocumentUpload(String documentId) async {}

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
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [
    {'id': 'cat_clean', 'name': 'House Cleaning', 'code': 'CLEAN'},
  ];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async => [];

  @override
  Future<Map<String, dynamic>> getDraft() async => {};

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {}

  @override
  Future<void> clearDraft() async {}

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'UNVERIFIED',
        checks: [],
      );

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(String categoryId) async => null;

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async => null;

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => const WorkerProfileModel(name: 'Worker');

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Correction 1: Remove English language selector from Login screen', () {
    testWidgets('Login screen has NO English language selector or language icon', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify no English language selector text or icon
      expect(find.text('English'), findsNothing);
      expect(find.byIcon(Icons.language_rounded), findsNothing);

      // Verify key Login screen components are rendered
      expect(find.text('Welcome to SevaNest'), findsOneWidget);
      expect(find.text('Sign in or register to find and manage your work opportunities.'), findsOneWidget);
    });
  });

  group('Correction 2: Step 5 AddressScreen field-level validation', () {
    testWidgets('Validates each field individually and displays specific errors under fields', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockRepo = _MockOnboardingRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(
            home: AddressScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Continue button is enabled initially (never disabled)
      final continueButton = tester.widget<ElevatedButton>(
        find.ancestor(of: find.text('Continue'), matching: find.byType(ElevatedButton)),
      );
      expect(continueButton.enabled, isTrue);

      // Verify generic bottom message is NOT shown
      expect(find.text('Complete all required fields to continue.'), findsNothing);

      // Tap Continue with empty fields to trigger validation
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Verify field-level specific errors appear directly below each field
      expect(find.text('Please enter flat, house no. and landmark'), findsOneWidget);
      expect(find.text('Please enter your area or locality'), findsOneWidget);
      expect(find.text('Please enter your city'), findsOneWidget);
      expect(find.text('Please enter a 6-digit pincode'), findsOneWidget);
      expect(find.text('Please enter an emergency contact name'), findsOneWidget);
      expect(find.text('Please enter emergency contact mobile number'), findsOneWidget);
      expect(find.text('Please choose a relationship'), findsOneWidget);

      // Generic bottom message must still NOT appear
      expect(find.text('Complete all required fields to continue.'), findsNothing);

      // Enter address line and verify Line error is cleared in real-time
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Flat 402, Green Residency, near park'),
        'Flat 402, Green Residency',
      );
      await tester.pumpAndSettle();
      expect(find.text('Please enter flat, house no. and landmark'), findsNothing);

      // Enter invalid pincode and verify 6-digit validation message
      await tester.enterText(find.widgetWithText(TextField, '560038'), '123');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Pincode must be exactly 6 digits'), findsOneWidget);

      // Enter valid 6-digit pincode and verify error clears
      await tester.enterText(find.widgetWithText(TextField, '123'), '560038');
      await tester.pumpAndSettle();
      expect(find.text('Pincode must be exactly 6 digits'), findsNothing);

      // Select relationship and verify relationship error clears
      await tester.tap(find.text('Spouse'));
      await tester.pumpAndSettle();
      expect(find.text('Please choose a relationship'), findsNothing);
    });
  });

  group('Correction 3: Step 10 KycUploadScreen - 6 Categories & No PAN or Voter ID', () {
    testWidgets('KycUploadScreen displays 6 compliance categories; PAN & Voter ID removed', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockRepo = _MockOnboardingRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(
            home: KycUploadScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all six categories are present
      expect(find.text('Aadhaar Identity Card'), findsOneWidget);
      expect(find.text('Residential Address Proof'), findsOneWidget);
      expect(find.text('Police Clearance / Criminal Declaration'), findsOneWidget);
      expect(find.text('Prior Employee Reference'), findsOneWidget);
      expect(find.text('Skill Certificate / License'), findsOneWidget);
      expect(find.text('Emergency Contact Verification'), findsOneWidget);

      // Verify PAN and Voter ID are strictly NOT present
      expect(find.text('PAN card'), findsNothing);
      expect(find.text('Voter ID'), findsNothing);
      expect(find.text('pan'), findsNothing);
      expect(find.text('voter-id'), findsNothing);
    });
  });

  group('Correction 4: Back navigation reset to Login and restart routing', () {
    test('exitRegistrationToLogin clears session tokens while preserving local draft', () async {
      final fakeTokenStorage = _FakeTokenStorage();
      final fakeDraftStorage = _FakeDraftStorage();

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(fakeTokenStorage),
          draftStorageProvider.overrideWithValue(fakeDraftStorage),
        ],
      );
      addTearDown(container.dispose);

      // Initially user is authenticated with tokens
      container.read(authStateProvider.notifier).state = const AuthState(
        status: AuthStatus.authenticated,
        session: AuthSession(
          accessToken: 'mock_access_token',
          refreshToken: 'mock_refresh_token',
          workerId: 'worker_123',
          mobile: '9876543210',
        ),
      );

      expect(await fakeTokenStorage.getAccessToken(), isNotNull);
      expect(await fakeDraftStorage.getOnboardingDraft(), isNotNull);

      // Backing out of Step 1 to Login calls exitRegistrationToLogin
      await container.read(authStateProvider.notifier).exitRegistrationToLogin();

      // Session tokens must be cleared
      expect(await fakeTokenStorage.getAccessToken(), isNull);
      expect(await fakeTokenStorage.getRefreshToken(), isNull);
      expect(container.read(authStateProvider).status, AuthStatus.unauthenticated);

      // Local draft data must NOT be erased
      final preservedDraft = await fakeDraftStorage.getOnboardingDraft();
      expect(preservedDraft, isNotNull);
      expect(preservedDraft!['step'], 9);
      expect(preservedDraft['timeWindows'], isNotNull);

      // Next app launch checkSession will find no tokens -> status is unauthenticated
      await container.read(authStateProvider.notifier).checkSession();
      expect(container.read(authStateProvider).status, AuthStatus.unauthenticated);
      // Unauthenticated user lands on Login screen, NOT Step 10
    });
  });
}
