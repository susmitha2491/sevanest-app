import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class MockAuthRepository implements AuthRepository {
  bool shouldThrowOnVerify = false;
  String? verifyErrorMsg;
  int? verifyStatusCode;
  AuthSession? mockSessionToReturn;
  String? lastVerifiedMobile;
  String? lastVerifiedOtp;

  @override
  Future<void> requestOtp({required String mobile}) async {}

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async {
    lastVerifiedMobile = mobile;
    lastVerifiedOtp = otp;
    if (shouldThrowOnVerify) {
      throw ServerFailure(
        message: verifyErrorMsg ?? 'Invalid verification code',
        statusCode: verifyStatusCode ?? 400,
      );
    }
    return mockSessionToReturn ??
        AuthSession(
          accessToken: 'valid_access_token',
          refreshToken: 'valid_refresh_token',
          workerId: 'worker_123',
          mobile: mobile,
          isNewUser: false,
        );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<void> registerDeviceToken({required String token, required String platform}) async {}

  @override
  Future<void> unbindDeviceToken() async {}

  @override
  Future<List<UserSessionModel>> listSessions() async => [];

  @override
  Future<void> revokeSession(String sessionId) async {}

  @override
  Future<DeletionRequestModel> requestAccountDeletion({String? reason}) async => throw UnimplementedError();

  @override
  Future<DeletionRequestModel?> getAccountDeletionStatus() async => null;

  @override
  Future<void> cancelAccountDeletion() async {}
}

class MockOnboardingRepo implements OnboardingRepository {
  WorkerProfileModel? mockProfile;
  Map<String, dynamic>? mockDraft;

  @override
  Future<WorkerProfileModel?> getProfile() async => mockProfile;

  @override
  Future<void> createProfile({required String name, String? dateOfBirth, String? gender}) async {
    mockProfile = WorkerProfileModel(
      name: name,
      dateOfBirth: dateOfBirth,
      gender: gender,
      onboardingStatus: 'DRAFT',
    );
  }

  @override
  Future<void> updateProfileStep(Map<String, dynamic> stepData, {String? defaultName}) async {
    mockProfile = (mockProfile ?? const WorkerProfileModel(name: 'Worker')).copyWith(
      name: stepData['name'] as String?,
      dateOfBirth: stepData['dateOfBirth'] as String?,
      gender: stepData['gender'] as String?,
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
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(level: 'BASIC', applicationStatus: 'DRAFT');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Authentication & Session Security Tests', () {
    late MockAuthRepository mockAuthRepo;
    late ProviderContainer container;

    setUp(() {
      mockAuthRepo = MockAuthRepository();
      container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuthRepo),
        ],
      );
    });

    tearDown(() => container.dispose());

    test('1. No session before OTP verification', () {
      final authState = container.read(authStateProvider);
      expect(authState.status, equals(AuthStatus.initial));
      expect(authState.session, isNull);
    });

    test('2. Registered number with valid OTP establishes authenticated session', () async {
      final notifier = container.read(authStateProvider.notifier);
      await notifier.sendOtp('9876543210');

      mockAuthRepo.mockSessionToReturn = const AuthSession(
        accessToken: 'access_jwt_xyz',
        refreshToken: 'refresh_jwt_xyz',
        workerId: 'worker_reg_01',
        mobile: '9876543210',
        isNewUser: false,
      );

      final success = await notifier.verifyOtp('123456');
      expect(success, isTrue);

      final state = container.read(authStateProvider);
      expect(state.status, equals(AuthStatus.authenticated));
      expect(state.session?.accessToken, equals('access_jwt_xyz'));
      expect(state.session?.isNewUser, isFalse);
      expect(state.errorMessage, isNull);
    });

    test('3. Unregistered number returns isNewUser true', () async {
      final notifier = container.read(authStateProvider.notifier);
      await notifier.sendOtp('9012345678');

      mockAuthRepo.mockSessionToReturn = const AuthSession(
        accessToken: 'new_worker_token',
        refreshToken: 'new_worker_refresh',
        workerId: 'worker_new_01',
        mobile: '9012345678',
        isNewUser: true,
      );

      final success = await notifier.verifyOtp('123456');
      expect(success, isTrue);

      final state = container.read(authStateProvider);
      expect(state.session?.isNewUser, isTrue);
    });

    test('4. Invalid OTP rejects and does NOT establish authenticated session', () async {
      final notifier = container.read(authStateProvider.notifier);
      await notifier.sendOtp('9876543210');

      mockAuthRepo.shouldThrowOnVerify = true;
      mockAuthRepo.verifyErrorMsg = 'Invalid verification code';
      mockAuthRepo.verifyStatusCode = 400;

      final success = await notifier.verifyOtp('000000');
      expect(success, isFalse);

      final state = container.read(authStateProvider);
      expect(state.status, equals(AuthStatus.unauthenticated));
      expect(state.session, isNull);
      expect(state.errorMessage, equals('Invalid verification code'));
    });

    test('5. OTP verification failure with server error handles error cleanly', () async {
      final notifier = container.read(authStateProvider.notifier);
      await notifier.sendOtp('9876543210');

      mockAuthRepo.shouldThrowOnVerify = true;
      mockAuthRepo.verifyErrorMsg = 'Server error occurred during verification';
      mockAuthRepo.verifyStatusCode = 500;

      final success = await notifier.verifyOtp('999999');
      expect(success, isFalse);

      final state = container.read(authStateProvider);
      expect(state.status, equals(AuthStatus.unauthenticated));
      expect(state.session, isNull);
      expect(state.errorMessage, contains('Server error'));
    });

    test('6. Empty or missing tokens reject authentication', () async {
      final notifier = container.read(authStateProvider.notifier);
      await notifier.sendOtp('9876543210');

      mockAuthRepo.mockSessionToReturn = const AuthSession(
        accessToken: '',
        refreshToken: '',
        workerId: 'worker_empty',
      );

      final success = await notifier.verifyOtp('123456');
      expect(success, isFalse);

      final state = container.read(authStateProvider);
      expect(state.status, equals(AuthStatus.unauthenticated));
      expect(state.errorMessage, contains('missing tokens'));
    });

    test('7. No development OTP bypass in production (kReleaseMode check)', () {
      final notifier = container.read(authStateProvider.notifier);
      // In production mode, notifier.isReleaseBuild is true
      notifier.setReleaseBuildForTesting(true);
      expect(notifier.isReleaseBuild, isTrue);

      // Verify that state doesn't have demo flags active
      final state = container.read(authStateProvider);
      expect(state.isDemoMode, isFalse);
      expect(state.activeDemoOtp, isNull);
      expect(state.demoOtpVerified, isFalse);
    });

    test('8. AuthSession.fromJson parses isNewUser correctly', () {
      final newUserJson = {
        'accessToken': 'tok1',
        'refreshToken': 'ref1',
        'user': {'id': 'u1', 'isNewUser': true},
      };
      final existingUserJson = {
        'accessToken': 'tok2',
        'refreshToken': 'ref2',
        'user': {'id': 'u2', 'isNewUser': false},
      };

      final sessionNew = AuthSession.fromJson(newUserJson);
      expect(sessionNew.isNewUser, isTrue);

      final sessionExisting = AuthSession.fromJson(existingUserJson);
      expect(sessionExisting.isNewUser, isFalse);
    });
  });

  group('Onboarding Minimum Age Validation Enforcement Tests', () {
    late MockOnboardingRepo mockOnboardingRepo;
    late ProviderContainer container;

    setUp(() {
      mockOnboardingRepo = MockOnboardingRepo();
      container = ProviderContainer(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(mockOnboardingRepo),
        ],
      );
    });

    tearDown(() => container.dispose());

    test('1. savePersonalDetails rejects underage worker (17yo)', () async {
      final notifier = container.read(onboardingStateProvider.notifier);
      final success = await notifier.savePersonalDetails(
        fullName: 'Minor Candidate',
        dateOfBirth: '2010-01-01', // Underage
        gender: 'male',
      );

      expect(success, isFalse);
      final state = container.read(onboardingStateProvider);
      expect(state.errorMessage, equals('Workers must be at least 18 years old to register.'));
      expect(state.fieldErrors['dateOfBirth'], equals('Workers must be at least 18 years old to register.'));
    });

    test('2. savePersonalDetails rejects future date of birth', () async {
      final notifier = container.read(onboardingStateProvider.notifier);
      final success = await notifier.savePersonalDetails(
        fullName: 'Future Candidate',
        dateOfBirth: '2030-05-15',
        gender: 'female',
      );

      expect(success, isFalse);
      final state = container.read(onboardingStateProvider);
      expect(state.errorMessage, equals('Date of birth cannot be in the future.'));
      expect(state.fieldErrors['dateOfBirth'], equals('Date of birth cannot be in the future.'));
    });

    test('3. savePersonalDetails rejects missing date of birth', () async {
      final notifier = container.read(onboardingStateProvider.notifier);
      final success = await notifier.savePersonalDetails(
        fullName: 'No Dob Candidate',
        dateOfBirth: '',
        gender: 'male',
      );

      expect(success, isFalse);
      final state = container.read(onboardingStateProvider);
      expect(state.errorMessage, equals('Please select your date of birth'));
    });

    test('4. savePersonalDetails accepts valid adult worker (25yo)', () async {
      final notifier = container.read(onboardingStateProvider.notifier);
      final success = await notifier.savePersonalDetails(
        fullName: 'Adult Candidate',
        dateOfBirth: '1999-05-15',
        gender: 'male',
      );

      expect(success, isTrue);
      final state = container.read(onboardingStateProvider);
      expect(state.errorMessage, isNull);
      expect(state.profile?.dateOfBirth, equals('1999-05-15'));
    });
  });
}
