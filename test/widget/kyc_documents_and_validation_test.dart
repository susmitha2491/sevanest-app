import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/domain/entities/kyc_document_category.dart';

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
  }) async =>
      const DocumentUploadInstructionModel(
        documentId: 'photo_doc_1',
        checkType: 'PHOTO',
        uploadUrl: 'https://storage.example.com/photo',
        httpMethod: 'PUT',
        contentType: 'image/jpeg',
        maxBytes: 1048576,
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
  }) async =>
      DocumentUploadInstructionModel(
        documentId: 'doc_123',
        checkType: checkType,
        uploadUrl: 'https://storage.example.com/doc',
        httpMethod: 'PUT',
        contentType: contentType,
        maxBytes: sizeBytes,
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
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [];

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
  }) async =>
      null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(String categoryId) async =>
      null;

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async =>
      null;

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async =>
      const WorkerProfileModel(name: 'Worker');

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. Backend Document Contract & Shared Categories', () {
    test('KycCategoryConfig contains exactly six authoritative categories', () {
      final categories = KycCategoryConfig.all;
      expect(categories.length, 6);

      expect(categories[0].type, KycCategoryType.aadhaar);
      expect(categories[0].checkType, 'IDENTITY');
      expect(categories[0].title, 'Aadhaar Identity Card');
      expect(categories[0].isMandatory, isTrue);
      expect(categories[0].isFileBased, isTrue);

      expect(categories[1].type, KycCategoryType.address);
      expect(categories[1].checkType, 'ADDRESS');
      expect(categories[1].title, 'Residential Address Proof');
      expect(categories[1].isMandatory, isTrue);
      expect(categories[1].isFileBased, isTrue);

      expect(categories[2].type, KycCategoryType.police);
      expect(categories[2].checkType, 'POLICE_VERIFICATION');
      expect(categories[2].title, 'Police Clearance / Criminal Declaration');
      expect(categories[2].isMandatory, isTrue);
      expect(categories[2].isFileBased, isFalse);

      expect(categories[3].type, KycCategoryType.reference);
      expect(categories[3].checkType, 'PREVIOUS_EMPLOYMENT');
      expect(categories[3].title, 'Prior Employee Reference');
      expect(categories[3].isMandatory, isFalse);
      expect(categories[3].isFileBased, isTrue);

      expect(categories[4].type, KycCategoryType.skill);
      expect(categories[4].checkType, 'SKILL_CERTIFICATE');
      expect(categories[4].title, 'Skill Certificate / License');
      expect(categories[4].isMandatory, isFalse);
      expect(categories[4].isFileBased, isTrue);

      expect(categories[5].type, KycCategoryType.emergency);
      expect(categories[5].checkType, 'EMERGENCY_CONTACT');
      expect(categories[5].title, 'Emergency Contact Verification');
      expect(categories[5].isMandatory, isTrue);
      expect(categories[5].isFileBased, isFalse);
    });

    test('Emergency Contact Verification automatically resolves as Submitted when contact exists', () {
      final emergencyCategory = KycCategoryConfig.all.firstWhere(
        (c) => c.type == KycCategoryType.emergency,
      );

      final status = emergencyCategory.evaluateStatus(
        profile: const WorkerProfileModel(
          name: 'Ananya Sharma',
          emergencyContact: EmergencyContactModel(
            name: 'Lakshmi Devi',
            mobile: '9876543210',
          ),
        ),
      );

      expect(status.rawStatus, 'SUBMITTED');
      expect(status.statusLabel, 'Submitted');
      expect(status.descriptionText, 'Submitted — Pending review');
      expect(status.isSubmitted, isTrue);
    });
  });

  group('2. Registration Screen (KycUploadScreen)', () {
    testWidgets('Displays all six document categories with correct titles and hierarchy', (tester) async {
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

      // All 6 categories present
      expect(find.text('Aadhaar Identity Card'), findsOneWidget);
      expect(find.text('Residential Address Proof'), findsOneWidget);
      expect(find.text('Police Clearance / Criminal Declaration'), findsOneWidget);
      expect(find.text('Prior Employee Reference'), findsOneWidget);
      expect(find.text('Skill Certificate / License'), findsOneWidget);
      expect(find.text('Emergency Contact Verification'), findsOneWidget);

      // Verify PAN and Voter ID are strictly absent
      expect(find.text('PAN card'), findsNothing);
      expect(find.text('Voter ID'), findsNothing);

      // Primary submit button exists
      expect(find.text('Submit for Verification'), findsOneWidget);
    });

    testWidgets('Validates mandatory documents on Submit and displays inline errors', (tester) async {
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

      // Tap Submit for Verification without files
      await tester.tap(find.text('Submit for Verification'));
      await tester.pumpAndSettle();

      // Mandatory errors appear
      expect(find.text('Please upload front and back of your Aadhaar Card'), findsOneWidget);
      expect(find.text('Please upload residential address proof document'), findsOneWidget);
    });
  });

  group('3. Documents & Verification Screen (DocumentsVerificationScreen)', () {
    testWidgets('Renders all six categories and dynamically computes counts and statuses', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: DocumentsVerificationScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header lockup
      expect(find.text('Documents & Verification'), findsOneWidget);
      expect(find.text('KYC Compliance & Security ID Status'), findsOneWidget);
      expect(find.text('Submitted Documents Checklist'), findsOneWidget);

      // 6 categories
      expect(find.text('Aadhaar Identity Card'), findsOneWidget);
      expect(find.text('Residential Address Proof'), findsOneWidget);
      expect(find.text('Police Clearance / Criminal Declaration'), findsOneWidget);
      expect(find.text('Prior Employee Reference'), findsOneWidget);
      expect(find.text('Skill Certificate / License'), findsOneWidget);
      expect(find.text('Emergency Contact Verification'), findsOneWidget);

      // Progress bar text
      expect(find.textContaining('of 6 Documents Verified'), findsOneWidget);
    });
  });

  group('4. Profile Photo Upload Screen', () {
    testWidgets('Skip for now button is completely removed from ProfilePhotoScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockRepo = _MockOnboardingRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(
            home: ProfilePhotoScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert "Skip for now" is completely gone
      expect(find.text('Skip for now'), findsNothing);
      expect(find.text('Skip'), findsNothing);

      // Primary Continue button is present
      expect(find.text('Continue'), findsOneWidget);
    });
  });

  group('5. Emergency Contact Validation (AddressScreen)', () {
    testWidgets('Rejects fewer than 10 digits and numbers in contact name', (tester) async {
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
            home: AddressScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter address fields so they pass
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Flat 402, Green Residency, near park'),
        'Flat 402, Green Residency',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Indiranagar'),
        'Indiranagar',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Bengaluru'), 'Bengaluru');
      await tester.enterText(find.widgetWithText(TextField, '560038'), '560038');
      await tester.tap(find.text('Spouse'));
      await tester.pumpAndSettle();

      // Test 1: Emergency contact number with fewer than 10 digits
      await tester.enterText(find.widgetWithText(TextField, 'Full name'), 'Ramesh Kumar');
      await tester.enterText(find.widgetWithText(TextField, '9876543210'), '98765');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Emergency contact number must be exactly 10 digits'), findsOneWidget);

      // Test 2: Emergency contact name containing numbers
      await tester.enterText(find.widgetWithText(TextField, 'Full name'), 'Ramesh123');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Formatter or validator rejects numbers
      final nameFieldText = tester.widget<TextField>(find.widgetWithText(TextField, 'Full name')).controller?.text;
      // Either formatted out or rejected with validator error
      expect(nameFieldText == 'Ramesh' || find.text('Emergency contact name cannot contain numbers').evaluate().isNotEmpty, isTrue);

      // Test 3: Valid name and valid 10-digit number clears errors
      await tester.enterText(find.widgetWithText(TextField, 'Full name'), 'Ramesh Kumar');
      await tester.enterText(find.widgetWithText(TextField, '98765'), '9876543210');
      await tester.pumpAndSettle();

      expect(find.text('Emergency contact number must be exactly 10 digits'), findsNothing);
      expect(find.text('Emergency contact name cannot contain numbers'), findsNothing);
    });
  });
}
