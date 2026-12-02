import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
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

  WorkerProfileModel? mockProfile;
  bool shouldThrowProfileNotFoundOnGet = false;
  bool shouldThrowUnrelatedNotFoundOnGet = false;
  bool shouldThrowServerErrorOnGet = false;

  bool shouldThrowProfileNotFoundOnPatch = false;
  bool shouldThrowUnrelatedNotFoundOnPatch = false;
  bool shouldThrowNetworkErrorOnPatch = false;

  int getProfileCallCount = 0;
  int createProfileCallCount = 0;
  int updateProfileStepCallCount = 0;
  int submitProfileCallCount = 0;

  String? lastCreatedName;
  Map<String, dynamic>? lastPatchedStepData;

  @override
  Future<WorkerProfileModel?> getProfile() async {
    getProfileCallCount++;
    if (shouldThrowProfileNotFoundOnGet) {
      throw const NotFoundFailure(
        message: 'Worker profile not found',
        code: 'WORKER_PROFILE_NOT_FOUND',
        statusCode: 404,
      );
    }
    if (shouldThrowUnrelatedNotFoundOnGet) {
      throw const NotFoundFailure(
        message: 'Endpoint not found',
        code: 'ROUTE_NOT_FOUND',
        statusCode: 404,
      );
    }
    if (shouldThrowServerErrorOnGet) {
      throw const ServerFailure(
        message: 'Internal server error',
        statusCode: 500,
      );
    }
    return mockProfile;
  }

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {
    createProfileCallCount++;
    lastCreatedName = name;
    // Simulate setting up profile on server
    mockProfile = WorkerProfileModel(
      name: name,
      dateOfBirth: dateOfBirth,
      gender: gender,
    );
    shouldThrowProfileNotFoundOnGet = false;
    shouldThrowProfileNotFoundOnPatch = false;
  }

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {
    updateProfileStepCallCount++;
    lastPatchedStepData = stepData;

    if (shouldThrowProfileNotFoundOnPatch) {
      // Backend returns 404 WORKER_PROFILE_NOT_FOUND if profile was never created
      if (defaultName != null || stepData['name'] != null) {
        final name = (stepData['name'] as String?) ?? defaultName ?? 'Worker';
        await createProfile(name: name);
        // After auto-creation, update succeeds
        return;
      }
      throw const NotFoundFailure(
        message: 'Worker profile not found',
        code: 'WORKER_PROFILE_NOT_FOUND',
        statusCode: 404,
      );
    }

    if (shouldThrowUnrelatedNotFoundOnPatch) {
      throw const NotFoundFailure(
        message: 'Resource not found',
        code: 'RESOURCE_NOT_FOUND',
        statusCode: 404,
      );
    }

    if (shouldThrowNetworkErrorOnPatch) {
      throw const NetworkFailure();
    }
  }

  @override
  Future<void> clearDraft() async {
    await draftStorage.clearOnboardingDraft();
  }

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async {
    return const DocumentUploadInstructionModel(
      documentId: 'photo_123',
      checkType: 'PHOTO',
      uploadUrl: 'https://storage.example.com/photo_123',
      httpMethod: 'PUT',
      contentType: 'image/jpeg',
      maxBytes: 5242880,
    );
  }

  @override
  Future<void> confirmDocumentUpload(String documentId) async {}

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async {
    return const DocumentUploadInstructionModel(
      documentId: 'doc_123',
      checkType: 'IDENTITY',
      uploadUrl: 'https://storage.example.com/doc_123',
      httpMethod: 'PUT',
      contentType: 'image/jpeg',
      maxBytes: 5242880,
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
  Future<void> submitProfileForVerification([
    Map<String, dynamic>? data,
  ]) async {
    submitProfileCallCount++;
    await draftStorage.clearOnboardingDraft();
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
  Future<VerificationStatusModel> getVerificationStatus() async {
    return const VerificationStatusModel(level: 'IN_PROGRESS', checks: []);
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async {
    return [
      {'id': 'cat_1', 'code': 'HOUSE_CLEANING', 'name': 'House Cleaning'},
      {'id': 'cat_2', 'code': 'COOKING_CHEF', 'name': 'Cooking & Chef'},
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async {
    return [
      {'id': 'area_1', 'name': 'Kukatpally', 'city': 'Hyderabad'},
      {'id': 'area_2', 'name': 'Madhapur', 'city': 'Hyderabad'},
    ];
  }

  @override
  Future<Map<String, dynamic>?> getDraft() async {
    return draftStorage.getOnboardingDraft();
  }

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {
    await draftStorage.saveOnboardingDraft(draft);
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
  }) async => mockProfile ?? const WorkerProfileModel(name: 'Test Worker');
}

void main() {
  group('Worker Profile Onboarding - Missing & Existing Profile Handling', () {
    late MockDraftStorage fakeDraftStorage;
    late FakeOnboardingRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeDraftStorage = MockDraftStorage();
      fakeRepo = FakeOnboardingRepository(draftStorage: fakeDraftStorage);
      container = ProviderContainer(
        overrides: [onboardingRepositoryProvider.overrideWithValue(fakeRepo)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test(
      '1. Existing worker profile retrieval loads profile normally without creating duplicates',
      () async {
        fakeRepo.mockProfile = const WorkerProfileModel(
          name: 'Ramesh Kumar',
          address: WorkerAddressModel(
            line: 'Flat 102',
            area: 'Kukatpally',
            city: 'Hyderabad',
            pincode: '500072',
          ),
        );

        final notifier = container.read(onboardingStateProvider.notifier);
        await notifier.loadInitialProgress();

        final state = container.read(onboardingStateProvider);
        expect(state.profile, isNotNull);
        expect(state.profile!.name, equals('Ramesh Kumar'));
        expect(state.profile!.address?.city, equals('Hyderabad'));
        expect(state.errorMessage, isNull);
        expect(fakeRepo.createProfileCallCount, equals(0));
      },
    );

    test(
      '2. New worker receiving WORKER_PROFILE_NOT_FOUND (404) is treated as a new worker, not an error',
      () async {
        fakeRepo.shouldThrowProfileNotFoundOnGet = true;

        final notifier = container.read(onboardingStateProvider.notifier);
        await notifier.loadInitialProgress();

        final state = container.read(onboardingStateProvider);
        // Profile is null representing a new worker without an initial profile row
        expect(state.profile, isNull);
        // Must not register as an unhandled application failure
        expect(state.errorMessage, isNull);
        expect(state.isLoading, isFalse);
      },
    );

    test(
      '3. Distinguishes WORKER_PROFILE_NOT_FOUND from unrelated 404 responses',
      () async {
        fakeRepo.shouldThrowUnrelatedNotFoundOnGet = true;

        final notifier = container.read(onboardingStateProvider.notifier);
        await notifier.loadInitialProgress();

        final state = container.read(onboardingStateProvider);
        // Unrelated 404 must trigger error message
        expect(state.errorMessage, isNotNull);
        expect(state.errorMessage, contains('Endpoint not found'));
      },
    );

    test(
      '4. Profile creation using documented endpoint (POST /api/v1/workers/me) for new worker',
      () async {
        fakeRepo.shouldThrowProfileNotFoundOnGet = true;

        final notifier = container.read(onboardingStateProvider.notifier);
        await notifier.loadInitialProgress();

        // Submit step 3 with worker details
        final success = await notifier.saveAddressAndEmergencyContact(
          fullName: 'Sunita Devi',
          line: '12-3-45',
          area: 'Madhapur',
          city: 'Hyderabad',
          pincode: '500081',
          emergencyName: 'Rajesh',
          emergencyPhone: '9876543210',
        );

        expect(success, isTrue);
        expect(fakeRepo.createProfileCallCount, equals(1));
        expect(fakeRepo.lastCreatedName, equals('Sunita Devi'));
        expect(fakeRepo.updateProfileStepCallCount, equals(1));

        final state = container.read(onboardingStateProvider);
        expect(state.currentStep, equals(4));
        expect(state.errorMessage, isNull);
      },
    );

    test(
      '5. Editing an existing profile does not create duplicate profiles',
      () async {
        fakeRepo.mockProfile = const WorkerProfileModel(
          name: 'Ramesh Kumar',
          address: WorkerAddressModel(
            line: 'Flat 102',
            area: 'Kukatpally',
            city: 'Hyderabad',
            pincode: '500072',
          ),
        );

        final notifier = container.read(onboardingStateProvider.notifier);
        await notifier.loadInitialProgress();

        // Edit address on existing profile
        final success = await notifier.saveAddressAndEmergencyContact(
          fullName: 'Ramesh Kumar',
          line: 'Plot 45',
          area: 'Hitec City',
          city: 'Hyderabad',
          pincode: '500081',
          emergencyName: 'Pooja Kumar',
          emergencyPhone: '9876543211',
        );

        expect(success, isTrue);
        // createProfile must NOT be called for an existing profile
        expect(fakeRepo.createProfileCallCount, equals(0));
        expect(fakeRepo.updateProfileStepCallCount, equals(1));
      },
    );

    test(
      '6. Preserves form values in local draft when an API error occurs',
      () async {
        fakeRepo.shouldThrowNetworkErrorOnPatch = true;

        final notifier = container.read(onboardingStateProvider.notifier);

        final success = await notifier.saveAddressAndEmergencyContact(
          fullName: 'Anil Verma',
          line: 'House 99',
          area: 'Gachibowli',
          city: 'Hyderabad',
          pincode: '500032',
          emergencyName: 'Meena',
          emergencyPhone: '9123456789',
        );

        expect(success, isFalse);

        final state = container.read(onboardingStateProvider);
        // User input is preserved in draftData
        expect(state.draftData['name'], equals('Anil Verma'));
        expect(state.draftData['address']['line'], equals('House 99'));
        expect(state.draftData['address']['pincode'], equals('500032'));
        expect(state.draftData['emergencyContact']['name'], equals('Meena'));

        // Check SharedPreferences draft storage persistence
        final draft = await fakeDraftStorage.getOnboardingDraft();
        expect(draft?['name'], equals('Anil Verma'));
        expect(draft?['address']?['area'], equals('Gachibowli'));

        // Clean user-facing error message, no technical exception dump
        expect(state.errorMessage, isNotNull);
        expect(state.errorMessage, contains('No internet connection'));
        expect(state.errorMessage, isNot(contains('NotFoundFailure(')));
        expect(state.errorMessage, isNot(contains('statusCode:')));
      },
    );

    test(
      '7. Automatic profile recovery when backend PATCH returns WORKER_PROFILE_NOT_FOUND',
      () async {
        fakeRepo.shouldThrowProfileNotFoundOnPatch = true;

        final notifier = container.read(onboardingStateProvider.notifier);
        // New profile with no in-memory profile
        final success = await notifier.saveAddressAndEmergencyContact(
          fullName: 'Kavita Sharma',
          line: 'Road No 1',
          area: 'Banjara Hills',
          city: 'Hyderabad',
          pincode: '500034',
          emergencyName: 'Rohan Sharma',
          emergencyPhone: '9876543210',
        );

        expect(success, isTrue);
        expect(fakeRepo.createProfileCallCount, greaterThanOrEqualTo(1));
        expect(fakeRepo.lastCreatedName, equals('Kavita Sharma'));

        final state = container.read(onboardingStateProvider);
        expect(state.currentStep, equals(4));
      },
    );

    test(
      '8. Prevents duplicate submissions while request is in loading state',
      () async {
        final notifier = container.read(onboardingStateProvider.notifier);

        // Start first save
        final future1 = notifier.saveAddressAndEmergencyContact(
          fullName: 'Ramesh',
          line: '1',
          area: 'A',
          city: 'C',
          pincode: '500001',
          emergencyName: 'E',
          emergencyPhone: '9000000000',
        );

        // Attempt second duplicate call while state is loading
        final duplicateResult = await notifier.saveAddressAndEmergencyContact(
          fullName: 'Ramesh',
          line: '1',
          area: 'A',
          city: 'C',
          pincode: '500001',
          emergencyName: 'E',
          emergencyPhone: '9000000000',
        );

        expect(duplicateResult, isFalse);
        final result1 = await future1;
        expect(result1, isTrue);
      },
    );

    test(
      '13. saveRolesAndLanguages persists categories, ISO language codes, and experience correctly',
      () async {
        final notifier = container.read(onboardingStateProvider.notifier);
        final success = await notifier.saveRolesAndLanguages(
          roleCategoryIds: ['cat_1'],
          languageCodes: ['hi', 'en'],
          experienceYears: 4,
          preferredLanguageCode: 'hi',
        );

        expect(success, isTrue);
        final state = container.read(onboardingStateProvider);
        expect(state.currentStep, equals(6));
        expect(state.draftData['roleCategoryIds'], equals(['cat_1']));
        expect(state.draftData['languages'], equals(['hi', 'en']));
        expect(state.draftData['experienceYears'], equals(4));
      },
    );

    test(
      '14. savePreferences persists expectedSalary, engagementPreference, areaIds, and timeWindows correctly',
      () async {
        final notifier = container.read(onboardingStateProvider.notifier);
        final success = await notifier.savePreferences(
          engagementPreference: 'FULL_TIME',
          expectedSalary: 20000,
          areaIds: ['area_1', 'area_2'],
          timeWindows: [
            {'start': '08:00', 'end': '18:00'},
          ],
        );

        expect(success, isTrue);
        final state = container.read(onboardingStateProvider);
        expect(state.draftData['expectedSalary'], equals(20000));
        expect(state.draftData['engagementPreference'], equals('FULL_TIME'));
        expect(state.draftData['areaIds'], equals(['area_1', 'area_2']));
        expect(
          state.draftData['timeWindows'],
          equals([
            {'start': '08:00', 'end': '18:00'},
          ]),
        );
      },
    );
  });

  group('OnboardingRepositoryImpl - Direct HTTP Client Tests', () {
    late MockDraftStorage fakeDraftStorage;

    setUp(() {
      fakeDraftStorage = MockDraftStorage();
    });

    test(
      'OnboardingRepositoryImpl.getProfile returns null on WORKER_PROFILE_NOT_FOUND 404',
      () async {
        final mockClient = MockHttpClient((request) async {
          if (request.url.path.contains('/api/v1/workers/me')) {
            return http.Response(
              '{"statusCode": 404, "code": "WORKER_PROFILE_NOT_FOUND", "message": "Worker profile not found"}',
              404,
            );
          }
          return http.Response('{"message": "Not Found"}', 404);
        });

        final apiClient = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: apiClient,
          draftStorage: fakeDraftStorage,
        );

        final profile = await repo.getProfile();
        expect(profile, isNull);
      },
    );

    test('OnboardingRepositoryImpl.getProfile rethrows unrelated 404', () async {
      final mockClient = MockHttpClient((request) async {
        return http.Response(
          '{"statusCode": 404, "code": "RESOURCE_NOT_FOUND", "message": "Custom resource not found"}',
          404,
        );
      });

      final apiClient = ApiClient(
        tokenStorage: FakeTokenStorage(),
        httpClient: mockClient,
      );
      final repo = OnboardingRepositoryImpl(
        apiClient: apiClient,
        draftStorage: fakeDraftStorage,
      );

      expect(
        () => repo.getProfile(),
        throwsA(
          isA<NotFoundFailure>().having(
            (e) => e.code,
            'code',
            'RESOURCE_NOT_FOUND',
          ),
        ),
      );
    });

    test(
      'OnboardingRepositoryImpl.createProfile treats 409 Conflict as safe success',
      () async {
        final mockClient = MockHttpClient((request) async {
          if (request.url.path.contains('/api/v1/workers/me') &&
              request.method == 'POST') {
            return http.Response(
              '{"statusCode": 409, "code": "PROFILE_ALREADY_EXISTS", "message": "Profile already exists"}',
              409,
            );
          }
          return http.Response('', 200);
        });

        final apiClient = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: apiClient,
          draftStorage: fakeDraftStorage,
        );

        // Should complete normally without throwing exception
        await repo.createProfile(name: 'Ramesh');
      },
    );

    test(
      'OnboardingRepositoryImpl.updateProfileStep automatically creates profile on 404 WORKER_PROFILE_NOT_FOUND',
      () async {
        int patchAttempts = 0;
        bool createProfileCalled = false;

        final mockClient = MockHttpClient((request) async {
          if (request.url.path.contains('/api/v1/workers/me')) {
            if (request.method == 'POST') {
              createProfileCalled = true;
              return http.Response(
                '{"id": "worker_01", "name": "Deepa Rao"}',
                201,
              );
            }
            if (request.method == 'PATCH') {
              patchAttempts++;
              if (patchAttempts == 1) {
                return http.Response(
                  '{"statusCode": 404, "code": "WORKER_PROFILE_NOT_FOUND", "message": "Worker profile not found"}',
                  404,
                );
              }
              return http.Response(
                '{"id": "worker_01", "name": "Deepa Rao"}',
                200,
              );
            }
          }
          return http.Response('', 200);
        });

        final apiClient = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: apiClient,
          draftStorage: fakeDraftStorage,
        );

        await repo.updateProfileStep({
          'address': {'line': '123 Main St'},
        }, defaultName: 'Deepa Rao');

        expect(createProfileCalled, isTrue);
        expect(patchAttempts, equals(2));
      },
    );

    test(
      'OnboardingRepositoryImpl.requestDocumentUpload automatically creates profile on 404 WORKER_PROFILE_NOT_FOUND',
      () async {
        int uploadAttempts = 0;
        bool createProfileCalled = false;

        final mockClient = MockHttpClient((request) async {
          if (request.url.path == '/api/v1/workers/me' &&
              request.method == 'POST') {
            createProfileCalled = true;
            return http.Response('{"id": "worker_01", "name": "Worker"}', 201);
          }
          if (request.url.path.contains(
            '/verification/checks/IDENTITY/documents',
          )) {
            uploadAttempts++;
            if (uploadAttempts == 1) {
              return http.Response(
                '{"statusCode": 404, "code": "WORKER_PROFILE_NOT_FOUND", "message": "Worker profile not found"}',
                404,
              );
            }
            return http.Response(
              '{"documentId": "doc_1", "checkType": "IDENTITY", "uploadUrl": "https://upload.example.com", "httpMethod": "PUT", "contentType": "image/jpeg", "maxBytes": 5000000}',
              201,
            );
          }
          return http.Response('', 200);
        });

        final apiClient = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: apiClient,
          draftStorage: fakeDraftStorage,
        );

        final instruction = await repo.requestDocumentUpload(
          checkType: 'IDENTITY',
          contentType: 'image/jpeg',
          sizeBytes: 1024,
        );

        expect(createProfileCalled, isTrue);
        expect(uploadAttempts, equals(2));
        expect(instruction.documentId, equals('doc_1'));
      },
    );

    test(
      'OnboardingRepositoryImpl.requestPhotoUpload automatically creates profile on 404 WORKER_PROFILE_NOT_FOUND',
      () async {
        int photoAttempts = 0;
        bool createProfileCalled = false;

        final mockClient = MockHttpClient((request) async {
          if (request.url.path == '/api/v1/workers/me' &&
              request.method == 'POST') {
            createProfileCalled = true;
            return http.Response('{"id": "worker_01", "name": "Worker"}', 201);
          }
          if (request.url.path == '/api/v1/workers/me/photo') {
            photoAttempts++;
            if (photoAttempts == 1) {
              return http.Response(
                '{"statusCode": 404, "code": "WORKER_PROFILE_NOT_FOUND", "message": "Worker profile not found"}',
                404,
              );
            }
            return http.Response(
              '{"photoId": "photo_1", "upload": {"url": "https://upload.example.com", "method": "PUT", "contentType": "image/jpeg", "maxBytes": 5000000}}',
              201,
            );
          }
          return http.Response('', 200);
        });

        final apiClient = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: apiClient,
          draftStorage: fakeDraftStorage,
        );

        final instruction = await repo.requestPhotoUpload(
          contentType: 'image/jpeg',
          sizeBytes: 2048,
        );

        expect(createProfileCalled, isTrue);
        expect(photoAttempts, equals(2));
        expect(instruction.documentId, equals('photo_1'));
      },
    );

    test(
      'OnboardingRepositoryImpl.setCriminalDeclaration automatically creates profile on 404 WORKER_PROFILE_NOT_FOUND',
      () async {
        int declarationAttempts = 0;
        bool createProfileCalled = false;

        final mockClient = MockHttpClient((request) async {
          if (request.url.path == '/api/v1/workers/me' &&
              request.method == 'POST') {
            createProfileCalled = true;
            return http.Response('{"id": "worker_01", "name": "Worker"}', 201);
          }
          if (request.url.path == '/api/v1/workers/me/criminal-declaration') {
            declarationAttempts++;
            if (declarationAttempts == 1) {
              return http.Response(
                '{"statusCode": 404, "code": "WORKER_PROFILE_NOT_FOUND", "message": "Worker profile not found"}',
                404,
              );
            }
            return http.Response(
              '{"id": "worker_01", "name": "Worker", "criminalDeclaration": {"hasCriminalRecord": false, "accepted": true, "acceptedAt": "2026-10-23T00:00:00Z"}}',
              200,
            );
          }
          return http.Response('', 200);
        });

        final apiClient = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: apiClient,
          draftStorage: fakeDraftStorage,
        );

        final profile = await repo.setCriminalDeclaration(
          hasCriminalRecord: false,
          accepted: true,
        );

        expect(createProfileCalled, isTrue);
        expect(declarationAttempts, equals(2));
        expect(profile.criminalDeclaration?.acceptedAt, isNotEmpty);
      },
    );

    test(
      '15. ApiClient formats 422 PROFILE_INCOMPLETE with missing fields into clear user-friendly message',
      () async {
        final mockClient = MockHttpClient((request) async {
          return http.Response(
            '{"code":"PROFILE_INCOMPLETE","message":"Profile is not complete","missing":["categories","expectedSalary","areaIds"]}',
            422,
            headers: {'content-type': 'application/json'},
          );
        });

        final client = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );

        try {
          await client.post('/api/v1/workers/me/submit', requiresAuth: true);
          fail('Should throw ValidationFailure');
        } catch (e) {
          expect(e, isA<ValidationFailure>());
          final failure = e as ValidationFailure;
          expect(failure.statusCode, equals(422));
          expect(failure.code, equals('PROFILE_INCOMPLETE'));
          expect(
            failure.message,
            contains('Missing: categories, expectedSalary, areaIds'),
          );
        }
      },
    );

    test(
      '16. OnboardingRepositoryImpl parses wrapped data and categories envelopes',
      () async {
        final mockClient = MockHttpClient((request) async {
          if (request.url.path.contains('/api/v1/service-categories')) {
            return http.Response(
              '{"data":[{"id":"cat_001","code":"CLEANING","name":"House Cleaning"}]}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path.contains('/api/v1/service-areas')) {
            return http.Response(
              '{"data":[{"id":"area_001","name":"Kukatpally","city":"Hyderabad"}]}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 200);
        });

        final client = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: client,
          draftStorage: fakeDraftStorage,
        );

        final categories = await repo.getServiceCategories();
        expect(categories, isNotEmpty);
        expect(categories.first['id'], equals('cat_001'));
        expect(categories.first['name'], equals('House Cleaning'));

        final areas = await repo.getServiceAreas();
        expect(areas, isNotEmpty);
        expect(areas.first['id'], equals('area_001'));
        expect(areas.first['name'], equals('Kukatpally'));
      },
    );

    test(
      '17. submitVerification runs multi-layer sync ensuring categories, areas, experience, and timeWindows are committed',
      () async {
        final calls = <String>[];

        final mockClient = MockHttpClient((request) async {
          final path = request.url.path;
          calls.add('${request.method} $path');

          if (path.endsWith('/api/v1/workers/me') && request.method == 'GET') {
            return http.Response('{"id":"w1","name":"Worker"}', 200);
          }
          if (path.endsWith('/api/v1/workers/me/categories')) {
            return http.Response('{"success":true}', 200);
          }
          if (path.endsWith('/api/v1/workers/me/availability')) {
            return http.Response('{"success":true}', 200);
          }
          if (path.endsWith('/api/v1/workers/me') &&
              request.method == 'PATCH') {
            return http.Response('{"success":true}', 200);
          }
          if (path.endsWith('/api/v1/workers/me/submit')) {
            return http.Response('{"success":true}', 200);
          }
          if (path.endsWith('/api/v1/workers/me/verification')) {
            return http.Response('{"level":"IN_PROGRESS","checks":[]}', 200);
          }
          if (path.contains('/api/v1/service-categories')) {
            return http.Response('{"data":[{"id":"cat_01"}]}', 200);
          }
          if (path.contains('/api/v1/service-areas')) {
            return http.Response('{"data":[{"id":"area_01"}]}', 200);
          }
          return http.Response('{}', 200);
        });

        final client = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final realRepo = OnboardingRepositoryImpl(
          apiClient: client,
          draftStorage: fakeDraftStorage,
        );

        final localContainer = ProviderContainer(
          overrides: [onboardingRepositoryProvider.overrideWithValue(realRepo)],
        );

        // Prepopulate draft without categories or areas to verify automatic resolution
        await fakeDraftStorage.saveOnboardingDraft({
          'experienceYears': 3,
          'expectedSalary': 18000,
        });

        final notifier = localContainer.read(onboardingStateProvider.notifier);
        await notifier.loadInitialProgress();

        final success = await notifier.submitVerification();
        expect(success, isTrue);
        expect(calls, contains('PUT /api/v1/workers/me/categories'));
        expect(calls, contains('PATCH /api/v1/workers/me/availability'));
        expect(calls, contains('PATCH /api/v1/workers/me'));
        expect(calls, contains('POST /api/v1/workers/me/submit'));

        localContainer.dispose();
      },
    );

    test(
      '18. Image and KYC document metadata persists across draft saves and loadInitialProgress',
      () async {
        final mockClient = MockHttpClient((request) async {
          return http.Response('{}', 200);
        });
        final client = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: client,
          draftStorage: fakeDraftStorage,
        );

        final localContainer = ProviderContainer(
          overrides: [onboardingRepositoryProvider.overrideWithValue(repo)],
        );

        final notifier = localContainer.read(onboardingStateProvider.notifier);

        // Save Step 1 photo draft
        await notifier.saveStepDraft({
          'profilePhotoPath': '/storage/emulated/0/DCIM/photo.jpg',
          'profilePhotoName': 'photo.jpg',
          'profilePhotoConfirmed': true,
        }, nextStep: 2);

        var state = localContainer.read(onboardingStateProvider);
        expect(state.currentStep, equals(2));
        expect(
          state.draftData['profilePhotoPath'],
          equals('/storage/emulated/0/DCIM/photo.jpg'),
        );

        // Save Step 2 KYC draft
        await notifier.saveStepDraft({
          'isAadhaarUploaded': true,
          'aadhaarStatus': 'Uploaded & Confirmed',
          'aadhaarFileName': 'aadhaar_front.jpg',
          'aadhaarDocId': 'doc_aadhaar_001',
          'isAddressProofUploaded': true,
          'addressProofStatus': 'Uploaded & Confirmed',
          'addressProofFileName': 'utility_bill.pdf',
          'addressProofDocId': 'doc_addr_002',
        }, nextStep: 3);

        state = localContainer.read(onboardingStateProvider);
        expect(state.currentStep, equals(3));
        expect(state.draftData['isAadhaarUploaded'], isTrue);
        expect(state.draftData['aadhaarDocId'], equals('doc_aadhaar_001'));

        // Navigate back to Step 1
        notifier.goToStep(1);
        state = localContainer.read(onboardingStateProvider);
        expect(state.currentStep, equals(1));
        // Verify photo path and KYC flags were NOT cleared
        expect(
          state.draftData['profilePhotoPath'],
          equals('/storage/emulated/0/DCIM/photo.jpg'),
        );
        expect(state.draftData['isAadhaarUploaded'], isTrue);

        // Simulate app restart / reload initial progress
        await notifier.loadInitialProgress();
        state = localContainer.read(onboardingStateProvider);
        expect(state.photoPath, equals('/storage/emulated/0/DCIM/photo.jpg'));
        expect(state.draftData['profilePhotoName'], equals('photo.jpg'));
        expect(state.draftData['aadhaarFileName'], equals('aadhaar_front.jpg'));

        localContainer.dispose();
      },
    );

    test(
      '19. KYC document state restores from backend verification checks when available',
      () async {
        final mockClient = MockHttpClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/api/v1/workers/me/verification')) {
            return http.Response(
              '{"level":"IN_PROGRESS","checks":[{"checkType":"IDENTITY","status":"SUBMITTED","required":true},{"checkType":"ADDRESS","status":"APPROVED","required":false}]}',
              200,
            );
          }
          return http.Response('{}', 200);
        });
        final client = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: client,
          draftStorage: fakeDraftStorage,
        );

        final status = await repo.getVerificationStatus();
        expect(status.checks.length, equals(2));
        expect(
          status.checks.any(
            (c) => c.checkType == 'IDENTITY' && c.status == 'SUBMITTED',
          ),
          isTrue,
        );
        expect(
          status.checks.any(
            (c) => c.checkType == 'ADDRESS' && c.status == 'APPROVED',
          ),
          isTrue,
        );
      },
    );

    test(
      '20. updateRoles and updateAvailability send clean payloads without conflicting duplicate keys',
      () async {
        final sentBodies = <String, dynamic>{};

        final mockClient = MockHttpClient((request) async {
          final path = request.url.path;
          if (request is http.Request && request.body.isNotEmpty) {
            sentBodies[path] = request.body;
          }
          return http.Response('{"success":true}', 200);
        });

        final client = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: mockClient,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: client,
          draftStorage: fakeDraftStorage,
        );

        await repo.updateRoles(['cat_10', 'cat_20']);
        final rolesBody = sentBodies['/api/v1/workers/me/categories'];
        expect(rolesBody, contains('"categoryIds":["cat_10","cat_20"]'));
        expect(rolesBody, isNot(contains('"categories":')));

        await repo.updateAvailability(
          engagementPreference: 'PART_TIME',
          areaIds: ['area_abc'],
          timeWindows: [
            {'start': '09:00', 'end': '17:00'},
          ],
        );
        final availBody = sentBodies['/api/v1/workers/me/availability'];
        expect(availBody, contains('"areaIds":["area_abc"]'));
        expect(availBody, isNot(contains('"areas":')));

        await repo.updateProfileStep({
          'experienceMonths': 36,
          'languages': ['en'],
        });
        final profileBody = sentBodies['/api/v1/workers/me'];
        expect(profileBody, contains('"experienceMonths":36'));
        expect(profileBody, isNot(contains('"categories":')));
        expect(profileBody, isNot(contains('"areas":')));
      },
    );

    group('Category and Area Contract Regression Tests', () {
      test(
        '1. Category lookup succeeds and selected categories persist',
        () async {
          final requestedUris = <Uri>[];
          final client = MockHttpClient((request) async {
            requestedUris.add(request.url);
            if (request.url.path == '/api/v1/service-categories') {
              return http.Response(
                '{"success":true,"data":[{"id":"cat_clean_1","name":"House Cleaning"}]}',
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (request.url.path == '/api/v1/workers/me/categories') {
              return http.Response(
                '{"success":true}',
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return http.Response('{"error":"not found"}', 404);
          });

          final apiClient = ApiClient(
            tokenStorage: FakeTokenStorage(),
            httpClient: client,
          );
          final repo = OnboardingRepositoryImpl(
            apiClient: apiClient,
            draftStorage: MockDraftStorage(),
          );

          final categories = await repo.getServiceCategories();
          expect(categories, hasLength(1));
          expect(categories.first['id'], equals('cat_clean_1'));
          // Verify URL was clean without encoded %3F
          expect(
            requestedUris.first.path,
            equals('/api/v1/service-categories'),
          );
          expect(requestedUris.first.queryParameters['limit'], equals('50'));

          await expectLater(repo.updateRoles(['cat_clean_1']), completes);
        },
      );

      test('2. Area lookup succeeds and both selected areas persist', () async {
        final requestedUris = <Uri>[];
        final client = MockHttpClient((request) async {
          requestedUris.add(request.url);
          if (request.url.path == '/api/v1/service-areas') {
            return http.Response(
              '{"success":true,"data":[{"id":"area_101","name":"Kukatpally"},{"id":"area_102","name":"Madhapur"}]}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/v1/workers/me/availability') {
            return http.Response(
              '{"success":true}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{"error":"not found"}', 404);
        });

        final apiClient = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: client,
        );
        final repo = OnboardingRepositoryImpl(
          apiClient: apiClient,
          draftStorage: MockDraftStorage(),
        );

        final areas = await repo.getServiceAreas();
        expect(areas, hasLength(2));
        expect(requestedUris.first.path, equals('/api/v1/service-areas'));
        expect(requestedUris.first.queryParameters['limit'], equals('50'));

        await expectLater(
          repo.updateAvailability(areaIds: ['area_101', 'area_102']),
          completes,
        );
      });

      test(
        '3. Either lookup returns 404 and throws cleanly instead of returning empty list',
        () async {
          final client = MockHttpClient((request) async {
            return http.Response(
              '{"error":"Not Found"}',
              404,
              headers: {'content-type': 'application/json'},
            );
          });

          final apiClient = ApiClient(
            tokenStorage: FakeTokenStorage(),
            httpClient: client,
          );
          final repo = OnboardingRepositoryImpl(
            apiClient: apiClient,
            draftStorage: MockDraftStorage(),
          );

          expect(
            () => repo.getServiceCategories(),
            throwsA(isA<NotFoundFailure>()),
          );
          expect(() => repo.getServiceAreas(), throwsA(isA<NotFoundFailure>()));
        },
      );

      test(
        '4. A persistence request fails and submission cannot proceed',
        () async {
          final draftStorage = MockDraftStorage();
          final brokenRepo = _FailingAvailabilityRepo(
            draftStorage: draftStorage,
          );

          final container = ProviderContainer(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(brokenRepo),
            ],
          );
          addTearDown(container.dispose);

          final notifier = container.read(onboardingStateProvider.notifier);
          await notifier.saveStepDraft({
            'name': 'Test Worker',
            'roleCategoryIds': ['cat_1'],
            'areaIds': ['area_1'],
          });

          final success = await notifier.submitVerification();
          expect(success, isFalse);
          expect(brokenRepo.submitProfileCallCount, equals(0));
          expect(
            container.read(onboardingStateProvider).errorMessage,
            contains('Failed to persist availability'),
          );
        },
      );

      test(
        '5. Submission cannot continue with empty categories or areas',
        () async {
          final draftStorage = MockDraftStorage();
          final emptyRepo = _EmptyLookupRepo(draftStorage: draftStorage);

          final container = ProviderContainer(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(emptyRepo),
            ],
          );
          addTearDown(container.dispose);

          final notifier = container.read(onboardingStateProvider.notifier);
          // Draft has no categoryIds or areaIds
          await notifier.saveStepDraft({'name': 'Test Worker'});

          final success = await notifier.submitVerification();
          expect(success, isFalse);
          expect(emptyRepo.submitProfileCallCount, equals(0));
          expect(
            container.read(onboardingStateProvider).errorMessage,
            isNotNull,
          );
        },
      );

      test(
        '6. A retry preserves the selections and can complete successfully',
        () async {
          final draftStorage = MockDraftStorage();
          final recoverableRepo = _RecoverableRepo(draftStorage: draftStorage);

          final container = ProviderContainer(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(recoverableRepo),
            ],
          );
          addTearDown(container.dispose);

          final notifier = container.read(onboardingStateProvider.notifier);
          await notifier.saveStepDraft({
            'name': 'Worker Retry',
            'roleCategoryIds': ['cat_1', 'cat_2'],
            'areaIds': ['area_1', 'area_2'],
          });

          // First attempt fails on categories update
          recoverableRepo.failCategories = true;
          final firstAttempt = await notifier.submitVerification();
          expect(firstAttempt, isFalse);
          expect(recoverableRepo.submitProfileCallCount, equals(0));

          // Draft state is preserved
          final draft = container.read(onboardingStateProvider).draftData;
          expect(draft['roleCategoryIds'], equals(['cat_1', 'cat_2']));
          expect(draft['areaIds'], equals(['area_1', 'area_2']));

          // Retry succeeds
          recoverableRepo.failCategories = false;
          final secondAttempt = await notifier.submitVerification();
          expect(secondAttempt, isTrue);
          expect(recoverableRepo.submitProfileCallCount, equals(1));
        },
      );
    });
  });
}

class _FailingAvailabilityRepo extends FakeOnboardingRepository {
  _FailingAvailabilityRepo({required super.draftStorage});

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {
    throw const ServerFailure(
      message: 'Failed to persist availability',
      statusCode: 500,
    );
  }
}

class _EmptyLookupRepo extends FakeOnboardingRepository {
  _EmptyLookupRepo({required super.draftStorage});

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      [];
}

class _RecoverableRepo extends FakeOnboardingRepository {
  _RecoverableRepo({required super.draftStorage});

  bool failCategories = false;

  @override
  Future<void> updateRoles(List<String> categoryIds) async {
    if (failCategories) {
      throw const NetworkFailure(message: 'Network issue saving roles');
    }
  }
}

class FakeTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'dummy_token';

  @override
  Future<String?> getRefreshToken() async => 'dummy_refresh';

  @override
  Future<String?> getWorkerId() async => 'worker_01';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class MockHttpClient extends http.BaseClient {
  MockHttpClient(this._handler);

  final Future<http.Response> Function(http.BaseRequest request) _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _handler(request);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
    );
  }
}
