import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step3_address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step4_reference_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class FakeAuthRepository implements AuthRepository {
  bool shouldThrowValidation = false;
  String? validationMessage;
  String? requestedMobile;

  @override
  Future<void> requestOtp({required String mobile}) async {
    requestedMobile = mobile;
    if (shouldThrowValidation) {
      throw ServerFailure(
        message: validationMessage ?? 'Invalid mobile number provided',
        code: 'VALIDATION_ERROR',
        statusCode: 422,
      );
    }
  }

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async {
    return const AuthSession(accessToken: 'access', refreshToken: 'refresh');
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

  @override
  Future<WorkerProfileModel?> getProfile() async => mockProfile;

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
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => const WorkerProfileModel(id: 'wp_1', name: 'Test Worker');
}

class TestAuthNotifier extends AuthNotifier {
  TestAuthNotifier({AuthState? initialState}) : _initial = initialState;
  final AuthState? _initial;

  @override
  AuthState build() => _initial ?? const AuthState();
}

Widget buildTestApp({
  required Widget child,
  AuthRepository? authRepo,
  AuthState? initialAuthState,
  OnboardingRepository? onboardingRepo,
}) {
  return ProviderScope(
    overrides: [
      if (authRepo != null) authRepositoryProvider.overrideWithValue(authRepo),
      if (initialAuthState != null)
        authStateProvider.overrideWith(
          () => TestAuthNotifier(initialState: initialAuthState),
        ),
      onboardingRepositoryProvider.overrideWithValue(
        onboardingRepo ?? FakeOnboardingRepository(),
      ),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  group('BUG-001: Friendly Mobile Number Validation (LoginScreen)', () {
    testWidgets('Empty mobile number shows "Please enter your mobile number"', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp(child: const LoginScreen()));
      await tester.pumpAndSettle();

      final continueBtn = find.byKey(const Key('continueButton'));
      expect(continueBtn, findsOneWidget);
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your mobile number'), findsOneWidget);
    });

    testWidgets(
      'Invalid 10-digit number starting with 1 shows friendly Indian mobile error',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestApp(child: const LoginScreen()));
        await tester.pumpAndSettle();

        final phoneInput = find.byType(TextFormField);
        expect(phoneInput, findsOneWidget);
        await tester.enterText(phoneInput, '1255865886');
        await tester.pumpAndSettle();

        final continueBtn = find.byKey(const Key('continueButton'));
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid Indian mobile number.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('Number with fewer than 10 digits shows friendly error', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp(child: const LoginScreen()));
      await tester.pumpAndSettle();

      final phoneInput = find.byType(TextFormField);
      await tester.enterText(phoneInput, '98765');
      await tester.pumpAndSettle();

      final continueBtn = find.byKey(const Key('continueButton'));
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter a valid Indian mobile number.'),
        findsOneWidget,
      );
    });

    testWidgets('Backend validation error displays sanitized message in SnackBar', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockAuth = FakeAuthRepository()
        ..shouldThrowValidation = true
        ..validationMessage = 'Validation failed: Invalid mobile number format';

      await tester.pumpWidget(
        buildTestApp(child: const LoginScreen(), authRepo: mockAuth),
      );
      await tester.pumpAndSettle();

      final phoneInput = find.byType(TextFormField);
      await tester.enterText(phoneInput, '9876543210');
      await tester.pumpAndSettle();

      final continueBtn = find.byKey(const Key('continueButton'));
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Check SnackBar content is sanitized, no raw exception object
      expect(
        find.text('Validation failed: Invalid mobile number format'),
        findsOneWidget,
      );
      expect(
        find.text('Please enter a valid Indian mobile number.'),
        findsOneWidget,
      );
    });
  });

  group(
    'BUG-005: Address & Emergency Contact Name Validation (Step 3)',
    () {
      testWidgets('Rejects numeric-only legal name', (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestApp(
            child: OnboardingStep3AddressScreen(onNext: () {}),
          ),
        );
        await tester.pumpAndSettle();

        // Enter numbers into Full Name field (at index 0)
        await tester.enterText(find.byType(TextFormField).at(0), '123456');
        await tester.pumpAndSettle();

        final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(find.text('Full name cannot contain numbers'), findsOneWidget);
      });

      testWidgets(
        'Rejects legal name with unsupported special characters',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            buildTestApp(
              child: OnboardingStep3AddressScreen(onNext: () {}),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byType(TextFormField).at(0),
            'Ramesh@#',
          );
          await tester.pumpAndSettle();

          final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
          await tester.ensureVisible(nextBtn);
          await tester.tap(nextBtn);
          await tester.pumpAndSettle();

          expect(
            find.text('Name can only contain letters, spaces, and punctuation'),
            findsOneWidget,
          );
        },
      );

      testWidgets('Rejects emergency contact name with numbers', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestApp(
            child: OnboardingStep3AddressScreen(onNext: () {}),
          ),
        );
        await tester.pumpAndSettle();

        // 6th text field (index 5) is Emergency Contact Person Name
        await tester.enterText(
          find.byType(TextFormField).at(5),
          'Sunita123',
        );
        await tester.pumpAndSettle();

        final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Emergency contact name cannot contain numbers'),
          findsOneWidget,
        );
      });

      testWidgets(
        'Rejects emergency contact name with unsupported special characters',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            buildTestApp(
              child: OnboardingStep3AddressScreen(onNext: () {}),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byType(TextFormField).at(5),
            r'Sunita$%',
          );
          await tester.pumpAndSettle();

          final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
          await tester.ensureVisible(nextBtn);
          await tester.tap(nextBtn);
          await tester.pumpAndSettle();

          expect(
            find.text('Name can only contain letters, spaces, and punctuation'),
            findsOneWidget,
          );
        },
      );
    },
  );

  group(
    'BUG-006: Emergency Contact Number Differs From Registered (Step 3)',
    () {
      testWidgets(
        'Rejects emergency contact number matching registered worker mobile',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          const registeredMobile = '9876543210';
          const authState = AuthState(
            status: AuthStatus.authenticated,
            session: AuthSession(
              accessToken: 'mock_token',
              refreshToken: 'mock_refresh',
              mobile: registeredMobile,
            ),
          );

          await tester.pumpWidget(
            buildTestApp(
              initialAuthState: authState,
              child: OnboardingStep3AddressScreen(onNext: () {}),
            ),
          );
          await tester.pumpAndSettle();

          // Fill all required fields
          await tester.enterText(
            find.byType(TextFormField).at(0),
            'Ramesh Kumar',
          );
          await tester.enterText(
            find.byType(TextFormField).at(1),
            'Flat 101, Lake View',
          );
          await tester.enterText(
            find.byType(TextFormField).at(2),
            'Kukatpally',
          );
          await tester.enterText(
            find.byType(TextFormField).at(3),
            'Hyderabad',
          );
          await tester.enterText(
            find.byType(TextFormField).at(4),
            '500072',
          );
          await tester.enterText(
            find.byType(TextFormField).at(5),
            'Sunita Devi',
          );
          // Same phone as registered worker
          await tester.enterText(
            find.byType(TextFormField).at(6),
            '9876543210',
          );
          await tester.pumpAndSettle();

          final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
          await tester.ensureVisible(nextBtn);
          await tester.tap(nextBtn);
          await tester.pumpAndSettle();

          expect(
            find.text(
              'Emergency contact number cannot be the same as your registered mobile number.',
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'Rejects emergency contact number formatted as +91 matching registered mobile',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          // Registered as +91 98765 43210
          const authState = AuthState(
            status: AuthStatus.authenticated,
            session: AuthSession(
              accessToken: 'mock_token',
              refreshToken: 'mock_refresh',
              mobile: '+91 98765 43210',
            ),
          );

          await tester.pumpWidget(
            buildTestApp(
              initialAuthState: authState,
              child: OnboardingStep3AddressScreen(onNext: () {}),
            ),
          );
          await tester.pumpAndSettle();

          // Fill emergency contact with raw 10 digits
          await tester.enterText(
            find.byType(TextFormField).at(0),
            'Ramesh Kumar',
          );
          await tester.enterText(
            find.byType(TextFormField).at(1),
            'Flat 101, Lake View',
          );
          await tester.enterText(
            find.byType(TextFormField).at(2),
            'Kukatpally',
          );
          await tester.enterText(
            find.byType(TextFormField).at(3),
            'Hyderabad',
          );
          await tester.enterText(
            find.byType(TextFormField).at(4),
            '500072',
          );
          await tester.enterText(
            find.byType(TextFormField).at(5),
            'Sunita Devi',
          );
          await tester.enterText(
            find.byType(TextFormField).at(6),
            '9876543210',
          );
          await tester.pumpAndSettle();

          final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
          await tester.ensureVisible(nextBtn);
          await tester.tap(nextBtn);
          await tester.pumpAndSettle();

          expect(
            find.text(
              'Emergency contact number cannot be the same as your registered mobile number.',
            ),
            findsOneWidget,
          );
        },
      );
    },
  );

  group('BUG-007: Referee Phone Number Differs From Registered (Step 4)', () {
    testWidgets(
      'Rejects referee phone number matching registered worker mobile',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const registeredMobile = '9876543210';
        const authState = AuthState(
          status: AuthStatus.authenticated,
          session: AuthSession(
            accessToken: 'mock_token',
            refreshToken: 'mock_refresh',
            mobile: registeredMobile,
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            initialAuthState: authState,
            child: OnboardingStep4ReferenceScreen(onNext: () {}),
          ),
        );
        await tester.pumpAndSettle();

        // Step 4 has Employer Name (field 0), Employer Phone (field 1), Relationship (field 2)
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'Suresh Patel',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          '9876543210',
        );
        await tester.pumpAndSettle();

        final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Referee phone number cannot be the same as your registered mobile number.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Accepts referee phone number when different from registered mobile',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const registeredMobile = '9876543210';
        const authState = AuthState(
          status: AuthStatus.authenticated,
          session: AuthSession(
            accessToken: 'mock_token',
            refreshToken: 'mock_refresh',
            mobile: registeredMobile,
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            initialAuthState: authState,
            child: OnboardingStep4ReferenceScreen(onNext: () {}),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'Suresh Patel',
        );
        // Different mobile number
        await tester.enterText(
          find.byType(TextFormField).at(1),
          '8765432109',
        );
        await tester.pumpAndSettle();

        final nextBtn = find.widgetWithText(ElevatedButton, 'Next');
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Referee phone number cannot be the same as your registered mobile number.',
          ),
          findsNothing,
        );
      },
    );
  });
}
