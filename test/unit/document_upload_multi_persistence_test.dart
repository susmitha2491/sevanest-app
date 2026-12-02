import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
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
  Future<Map<String, dynamic>?> getOnboardingDraft() async {
    return storedDraft;
  }

  @override
  Future<String?> getPreferredLanguage() async {
    return preferredLanguage;
  }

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

class FakeOnboardingRepository implements OnboardingRepository {
  FakeOnboardingRepository({required this.draftStorage});

  final LocalDraftStorage draftStorage;

  WorkerProfileModel? mockProfile = const WorkerProfileModel(
    id: 'worker-123',
    name: 'Test Worker',
    onboardingStatus: 'DRAFT',
  );
  VerificationStatusModel mockVerificationStatus = const VerificationStatusModel(
    level: 'IN_PROGRESS',
    applicationStatus: 'DRAFT',
    checks: [],
  );

  final List<String> submittedChecks = [];
  final List<String> confirmedDocumentIds = [];
  final Map<String, DocumentUploadInstructionModel> uploadInstructions = {};

  int submitProfileCallCount = 0;
  Map<String, dynamic>? lastSubmittedProfileData;

  @override
  Future<WorkerProfileModel?> getProfile() async => mockProfile;

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {
    mockProfile = WorkerProfileModel(
      id: 'worker-123',
      name: name,
      dateOfBirth: dateOfBirth,
      gender: gender,
    );
  }

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {}

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async {
    final docId = 'doc_${checkType.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}';
    final instruction = DocumentUploadInstructionModel(
      documentId: docId,
      checkType: checkType,
      uploadUrl: 'https://storage.sevanest.com/$docId',
      httpMethod: 'PUT',
      contentType: contentType,
      maxBytes: 10485760,
    );
    uploadInstructions[checkType] = instruction;
    return instruction;
  }

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {}

