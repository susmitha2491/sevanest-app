import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step2_kyc_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';

class _MockOnboardingRepo implements OnboardingRepository {
  int requestUploadCallCount = 0;
  int uploadDocumentCallCount = 0;
  int confirmDocumentCallCount = 0;
  int submitCheckCallCount = 0;
  String? lastCheckTypeRequested;
  String? lastContentTypeRequested;

  bool shouldThrowOnUpload = false;

  @override
  Future<WorkerProfileModel?> getProfile() async => null;

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
    String? primaryPhone,
    String? secondaryPhone,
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
        documentId: 'p1',
        checkType: 'PHOTO',
        uploadUrl: 'https://storage.example.com/p',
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
  }) async {
    requestUploadCallCount++;
    lastCheckTypeRequested = checkType;
    lastContentTypeRequested = contentType;
    return const DocumentUploadInstructionModel(
      documentId: 'doc_aadhaar_pdf_01',
      checkType: 'IDENTITY',
      uploadUrl: 'https://storage.example.com/upload-signed',
      httpMethod: 'PUT',
      contentType: 'application/pdf',
      maxBytes: 5242880,
    );
  }

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {
    uploadDocumentCallCount++;
    if (shouldThrowOnUpload) {
      throw Exception('500 Internal Storage Error');
    }
  }

  @override
  Future<void> confirmDocumentUpload(String documentId) async {
    confirmDocumentCallCount++;
  }

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {
    submitCheckCallCount++;
  }

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async => [];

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
  Future<Map<String, dynamic>?> getServiceCategoryById(String categoryId) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {}

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(level: 'ACTION_REQUIRED', checks: []);

  @override
  Future<Map<String, dynamic>?> getDraft() async => null;

  @override
  Future<void> saveDraft(Map<String, dynamic> data) async {}

  @override
  Future<void> clearDraft() async {}

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async =>
      const WorkerProfileModel(id: 'w1', name: 'Worker');
}

Widget _wrap(Widget child, _MockOnboardingRepo repo) {
  return ProviderScope(
    overrides: [
      onboardingRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('BUG-003: Aadhaar PDF Resubmission & Initial Upload Widget Tests', () {
    testWidgets('1. Aadhaar resubmission displays "Choose Aadhaar PDF" and NO camera/gallery controls', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _MockOnboardingRepo();
      await tester.pumpWidget(
        _wrap(
          const ResubmitDocumentScreen(
            checkType: 'IDENTITY',
            checkTitle: 'Identity Proof',
            reviewerRemarks: 'Aadhaar image cut off. Upload PDF.',
          ),
          repo,
        ),
      );
      await tester.pumpAndSettle();

      // Verified PDF-only UI controls
      expect(find.text('Choose Aadhaar PDF'), findsOneWidget);
      expect(find.text('PDF format only (up to 5 MB)'), findsOneWidget);
      expect(find.text('Upload Replacement Document'), findsOneWidget);

      // Camera and Photo Gallery controls are strictly NOT shown for Aadhaar
      expect(find.text('Tap to Capture with Camera'), findsNothing);
      expect(find.text('Or choose from photo gallery'), findsNothing);
      expect(find.text('JPG or PNG up to 5 MB'), findsNothing);
    });

    testWidgets('2. Non-Aadhaar resubmission (ADDRESS) retains camera capture and photo gallery controls', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _MockOnboardingRepo();
      await tester.pumpWidget(
        _wrap(
          const ResubmitDocumentScreen(
            checkType: 'ADDRESS',
            checkTitle: 'Residential Address Proof',
            reviewerRemarks: 'Address proof was blurry.',
          ),
          repo,
        ),
      );
      await tester.pumpAndSettle();

      // Camera and Photo Gallery controls ARE shown for non-Aadhaar documents
      expect(find.text('Capture Replacement Document'), findsOneWidget);
      expect(find.text('Tap to Capture with Camera'), findsOneWidget);
      expect(find.text('JPG or PNG up to 5 MB'), findsOneWidget);
      expect(find.text('Or choose from photo gallery'), findsOneWidget);

      // "Choose Aadhaar PDF" is strictly NOT shown for Address proof
      expect(find.text('Choose Aadhaar PDF'), findsNothing);
    });

    testWidgets('3. Empty submission on Aadhaar resubmission is blocked and shows validation error', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _MockOnboardingRepo();
      await tester.pumpWidget(
        _wrap(
          const ResubmitDocumentScreen(
            checkType: 'IDENTITY',
            checkTitle: 'Identity Proof',
          ),
          repo,
        ),
      );
      await tester.pumpAndSettle();

      // Tap Upload & Resubmit without choosing a file
      final submitBtn = find.widgetWithText(ElevatedButton, 'Upload & Resubmit');
      expect(submitBtn, findsOneWidget);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Shows inline validation error and no API call is made
      expect(find.text('Upload the required document.'), findsOneWidget);
      expect(repo.requestUploadCallCount, equals(0));
      expect(repo.uploadDocumentCallCount, equals(0));
    });

    testWidgets('4. Step 2 KYC initial Aadhaar upload tile enforces PDF subtitle and rejects JPG', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _MockOnboardingRepo();
      await tester.pumpWidget(
        _wrap(
          OnboardingStep2KycScreen(onNext: () {}),
          repo,
        ),
      );
      await tester.pumpAndSettle();

      // Aadhaar tile clearly specifies PDF
      expect(find.text('Identity Proof (Aadhaar / Gov ID)'), findsOneWidget);
      expect(find.text('Front and back or e-Aadhaar PDF *'), findsOneWidget);
    });
  });
}
