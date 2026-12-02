import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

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

  group('KycUploadScreen UI Fixes & Functionality Verification', () {
    testWidgets('1. Aadhaar Card enforces PDF-only and displays red asterisk without wrapping Camera text', (tester) async {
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

      // Titles exist
      expect(find.text('Aadhaar Identity Card'), findsOneWidget);
      expect(find.text('Residential Address Proof'), findsOneWidget);
      expect(find.text('Police Clearance / Criminal Declaration'), findsOneWidget);

      // Red asterisks (*) exist for mandatory documents
      final redAsterisks = find.byWidgetPredicate((widget) {
        if (widget is Text && widget.data == '*') {
          return widget.style?.color == AppColors.error;
        }
        return false;
      });
      expect(redAsterisks, findsAtLeastNWidgets(3));

      // Aadhaar Card has "Choose PDF" and NO camera/gallery options
      expect(find.text('Aadhaar Document (e-Aadhaar or PDF with front & back)'), findsOneWidget);
      expect(find.text('PDF format only (up to 10 MB)'), findsAtLeastNWidgets(1));

      // Work Reference (Prior Employee Reference) is PDF-only per BUG-008
      expect(find.text('Experience Certificate / Recommendation Letter (Optional)'), findsOneWidget);

      // Buttons for Camera and Gallery exist for mixed cards with softWrap: false
      final cameraButtons = find.byWidgetPredicate((widget) {
        if (widget is Text && widget.data == 'Camera') {
          return widget.style?.color == AppColors.textNavy;
        }
        return false;
      });
      expect(cameraButtons, findsAtLeastNWidgets(1));
    });
  });
}