  @override
  Future<void> confirmDocumentUpload(String documentId) async {
    confirmedDocumentIds.add(documentId);
  }

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {
    submittedChecks.add(checkType.toUpperCase());
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async {
    return mockVerificationStatus;
  }

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {
    submitProfileCallCount++;
    lastSubmittedProfileData = data;
    mockProfile = const WorkerProfileModel(
      id: 'worker-123',
      name: 'Test Worker',
      onboardingStatus: 'SUBMITTED',
    );
  }

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => mockProfile ?? const WorkerProfileModel(name: 'Worker');

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => [];

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async {
    return [
      {'id': 'cat_cleaning', 'name': 'House Cleaning'},
      {'id': 'cat_cooking', 'name': 'Cooking'},
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async {
    return [
      {'id': 'area_indiranagar', 'name': 'Indiranagar'},
      {'id': 'area_koramangala', 'name': 'Koramangala'},
    ];
  }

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
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async => const DocumentUploadInstructionModel(
    documentId: 'photo_123',
    checkType: 'PHOTO',
    uploadUrl: 'https://storage.sevanest.com/photo',
    httpMethod: 'PUT',
    contentType: 'image/jpeg',
    maxBytes: 5242880,
  );

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(String categoryId) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<Map<String, dynamic>?> getDraft() async => draftStorage.getOnboardingDraft();

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {
    await draftStorage.saveOnboardingDraft(draft);
  }

  @override
  Future<void> clearDraft() async {
    await draftStorage.clearOnboardingDraft();
  }
}

void main() {
  late MockDraftStorage draftStorage;
  late FakeOnboardingRepository repo;
  late ProviderContainer container;

  setUp(() {
    draftStorage = MockDraftStorage();
    repo = FakeOnboardingRepository(draftStorage: draftStorage);
    container = ProviderContainer(
      overrides: [
        onboardingRepositoryProvider.overrideWithValue(repo),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('Worker Document Upload Multi-Document Persistence & Contract Verification', () {
    test('Test A: Sequential Multi-Document Uploads (Identity, Address, Police, Skill) – all remain present without overwriting', () async {
      final notifier = container.read(onboardingStateProvider.notifier);

      // 1. Upload Document A: IDENTITY (Aadhaar)
      const aadhaarId = '01a13f26-e5b5-7698-914b-62c277ec5c71';
      await notifier.recordDocumentUpload(
        checkType: 'IDENTITY',
        documentId: aadhaarId,
        documentType: 'aadhaar',
        localFilePath: '/data/user/0/cache/aadhaar_front.jpg',
        localBackPath: '/data/user/0/cache/aadhaar_back.jpg',
        fileName: 'aadhaar_card.jpg',
        fileSizeBytes: 1024000,
        status: 'UPLOADED',
        isUploaded: true,
      );

      var state = container.read(onboardingStateProvider);
      expect(state.documents.containsKey('IDENTITY'), isTrue);
      expect(state.documents['IDENTITY']!.documentId, equals(aadhaarId));
      expect(state.documents['IDENTITY']!.isUploaded, isTrue);
      expect(state.documents['IDENTITY']!.fileName, equals('aadhaar_card.jpg'));
      expect(state.isDocumentUploaded('IDENTITY'), isTrue);

      // 2. Upload Document B: ADDRESS (Electricity bill)
      // CRITICAL VERIFICATION: Document A must NOT disappear when Document B is uploaded!
      const addressDocId = '01a13f27-beca-74ba-bca2-88f5a7ea7eea';
      await notifier.recordDocumentUpload(
        checkType: 'ADDRESS',
        documentId: addressDocId,
        localFilePath: '/data/user/0/cache/electricity_bill.pdf',
        fileName: 'electricity_bill.pdf',
        fileSizeBytes: 450000,
        contentType: 'application/pdf',
        status: 'UPLOADED',
        isUploaded: true,
      );

      state = container.read(onboardingStateProvider);
      // Both Identity and Address must coexist
      expect(state.documents.containsKey('IDENTITY'), isTrue, reason: 'Identity document must not disappear');
      expect(state.documents['IDENTITY']!.documentId, equals(aadhaarId));
      expect(state.documents['IDENTITY']!.isUploaded, isTrue);

      expect(state.documents.containsKey('ADDRESS'), isTrue);
      expect(state.documents['ADDRESS']!.documentId, equals(addressDocId));
      expect(state.documents['ADDRESS']!.isUploaded, isTrue);
      expect(state.documents['ADDRESS']!.fileName, equals('electricity_bill.pdf'));

      // 3. Upload Document C: POLICE_VERIFICATION
      const policeDocId = '01a13f27-c417-75aa-9ac3-535f1b196758';
      await notifier.recordDocumentUpload(
        checkType: 'POLICE_VERIFICATION',
        documentId: policeDocId,
        localFilePath: '/data/user/0/cache/police_clearance.jpg',
        fileName: 'police_clearance.jpg',
        fileSizeBytes: 780000,
        status: 'UPLOADED',
        isUploaded: true,
      );

      state = container.read(onboardingStateProvider);
      expect(state.documents['IDENTITY']!.documentId, equals(aadhaarId));
      expect(state.documents['ADDRESS']!.documentId, equals(addressDocId));
      expect(state.documents['POLICE_VERIFICATION']!.documentId, equals(policeDocId));

      // 4. Upload Document D: SKILL_CERTIFICATE
      const skillDocId = '01a14311-3672-738d-9668-7da836be1e6e';
      await notifier.recordDocumentUpload(
        checkType: 'SKILL_CERTIFICATE',
        documentId: skillDocId,
        localFilePath: '/data/user/0/cache/skill_certificate.jpg',
        fileName: 'skill_certificate.jpg',
        fileSizeBytes: 520000,
        status: 'UPLOADED',
        isUploaded: true,
      );

      state = container.read(onboardingStateProvider);
      // All 4 documents must be present and valid simultaneously
      expect(state.documents.length, equals(4));
      expect(state.documents['IDENTITY']!.documentId, equals(aadhaarId));
      expect(state.documents['ADDRESS']!.documentId, equals(addressDocId));
      expect(state.documents['POLICE_VERIFICATION']!.documentId, equals(policeDocId));
      expect(state.documents['SKILL_CERTIFICATE']!.documentId, equals(skillDocId));

      // Verify draft storage also holds all 4 documents
      final savedDraft = draftStorage.storedDraft;
      expect(savedDraft, isNotNull);
      final rawDocs = savedDraft!['documents'] as Map;
      expect(rawDocs.containsKey('IDENTITY'), isTrue);
      expect(rawDocs.containsKey('ADDRESS'), isTrue);
      expect(rawDocs.containsKey('POLICE_VERIFICATION'), isTrue);
      expect(rawDocs.containsKey('SKILL_CERTIFICATE'), isTrue);
    });

    test('Test B: Navigation Persistence between Onboarding Steps', () async {
      final notifier = container.read(onboardingStateProvider.notifier);

      // On Step 2 (KYC), upload Identity and Address
      await notifier.recordDocumentUpload(
        checkType: 'IDENTITY',
        documentId: 'doc_id_step2',
        fileName: 'aadhaar.jpg',
      );
      await notifier.recordDocumentUpload(
        checkType: 'ADDRESS',
        documentId: 'doc_addr_step2',
        fileName: 'rent_agreement.pdf',
      );

      // Navigate forward to Step 3 (Address details)
      notifier.goToStep(3);
      expect(container.read(onboardingStateProvider).currentStep, equals(3));

      // Navigate to Step 4 (Previous employer references) and upload employment reference document
      notifier.goToStep(4);
      expect(container.read(onboardingStateProvider).currentStep, equals(4));
      await notifier.recordDocumentUpload(
        checkType: 'PREVIOUS_EMPLOYMENT',
        documentId: 'doc_ref_step4',
        fileName: 'experience_letter.jpg',
      );

      // Navigate to Step 5 (Roles), then Step 6 (Preferences)
      notifier.goToStep(5);
      notifier.goToStep(6);
      expect(container.read(onboardingStateProvider).currentStep, equals(6));

      // Navigate back to Step 2 (KYC)
      notifier.goToStep(2);
      expect(container.read(onboardingStateProvider).currentStep, equals(2));

      // Assert all 3 documents across all visited steps remain fully intact
      final state = container.read(onboardingStateProvider);
      expect(state.documents['IDENTITY']!.documentId, equals('doc_id_step2'));
      expect(state.documents['ADDRESS']!.documentId, equals('doc_addr_step2'));
      expect(state.documents['PREVIOUS_EMPLOYMENT']!.documentId, equals('doc_ref_step4'));
    });

    test('Test C: App Cold Restart & Backend Resumption truthful restoration', () async {
      // Configure mock backend to return existing confirmed checks with DocumentView metadata
      repo.mockVerificationStatus = const VerificationStatusModel(
        level: 'IN_PROGRESS',
        applicationStatus: 'DRAFT',
        applicationReference: 'SEVA00000042',
        requiredChecks: ['IDENTITY', 'ADDRESS', 'POLICE_VERIFICATION'],
        checks: [
          CheckViewModel(
            checkType: 'IDENTITY',
            status: 'NOT_SUBMITTED',
            required: true,
            documents: [
              DocumentViewModel(
                id: 'backend_aadhaar_uuid_101',
                status: 'UPLOADED',
                sizeBytes: 154000,
                submitted: false,
              ),
            ],
          ),
          CheckViewModel(
            checkType: 'ADDRESS',
            status: 'NOT_SUBMITTED',
            required: true,
            documents: [
              DocumentViewModel(
                id: 'backend_address_uuid_202',
                status: 'UPLOADED',
                sizeBytes: 245000,
                submitted: false,
              ),
            ],
          ),
          CheckViewModel(
            checkType: 'POLICE_VERIFICATION',
            status: 'APPROVED',
            required: true,
            maskedDocumentNumber: 'XXXX-XXXX-9999',
            documents: [
              DocumentViewModel(
                id: 'backend_police_uuid_303',
                status: 'UPLOADED',
                sizeBytes: 312000,
                submitted: true,
              ),
            ],
          ),
        ],
      );

      // Simulate cold restart: create a new container and run loadInitialProgress()
      final freshContainer = ProviderContainer(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
      );

      final notifier = freshContainer.read(onboardingStateProvider.notifier);
      await notifier.loadInitialProgress();

      final state = freshContainer.read(onboardingStateProvider);

      // Truthful restoration verification:
      // Even though checks status is NOT_SUBMITTED, the uploaded documents from check.documents
      // MUST be parsed and restored into state.documents!
      expect(state.documents.containsKey('IDENTITY'), isTrue);
      expect(state.documents['IDENTITY']!.documentId, equals('backend_aadhaar_uuid_101'));
      expect(state.documents['IDENTITY']!.isUploaded, isTrue);
      expect(state.isDocumentUploaded('IDENTITY'), isTrue);

      expect(state.documents.containsKey('ADDRESS'), isTrue);
      expect(state.documents['ADDRESS']!.documentId, equals('backend_address_uuid_202'));
      expect(state.documents['ADDRESS']!.isUploaded, isTrue);
      expect(state.isDocumentUploaded('ADDRESS'), isTrue);

      expect(state.documents.containsKey('POLICE_VERIFICATION'), isTrue);
      expect(state.documents['POLICE_VERIFICATION']!.documentId, equals('backend_police_uuid_303'));
      expect(state.documents['POLICE_VERIFICATION']!.isUploaded, isTrue);
      expect(state.documents['POLICE_VERIFICATION']!.documentNumber, equals('XXXX-XXXX-9999'));
      expect(state.isDocumentUploaded('POLICE_VERIFICATION'), isTrue);

      freshContainer.dispose();
    });

    test('Test D: Failed upload of Doc B does NOT clear or affect Doc A', () async {
      final notifier = container.read(onboardingStateProvider.notifier);

      // 1. Upload Doc A
      await notifier.recordDocumentUpload(
        checkType: 'IDENTITY',
        documentId: 'doc_a_success',
        fileName: 'doc_a.jpg',
        isUploaded: true,
      );

      var state = container.read(onboardingStateProvider);
      expect(state.documents['IDENTITY']!.documentId, equals('doc_a_success'));

      // 2. Doc B fails (e.g. network disconnection or file error)
      // Save error status specifically for ADDRESS
      final existingDocs = Map<String, KycDocumentItemModel>.from(state.documents);
      existingDocs['ADDRESS'] = const KycDocumentItemModel(
        checkType: 'ADDRESS',
        status: 'FAILED',
        isUploaded: false,
        errorMessage: 'Network timeout during upload',
      );
      notifier.saveStepDraft({
        'addressProofStatus': 'Upload failed. Tap to retry',
        'isAddressProofUploaded': false,
      });

      state = container.read(onboardingStateProvider);
      // Doc A must remain untouched
      expect(state.documents['IDENTITY']!.documentId, equals('doc_a_success'));
      expect(state.documents['IDENTITY']!.isUploaded, isTrue);
      expect(state.isDocumentUploaded('IDENTITY'), isTrue);
    });

    test('Test E: Replacing Doc A leaves Doc B and C intact', () async {
      final notifier = container.read(onboardingStateProvider.notifier);

      // Upload Doc A, B, and C
      await notifier.recordDocumentUpload(
        checkType: 'IDENTITY',
        documentId: 'doc_a_original',
        fileName: 'aadhaar_original.jpg',
      );
      await notifier.recordDocumentUpload(
        checkType: 'ADDRESS',
        documentId: 'doc_b_keep',
        fileName: 'electricity_bill.pdf',
      );
      await notifier.recordDocumentUpload(
        checkType: 'POLICE_VERIFICATION',
        documentId: 'doc_c_keep',
        fileName: 'pcc.jpg',
      );

      // Replace Doc A with updated clear image
      await notifier.recordDocumentUpload(
        checkType: 'IDENTITY',
        documentId: 'doc_a_replaced_hd',
        fileName: 'aadhaar_clear_hd.jpg',
      );

      final state = container.read(onboardingStateProvider);

      // Doc A updated
      expect(state.documents['IDENTITY']!.documentId, equals('doc_a_replaced_hd'));
      expect(state.documents['IDENTITY']!.fileName, equals('aadhaar_clear_hd.jpg'));

      // Doc B and Doc C intact
      expect(state.documents['ADDRESS']!.documentId, equals('doc_b_keep'));
      expect(state.documents['ADDRESS']!.fileName, equals('electricity_bill.pdf'));
      expect(state.documents['POLICE_VERIFICATION']!.documentId, equals('doc_c_keep'));
      expect(state.documents['POLICE_VERIFICATION']!.fileName, equals('pcc.jpg'));
    });

    test('Test F: Registration draft save and final submit contains all document references and calls submitCheck for all checks', () async {
      final notifier = container.read(onboardingStateProvider.notifier);

      // Stage all required profile data in draft
      await notifier.savePersonalDetails(
        fullName: 'Ramesh Patel',
        dateOfBirth: '1990-05-15',
        gender: 'Male',
      );
      await notifier.saveAddressAndEmergencyContact(
        fullName: 'Ramesh Patel',
        line: 'Flat 402, Sunshine Apartments',
        area: 'Indiranagar',
        city: 'Bangalore',
        pincode: '560038',
        emergencyName: 'Suresh Patel',
        emergencyPhone: '9876543210',
      );

      // Stage multiple documents
      await notifier.recordDocumentUpload(
        checkType: 'IDENTITY',
        documentId: 'doc_identity_final',
        fileName: 'aadhaar.jpg',
      );
      await notifier.recordDocumentUpload(
        checkType: 'ADDRESS',
        documentId: 'doc_address_final',
        fileName: 'utility_bill.pdf',
      );
      await notifier.recordDocumentUpload(
        checkType: 'POLICE_VERIFICATION',
        documentId: 'doc_police_final',
        fileName: 'police_verification.jpg',
      );
      await notifier.recordDocumentUpload(
        checkType: 'SKILL_CERTIFICATE',
        documentId: 'doc_skill_final',
        fileName: 'cooking_certificate.jpg',
      );

      await notifier.saveStepDraft({
        'criminalSelfDeclarationConfirmed': true,
        'roleCategoryIds': ['cat_cleaning', 'cat_cooking'],
        'areaIds': ['area_indiranagar'],
        'experienceYears': 4,
        'expectedSalary': 22000,
        'engagementPreference': 'FULL_TIME',
        'previousEmployer': {'name': 'Anita Verma', 'mobile': '9876543210'},
      });

      // Submit verification
      final submitSuccess = await notifier.submitVerification();
      expect(submitSuccess, isTrue);

      // Verifications:
      // 1. Profile submission API called
      expect(repo.submitProfileCallCount, equals(1));
      expect(repo.lastSubmittedProfileData, isNotNull);
      expect(repo.lastSubmittedProfileData!['categoryIds'], equals(['cat_cleaning', 'cat_cooking']));

      // 2. Checks submitted for every staged document
      expect(repo.submittedChecks, contains('IDENTITY'));
      expect(repo.submittedChecks, contains('ADDRESS'));
      expect(repo.submittedChecks, contains('POLICE_VERIFICATION'));
      expect(repo.submittedChecks, contains('EMERGENCY_CONTACT'));
      expect(repo.submittedChecks, contains('PREVIOUS_EMPLOYMENT'));
      expect(repo.submittedChecks, contains('SKILL_CERTIFICATE'));

      // 3. Current step moved to Step 7 (Verification Submitted)
      final finalState = container.read(onboardingStateProvider);
      expect(finalState.currentStep, equals(7));

      // 4. All documents remain in final state
      expect(finalState.documents.length, equals(4));
      expect(finalState.documents['IDENTITY']!.documentId, equals('doc_identity_final'));
      expect(finalState.documents['ADDRESS']!.documentId, equals('doc_address_final'));
      expect(finalState.documents['POLICE_VERIFICATION']!.documentId, equals('doc_police_final'));
      expect(finalState.documents['SKILL_CERTIFICATE']!.documentId, equals('doc_skill_final'));
    });
  });
}
