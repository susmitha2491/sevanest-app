import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/domain/entities/kyc_document_category.dart';

class _MockLocalDraftStorage implements LocalDraftStorage {
  Map<String, dynamic> storedDraft = {};

  @override
  Future<void> clearOnboardingDraft() async => storedDraft.clear();

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async =>
      Map<String, dynamic>.from(storedDraft);

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    storedDraft = Map<String, dynamic>.from(draft);
  }

  @override
  Future<void> setPreferredLanguage(String lang) async {}

  @override
  Future<bool> isFirstLaunchCompleted() async => true;

  @override
  Future<void> setFirstLaunchCompleted() async {}
}

class _MockOnboardingRepository implements OnboardingRepository {
  _MockOnboardingRepository({required this.draftStorage});

  final LocalDraftStorage draftStorage;

  WorkerProfileModel? mockProfile = const WorkerProfileModel(
    id: 'worker-101',
    name: 'Ramesh Patel',
    onboardingStatus: 'DRAFT',
    categoryIds: ['cat_cleaning'],
  );

  VerificationStatusModel mockVerificationStatus = const VerificationStatusModel(
    level: 'IN_PROGRESS',
    applicationStatus: 'DRAFT',
    checks: [],
  );

  final List<String> submittedChecks = [];
  final List<Map<String, dynamic>> patchedSteps = [];
  final List<String> confirmedDocumentIds = [];
  int submitProfileCallCount = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<WorkerProfileModel?> getProfile() async => mockProfile;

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
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => mockProfile ?? const WorkerProfileModel(name: 'Worker');

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {
    submitProfileCallCount++;
    mockProfile = mockProfile?.copyWith(onboardingStatus: 'SUBMITTED');
  }

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {
    patchedSteps.add(Map<String, dynamic>.from(stepData));
    if (stepData.containsKey('previousEmployer')) {
      final pe = stepData['previousEmployer'];
      mockProfile = mockProfile?.copyWith(
        previousEmployer: pe is Map<String, dynamic>
            ? PreviousEmployerModel.fromJson(pe)
            : null,
      );
    }
  }

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async {
    return DocumentUploadInstructionModel(
      documentId: 'doc_prev_emp_123',
      checkType: checkType,
      uploadUrl: 'https://storage.sevanest.com/upload/doc_prev_emp_123',
      httpMethod: 'PUT',
      contentType: contentType,
      maxBytes: 10485760,
    );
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
  Future<VerificationStatusModel> getVerificationStatus() async =>
      mockVerificationStatus;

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
  group('Previous Employment KYC Submission & CHECK_INCOMPLETE Error Fix Tests', () {
    late _MockLocalDraftStorage draftStorage;
    late _MockOnboardingRepository repo;

    setUp(() {
      draftStorage = _MockLocalDraftStorage();
      repo = _MockOnboardingRepository(draftStorage: draftStorage);
    });

    test(
      '1. Submitting verification with previousEmployer persists to PATCH /api/v1/workers/me and submits check',
      () async {
        final container = ProviderContainer(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );

        final notifier = container.read(onboardingStateProvider.notifier);

        // Populate draft with previous employer details
        await notifier.saveStepDraft({
          'previousEmployer': {
            'name': 'Anita Verma',
            'mobile': '9876543210',
          },
          'isReferenceUploaded': true,
          'referenceLetterPath': '/path/to/experience_letter.jpg',
        });

        final success = await notifier.submitVerification();
        expect(success, isTrue);

        // Assert that updateProfileStep was called with previousEmployer
        final pePatches = repo.patchedSteps.where((p) => p.containsKey('previousEmployer')).toList();
        expect(pePatches, isNotEmpty);
        expect(pePatches.first['previousEmployer']['name'], equals('Anita Verma'));
        expect(pePatches.first['previousEmployer']['mobile'], equals('9876543210'));

        // Assert that PREVIOUS_EMPLOYMENT check was submitted
        expect(repo.submittedChecks, contains('PREVIOUS_EMPLOYMENT'));
      },
    );

    test(
      '2. Submitting verification for first-time worker (isFirstTimeWorker = true) SKIPS PREVIOUS_EMPLOYMENT check',
      () async {
        final container = ProviderContainer(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );

        final notifier = container.read(onboardingStateProvider.notifier);

        // Populate draft as first-time worker
        await notifier.saveStepDraft({
          'isFirstTimeWorker': true,
          'previousEmployer': null,
        });

        final success = await notifier.submitVerification();
        expect(success, isTrue);

        // Assert that PREVIOUS_EMPLOYMENT check was NOT submitted, preventing 422 CHECK_INCOMPLETE
        expect(repo.submittedChecks, isNot(contains('PREVIOUS_EMPLOYMENT')));
      },
    );

    test(
      '3. Submitting verification without any previous employer details SKIPS PREVIOUS_EMPLOYMENT check',
      () async {
        final container = ProviderContainer(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );

        final notifier = container.read(onboardingStateProvider.notifier);

        // Draft has no employer details
        await notifier.saveStepDraft({
          'isFirstTimeWorker': false,
          'employerName': '',
          'employerMobile': '',
        });

        final success = await notifier.submitVerification();
        expect(success, isTrue);

        // Assert that PREVIOUS_EMPLOYMENT check was NOT submitted
        expect(repo.submittedChecks, isNot(contains('PREVIOUS_EMPLOYMENT')));
      },
    );

    test(
      '4. KycCategoryConfig.evaluateStatus returns SUBMITTED when draft has previousEmployer details',
      () {
        final category = KycCategoryConfig.all.firstWhere(
          (c) => c.checkType == 'PREVIOUS_EMPLOYMENT',
        );

        final status = category.evaluateStatus(
          draft: {
            'previousEmployer': {
              'name': 'Verma Household',
              'mobile': '9876543210',
            },
          },
        );

        expect(status.rawStatus, equals('SUBMITTED'));
        expect(status.statusLabel, equals('Submitted'));
        expect(status.descriptionText, contains('Employer details submitted'));
      },
    );

    test(
      '5. KycCategoryConfig.evaluateStatus returns SUBMITTED when document was uploaded in draft',
      () {
        final category = KycCategoryConfig.all.firstWhere(
          (c) => c.checkType == 'PREVIOUS_EMPLOYMENT',
        );

        final status = category.evaluateStatus(
          draft: {
            'isReferenceUploaded': true,
            'referenceLetterPath': '/path/to/ref.jpg',
          },
        );

        expect(status.rawStatus, equals('SUBMITTED'));
        expect(status.statusLabel, equals('Submitted'));
        expect(status.descriptionText, contains('Submitted — Pending review'));
      },
    );

    test(
      '6. KycCategoryConfig.evaluateStatus returns NOT_SUBMITTED when no document or employer details exist',
      () {
        final category = KycCategoryConfig.all.firstWhere(
          (c) => c.checkType == 'PREVIOUS_EMPLOYMENT',
        );

        final status = category.evaluateStatus(
          draft: {},
        );

        expect(status.rawStatus, equals('NOT_SUBMITTED'));
        expect(status.statusLabel, equals('Not Submitted'));
      },
    );
  });
}
