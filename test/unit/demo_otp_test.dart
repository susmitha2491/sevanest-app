import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class FakeAuthRepository implements AuthRepository {
  bool shouldThrowSmsNotConfigured = false;
  bool shouldThrowOtherError = false;
  bool shouldSucceedOtpRequest = true;
  bool shouldSucceedVerify = true;
  bool returnEmptyTokens = false;

  String? requestedMobile;
  String? verifiedMobile;
  String? verifiedOtp;
  int verifyOtpCallCount = 0;
  int requestOtpCallCount = 0;

  @override
  Future<void> requestOtp({required String mobile}) async {
    requestOtpCallCount++;
    requestedMobile = mobile;
    if (shouldThrowSmsNotConfigured) {
      throw const ServerFailure(
        message: 'SMS provider is currently unconfigured',
        code: 'SMS_NOT_CONFIGURED',
        statusCode: 503,
      );
    }
    if (shouldThrowOtherError) {
      throw const ServerFailure(
        message: 'Internal server error',
        statusCode: 500,
      );
    }
    if (shouldSucceedOtpRequest) {
      return;
    }
  }

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async {
    verifyOtpCallCount++;
    verifiedMobile = mobile;
    verifiedOtp = otp;

    if (returnEmptyTokens) {
      return const AuthSession(
        accessToken: '',
        refreshToken: '',
        workerId: 'worker_001',
      );
    }

    if (shouldSucceedVerify) {
      return const AuthSession(
        accessToken: 'staging_access_token_xyz',
        refreshToken: 'staging_refresh_token_abc',
        workerId: 'worker_001',
      );
    }

    throw const ValidationFailure(
      message: 'The OTP has expired or is invalid. Please request a new one.',
      code: 'OTP_EXPIRED',
    );
  }

  @override
  Future<void> logout() async {}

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
        userId: 'u_1',
        status: 'REQUESTED',
        requestedAt: '2026-10-22T00:00:00Z',
      );
  @override
  Future<DeletionRequestModel?> getAccountDeletionStatus() async => null;
  @override
  Future<void> cancelAccountDeletion() async {}

  @override
  Future<AuthSession?> restoreSession() async => null;
}

class FakeOnboardingRepository implements OnboardingRepository {
  WorkerProfileModel? mockProfile;
  VerificationStatusModel? mockStatus;
  Map<String, dynamic>? mockDraft;
  bool shouldThrowProfileNotFound = false;
  bool shouldThrowProfileServerError = false;

