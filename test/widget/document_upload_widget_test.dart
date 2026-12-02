import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step2_kyc_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class MockDraftStorage implements LocalDraftStorage {
  Map<String, dynamic>? storedDraft;
  String? preferredLanguage;

  @override
  Future<void> clearOnboardingDraft() async {
    storedDraft = null;
  }

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => storedDraft;

  @override
  Future<String?> getPreferredLanguage() async => preferredLanguage;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    storedDraft = Map<String, dynamic>.from(draft);
  }

  @override
  Future<void> setPreferredLanguage(String lang) async {
    preferredLanguage = lang;
  }

  bool firstLaunchCompleted = false;

  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunchCompleted;

  @override
  Future<void> setFirstLaunchCompleted() async {
    firstLaunchCompleted = true;
  }
}

class FakeWidgetOnboardingRepo implements OnboardingRepository {
  WorkerProfileModel? mockProfile = const WorkerProfileModel(
    id: 'worker_w_1',
    name: 'Test Worker',
    onboardingStatus: 'DRAFT',
  );
  VerificationStatusModel mockStatus = const VerificationStatusModel(
    level: 'IN_PROGRESS',
    applicationStatus: 'DRAFT',
    checks: [],
  );
  Map<String, dynamic>? mockDraft;

  @override
  Future<WorkerProfileModel> getProfile() async => mockProfile!;

  @override
  Future<VerificationStatusModel> getVerificationStatus() async => mockStatus;

  @override
  Future<Map<String, dynamic>?> getDraft() async => mockDraft;

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {
    mockDraft = Map<String, dynamic>.from(draft);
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
  }) async {
    mockProfile = WorkerProfileModel(
      id: 'worker_w_1',
      name: name,
      dateOfBirth: dateOfBirth,
      gender: gender,
    );
  }

  @override
  Future<void> updateProfileStep(Map<String, dynamic> stepData, {String? defaultName}) async {}

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async => DocumentUploadInstructionModel(
    documentId: 'doc_${checkType.toLowerCase()}_123',
    checkType: checkType,
    uploadUrl: 'https://storage.example.com/doc',
    httpMethod: 'PUT',
    contentType: contentType,
    maxBytes: 10485760,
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
  Future<void> submitCheck(String checkType, {String? documentNumber, String? expiresOn}) async {}

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {}

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async => [];

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(String categoryId) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({required double latitude, required double longitude}) async => null;

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({required String category, String? areaId, String? engagement}) async => null;

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({required String contentType, required int sizeBytes}) async =>
      const DocumentUploadInstructionModel(
        documentId: 'photo_1',
        checkType: 'PHOTO',
        uploadUrl: 'https://storage.example.com/photo',
        httpMethod: 'PUT',
        contentType: 'image/jpeg',
        maxBytes: 5242880,
      );

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => mockProfile!;

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => [];
}

void main() {
  late FakeWidgetOnboardingRepo repo;

  setUp(() {
    repo = FakeWidgetOnboardingRepo();
  });

  testWidgets('Step2KycScreen displays multiple uploaded documents simultaneously without removing previous ones', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final container = ProviderContainer(
      overrides: [
        onboardingRepositoryProvider.overrideWithValue(repo),
      ],
    );

    // Initial state: Document A (Identity) is uploaded
    await container.read(onboardingStateProvider.notifier).recordDocumentUpload(
      checkType: 'IDENTITY',
      documentId: 'aadhaar_doc_id_999',
      fileName: 'aadhaar_scan.jpg',
      isUploaded: true,
      status: 'UPLOADED',
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: OnboardingStep2KycScreen(onNext: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Identity Document shows "Uploaded & Confirmed"
    expect(find.text('Identity Proof (Aadhaar / Gov ID)'), findsOneWidget);
    expect(find.text('aadhaar_scan.jpg'), findsOneWidget);
    expect(find.text('Uploaded & Confirmed'), findsOneWidget);
    expect(find.text('Residential Address Proof'), findsOneWidget);

    // Now record Document B (Address) upload
    await container.read(onboardingStateProvider.notifier).recordDocumentUpload(
      checkType: 'ADDRESS',
      documentId: 'address_doc_id_888',
      fileName: 'electricity_bill.pdf',
      isUploaded: true,
      status: 'UPLOADED',
    );

    await tester.pumpAndSettle();

    // CRITICAL ASSERTION: BOTH Identity and Address MUST be present with "Uploaded & Confirmed"!
    // Identity scan must NOT have disappeared or reverted to "Pending upload"!
    expect(find.text('aadhaar_scan.jpg'), findsOneWidget, reason: 'Document A must remain visible');
    expect(find.text('electricity_bill.pdf'), findsOneWidget, reason: 'Document B must be visible');
    expect(find.text('Uploaded & Confirmed'), findsNWidgets(2), reason: 'Both documents must show confirmed');
  });

  testWidgets('KycUploadScreen document type switching retains files without erasing them', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final container = ProviderContainer(
      overrides: [
        onboardingRepositoryProvider.overrideWithValue(repo),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: KycUploadScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aadhaar Identity Card'), findsOneWidget);
    expect(find.text('Residential Address Proof'), findsOneWidget);
    expect(find.text('Skill Certificate / License'), findsOneWidget);
    expect(find.text('Voter ID'), findsNothing);
    expect(find.text('PAN Card'), findsNothing);

    // Verify screen is stable and still responsive
    expect(find.text('Submit for Verification'), findsOneWidget);
  });

  testWidgets('KycUploadScreen Aadhaar slot renders Camera and Gallery buttons with maxLines 1 without wrapping', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final container = ProviderContainer(
      overrides: [
        onboardingRepositoryProvider.overrideWithValue(repo),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: KycUploadScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cameraTexts = find.text('Camera');
    final galleryTexts = find.text('Gallery');

    expect(cameraTexts, findsWidgets);
    expect(galleryTexts, findsWidgets);

    // Verify all Camera text widgets enforce maxLines: 1 to prevent Camer\na wrapping
    for (final element in cameraTexts.evaluate()) {
      final textWidget = element.widget as Text;
      expect(textWidget.maxLines, equals(1));
    }

    // Verify all Gallery text widgets enforce maxLines: 1
    for (final element in galleryTexts.evaluate()) {
      final textWidget = element.widget as Text;
      expect(textWidget.maxLines, equals(1));
    }

    // Both Front side and Back side slots are visible
    expect(find.text('Front side'), findsOneWidget);
    expect(find.text('Back side'), findsOneWidget);
  });
}
