import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step1_profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step2_kyc_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step3_address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step4_reference_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step5_roles_languages_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step6_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class MockValidationOnboardingRepo implements OnboardingRepository {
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
    {'id': 'cat_cook', 'name': 'Cooking & Chef', 'code': 'COOK'},
  ];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async => [
    {'id': 'area_kktp', 'name': 'Kukatpally', 'city': 'Hyderabad'},
    {'id': 'area_mdhp', 'name': 'Madhapur', 'city': 'Hyderabad'},
  ];

  @override
  Future<void> submitProfileForVerification([
    Map<String, dynamic>? data,
  ]) async {}

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(level: 'NOT_STARTED', checks: []);

  @override
  Future<Map<String, dynamic>?> getDraft() async => {};

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {}

  @override
  Future<void> clearDraft() async {}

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
  }) async => const WorkerProfileModel(id: 'wp_1', name: 'Test Worker');
}

Widget createTestApp(Widget child) {
  return ProviderScope(
    overrides: [
      onboardingRepositoryProvider.overrideWithValue(
        MockValidationOnboardingRepo(),
      ),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  group('Field-Level Validation Widget Tests', () {
    testWidgets('Step 1: shows inline error when photo is missing', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(OnboardingStep1ProfilePhotoScreen(onNext: () {})),
      );
      await tester.pumpAndSettle();

      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      expect(nextBtn, findsOneWidget);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Please upload or select a clear profile photo to continue.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'Step 2: shows inline error when Aadhaar KYC document is missing',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestApp(OnboardingStep2KycScreen(onNext: () {})),
        );
        await tester.pumpAndSettle();

        final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
        expect(nextBtn, findsOneWidget);
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Please upload at least your Identity (Aadhaar / Gov ID) document to continue.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Step 3: shows individual field-level validation errors simultaneously',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestApp(OnboardingStep3AddressScreen(onNext: () {})),
        );
        await tester.pumpAndSettle();

        final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
        expect(nextBtn, findsOneWidget);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(find.text('Full name is required'), findsOneWidget);
        expect(find.text('Address line is required'), findsOneWidget);
        expect(find.text('Area is required'), findsOneWidget);
        expect(find.text('City is required'), findsOneWidget);
        expect(find.text('Enter 6-digit PIN code'), findsOneWidget);
        expect(find.text('Emergency contact name is required'), findsOneWidget);
        expect(
          find.text('Enter valid 10-digit emergency number'),
          findsOneWidget,
        );

        // Entering 'Worker' placeholder is also rejected
        await tester.enterText(find.byType(TextFormField).first, 'Worker');
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();
        expect(find.text('Please enter your real full name'), findsOneWidget);
      },
    );

    testWidgets('Step 4: shows reference field validation errors', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(OnboardingStep4ReferenceScreen(onNext: () {})),
      );
      await tester.pumpAndSettle();

      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      expect(nextBtn, findsOneWidget);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Reference name is required'), findsOneWidget);
      expect(find.text('Enter valid 10-digit mobile number'), findsOneWidget);
    });

    testWidgets('Step 5: simultaneous inline errors for roles and languages', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(OnboardingStep5RolesLanguagesScreen(onNext: () {})),
      );
      await tester.pumpAndSettle();

      // Unselect default roles and languages
      final houseCleaningChip = find.widgetWithText(
        FilterChip,
        'House Cleaning',
      );
      await tester.tap(houseCleaningChip);
      final hindiChip = find.widgetWithText(FilterChip, 'Hindi');
      await tester.tap(hindiChip);
      final englishChip = find.widgetWithText(FilterChip, 'English');
      await tester.tap(englishChip);
      await tester.pumpAndSettle();

      final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Please select at least one role/service.'),
        findsOneWidget,
      );
      expect(
        find.text('Please select at least one language you speak.'),
        findsOneWidget,
      );

      // Re-selecting role clears only role error
      await tester.tap(houseCleaningChip);
      await tester.pumpAndSettle();

      expect(
        find.text('Please select at least one role/service.'),
        findsNothing,
      );
      expect(
        find.text('Please select at least one language you speak.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'Step 6: prevents opening submit dialog if required preferences are empty',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestApp(OnboardingStep6PreferencesScreen(onSubmit: () {})),
        );
        await tester.pumpAndSettle();

        // Unselect default areas
        final kukatpallyChip = find.widgetWithText(FilterChip, 'Kukatpally');
        await tester.tap(kukatpallyChip);
        final madhapurChip = find.widgetWithText(FilterChip, 'Madhapur');
        await tester.tap(madhapurChip);
        await tester.pumpAndSettle();

        final submitBtn = find.widgetWithText(
          ElevatedButton,
          'Review and Submit',
        );
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        // Dialog should NOT be opened
        expect(find.text('Submit for Verification?'), findsNothing);

        // Inline area error must be visible
        expect(
          find.text('Please select at least one preferred location.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Step 6: displays offline estimate fallback when pricing guidance is unavailable (403 or offline)',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestApp(OnboardingStep6PreferencesScreen(onSubmit: () {})),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Live rate guide unavailable offline. Choose Daily, Hourly, or Monthly basis and enter your ₹ charge.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('12,000'), findsNothing);
        expect(find.byIcon(Icons.info_outline), findsOneWidget);
      },
    );

    testWidgets(
      'Step 6: Auto-locate handles failure gracefully without crashing and displays fallback SnackBar',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestApp(OnboardingStep6PreferencesScreen(onSubmit: () {})),
        );
        await tester.pumpAndSettle();

        final autoLocateBtn = find.widgetWithText(TextButton, 'Auto-Detect');
        expect(autoLocateBtn, findsOneWidget);
        await tester.tap(autoLocateBtn);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Location auto-detect is offline. Please select your preferred areas below.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