  @override
  Future<WorkerProfileModel?> getProfile() async {
    if (shouldThrowProfileNotFound) {
      throw const NotFoundFailure(
        message: 'Profile not found',
        code: 'WORKER_PROFILE_NOT_FOUND',
      );
    }
    if (shouldThrowProfileServerError) {
      throw const ServerFailure(
        message: 'Failed to fetch worker profile from backend',
        statusCode: 500,
      );
    }
    return mockProfile;
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async {
    return mockStatus ??
        const VerificationStatusModel(
          level: 'NOT_STARTED',
          requiredChecks: [],
          checks: [],
        );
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
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async => const DocumentUploadInstructionModel(
    documentId: 'p1',
    checkType: 'PHOTO',
    uploadUrl: '',
    httpMethod: 'PUT',
    contentType: '',
    maxBytes: 100,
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
    documentId: 'd1',
    checkType: 'IDENTITY',
    uploadUrl: '',
    httpMethod: 'PUT',
    contentType: '',
    maxBytes: 100,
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
  Future<void> submitProfileForVerification([
    Map<String, dynamic>? data,
  ]) async {}
  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => mockProfile ?? const WorkerProfileModel(name: 'Test Worker');
}

void main() {
  group('Staging Demo OTP Authentication Flow', () {
    late ProviderContainer container;
    late FakeAuthRepository fakeAuthRepo;

    setUp(() {
      fakeAuthRepo = FakeAuthRepository();
      container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(fakeAuthRepo)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test(
      '1. Requests OTP through backend and captures mobile number',
      () async {
        final success = await container
            .read(authStateProvider.notifier)
            .sendOtp('9876543210');

        expect(success, isTrue);
        expect(fakeAuthRepo.requestOtpCallCount, 1);
        expect(fakeAuthRepo.requestedMobile, '9876543210');

        final state = container.read(authStateProvider);
        expect(state.pendingMobile, '9876543210');
        expect(state.status, AuthStatus.unauthenticated);
        expect(state.errorMessage, isNull);
      },
    );

    test(
      '2. 503 SMS_NOT_CONFIGURED returns clear recoverable error without bypassing backend',
      () async {
        fakeAuthRepo.shouldThrowSmsNotConfigured = true;

        final success = await container
            .read(authStateProvider.notifier)
            .sendOtp('9876543210');

        expect(success, isFalse);
        expect(fakeAuthRepo.requestOtpCallCount, 1);

        final state = container.read(authStateProvider);
        expect(state.status, AuthStatus.unauthenticated);
        expect(state.session, isNull);
        expect(
          state.errorMessage,
          contains(
            'SMS service is not configured and staging demo OTP is not yet enabled',
          ),
        );
      },
    );

    test(
      '3. General server error during requestOtp returns false and preserves error message',
      () async {
        fakeAuthRepo.shouldThrowOtherError = true;

        final success = await container
            .read(authStateProvider.notifier)
            .sendOtp('9876543210');

        expect(success, isFalse);
        final state = container.read(authStateProvider);
        expect(state.errorMessage, contains('Internal server error'));
      },
    );

    test(
      '4. verifyOtp ALWAYS calls backend endpoint with any entered 6-digit code',
      () async {
        // Step A: Send OTP
        await container.read(authStateProvider.notifier).sendOtp('9876543210');

        // Step B: User enters any 6-digit code (e.g. 654321)
        final verifySuccess = await container
            .read(authStateProvider.notifier)
            .verifyOtp('654321');

        expect(verifySuccess, isTrue);
        expect(fakeAuthRepo.verifyOtpCallCount, 1);
        expect(fakeAuthRepo.verifiedMobile, '9876543210');
        expect(fakeAuthRepo.verifiedOtp, '654321');

        final state = container.read(authStateProvider);
        expect(state.status, AuthStatus.authenticated);
        expect(state.session?.accessToken, 'staging_access_token_xyz');
        expect(state.session?.refreshToken, 'staging_refresh_token_abc');
      },
    );

    test(
      '5. verifyOtp handles invalid/expired code and keeps user unauthenticated',
      () async {
        fakeAuthRepo.shouldSucceedVerify = false;

        await container.read(authStateProvider.notifier).sendOtp('9876543210');
        final verifySuccess = await container
            .read(authStateProvider.notifier)
            .verifyOtp('000000');

        expect(verifySuccess, isFalse);
        expect(fakeAuthRepo.verifyOtpCallCount, 1);

        final state = container.read(authStateProvider);
        expect(state.status, AuthStatus.unauthenticated);
        expect(state.session, isNull);
        expect(
          state.errorMessage,
          contains('The OTP has expired or is invalid'),
        );
      },
    );

    test('6. verifyOtp rejects response if tokens are missing', () async {
      fakeAuthRepo.returnEmptyTokens = true;

      await container.read(authStateProvider.notifier).sendOtp('9876543210');
      final verifySuccess = await container
          .read(authStateProvider.notifier)
          .verifyOtp('123456');

      expect(verifySuccess, isFalse);
      final state = container.read(authStateProvider);
      expect(state.status, AuthStatus.unauthenticated);
      expect(state.errorMessage, contains('missing tokens in server response'));
    });
  });

  group('Post-Login Routing & Onboarding Status Handling', () {
    late ProviderContainer container;
    late FakeOnboardingRepository fakeOnboardingRepo;

    setUp(() {
      fakeOnboardingRepo = FakeOnboardingRepository();
      container = ProviderContainer(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(fakeOnboardingRepo),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test(
      '1. When onboardingStatus == DRAFT, loads initial progress and calculates resumption step',
      () async {
        fakeOnboardingRepo.mockProfile = const WorkerProfileModel(
          id: 'wp_1',
          name: 'Suresh K.',
          onboardingStatus: 'DRAFT',
          languages: ['Telugu'],
          address: WorkerAddressModel(
            line: 'Street 4',
            area: 'Jubilee Hills',
            city: 'Hyderabad',
            pincode: '500033',
          ),
        );

        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        final state = container.read(onboardingStateProvider);
        expect(state.profile?.onboardingStatus, 'DRAFT');
        // Step 4 (Previous Employer) is missing, so resumes at Step 4
        expect(state.currentStep, 4);
        expect(state.errorMessage, isNull);
      },
    );

    test(
      '2. When onboardingStatus == SUBMITTED, sets step to 7 (Submitted)',
      () async {
        fakeOnboardingRepo.mockProfile = const WorkerProfileModel(
          id: 'wp_2',
          name: 'Ramesh P.',
          onboardingStatus: 'SUBMITTED',
          languages: ['English', 'Telugu'],
        );

        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        final state = container.read(onboardingStateProvider);
        expect(state.profile?.onboardingStatus, 'SUBMITTED');
        expect(state.currentStep, 7);
        expect(state.errorMessage, isNull);
      },
    );

    test(
      '3. When profile is not found (404 WORKER_PROFILE_NOT_FOUND), starts at Step 1',
      () async {
        fakeOnboardingRepo.shouldThrowProfileNotFound = true;

        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        final state = container.read(onboardingStateProvider);
        expect(state.profile, isNull);
        expect(state.currentStep, 1);
        expect(state.errorMessage, isNull);
      },
    );

    test(
      '4. When profile fetch fails due to network/server error, captures error without clearing state',
      () async {
        fakeOnboardingRepo.shouldThrowProfileServerError = true;

        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        final state = container.read(onboardingStateProvider);
        expect(state.profile, isNull);
        expect(state.errorMessage, isNotNull);
        expect(state.errorMessage, contains('Failed to fetch worker profile'));
      },
    );
  });
}
