import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/profile_tab_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/personal_details_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step1_profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? _accessToken = 'access-token-123';
  String? _refreshToken = 'refresh-token-123';
  String? _workerId = 'worker-123';

  @override
  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    _workerId = null;
  }

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<String?> getRefreshToken() async => _refreshToken;

  @override
  Future<String?> getWorkerId() async => _workerId;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    if (workerId != null) _workerId = workerId;
  }
}

class _InMemoryDraftStorage implements LocalDraftStorage {
  _InMemoryDraftStorage([Map<String, dynamic>? initial])
    : _data = Map<String, dynamic>.from(initial ?? {});

  Map<String, dynamic> _data;

  @override
  Future<void> clearOnboardingDraft() async => _data.clear();

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async =>
      _data.isEmpty ? null : Map<String, dynamic>.from(_data);

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    _data = Map<String, dynamic>.from(draft);
  }

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<void> setPreferredLanguage(String lang) async {}

  @override
  Future<bool> isFirstLaunchCompleted() async => true;

  @override
  Future<void> setFirstLaunchCompleted() async {}
}

class _StubAuthRepository implements AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => const AuthSession(
    accessToken: 'access-token-123',
    refreshToken: 'refresh-token-123',
    workerId: 'worker-123',
    mobile: '9876543210',
  );

  @override
  Future<void> requestOtp({required String mobile}) async {}

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async => const AuthSession(
    accessToken: 'access-token-123',
    refreshToken: 'refresh-token-123',
    workerId: 'worker-123',
    mobile: '9876543210',
  );

  @override
  Future<void> logout() async {}

  @override
  Future<List<UserSessionModel>> listSessions() async => const [];

  @override
  Future<void> revokeSession(String sessionId) async {}

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {}

  @override
  Future<void> unbindDeviceToken() async {}

  @override
  Future<DeletionRequestModel> requestAccountDeletion({String? reason}) async =>
      throw UnimplementedError();

  @override
  Future<DeletionRequestModel?> getAccountDeletionStatus() async => null;

  @override
  Future<void> cancelAccountDeletion() async {}
}

class _FakeOnboardingRepository implements OnboardingRepository {
  _FakeOnboardingRepository({
    required this.draftStorage,
    this.initialProfile,
    this.initialRemotePhotoUrl,
    this.failPhotoUpload = false,
  });

  final _InMemoryDraftStorage draftStorage;
  WorkerProfileModel? initialProfile;
  String? initialRemotePhotoUrl;
  bool failPhotoUpload;

  bool requestPhotoUploadCalled = false;
  bool uploadDocumentFileCalled = false;
  bool confirmPhotoUploadCalled = false;
  bool getPhotoUrlCalled = false;

  @override
  Future<WorkerProfileModel?> getProfile() async => initialProfile;

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {
    initialProfile ??= WorkerProfileModel(
      id: 'worker-123',
      name: name,
      onboardingStatus: 'DRAFT',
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
  }) async {
    requestPhotoUploadCalled = true;
    if (failPhotoUpload) {
      throw const ServerFailure(message: 'Storage upload failed');
    }
    return const DocumentUploadInstructionModel(
      documentId: 'photo-doc-1',
      checkType: 'PHOTO',
      uploadUrl: 'https://storage.test/upload-photo',
      httpMethod: 'PUT',
      contentType: 'image/jpeg',
      maxBytes: 10 * 1024 * 1024,
    );
  }

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {
    uploadDocumentFileCalled = true;
    if (failPhotoUpload) {
      throw const ServerFailure(message: 'Signed URL rejected upload');
    }
  }

  @override
  Future<void> confirmPhotoUpload(String photoId) async {
    confirmPhotoUploadCalled = true;
    if (failPhotoUpload) {
      throw const ServerFailure(message: 'Photo confirmation failed');
    }
    initialRemotePhotoUrl ??= 'https://cdn.test/workers/photo-doc-1.jpg';
  }

  @override
  Future<String?> getPhotoUrl() async {
    getPhotoUrlCalled = true;
    return initialRemotePhotoUrl;
  }

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async => throw UnimplementedError();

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
  Future<List<Map<String, dynamic>>> getReferences() async => const [];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      const [];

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
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'NOT_STARTED',
        applicationStatus: 'DRAFT',
        checks: [],
      );

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => throw UnimplementedError();

  @override
  Future<Map<String, dynamic>?> getDraft() => draftStorage.getOnboardingDraft();

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) =>
      draftStorage.saveOnboardingDraft(draft);

  @override
  Future<void> clearDraft() => draftStorage.clearOnboardingDraft();
}

// Valid 1x1 transparent PNG image bytes.
const List<int> _kValid1x1Png = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];

File _createTempPhotoFileSync(String name) {
  final dir = Directory.systemTemp.createTempSync('sevanest_photo_test_');
  final file = File('${dir.path}${Platform.pathSeparator}$name');
  file.writeAsBytesSync(_kValid1x1Png);
  return file;
}

void _cleanupTempPhotoDir(File photoFile) {
  PaintingBinding.instance.imageCache.clear();
  PaintingBinding.instance.imageCache.clearLiveImages();
  try {
    if (photoFile.parent.existsSync()) {
      photoFile.parent.deleteSync(recursive: true);
    }
  } catch (_) {}
}

Future<void> _pumpWithRealIo(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  group('Profile Photo Navigation Regression Tests', () {
    testWidgets(
      '1. AppRouter registers /profile-photo and never renders No route defined',
      (tester) async {
        final draftStorage = _InMemoryDraftStorage();
        final repo = _FakeOnboardingRepository(draftStorage: draftStorage);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tokenStorageProvider.overrideWithValue(_InMemoryTokenStorage()),
              draftStorageProvider.overrideWithValue(draftStorage),
              onboardingRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(
              initialRoute: RouteNames.profilePhoto,
              onGenerateRoute: AppRouter.onGenerateRoute,
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('No route defined for /profile-photo'), findsNothing);
        expect(find.byType(ProfilePhotoScreen), findsOneWidget);
        expect(find.text('Add your profile photo'), findsOneWidget);
      },
    );

    testWidgets(
      '2. Upload success in ProfilePhotoScreen persists URL and navigates to PersonalDetailsScreen',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final photoFile = _createTempPhotoFileSync('worker.png');
        addTearDown(() => _cleanupTempPhotoDir(photoFile));

        final draftStorage = _InMemoryDraftStorage({
          'profilePhotoPath': photoFile.path,
          'profilePhotoName': 'worker.png',
        });
        final repo = _FakeOnboardingRepository(draftStorage: draftStorage);
        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(_InMemoryTokenStorage()),
            draftStorageProvider.overrideWithValue(draftStorage),
            authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              initialRoute: RouteNames.profilePhoto,
              onGenerateRoute: AppRouter.onGenerateRoute,
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Looking good!'), findsOneWidget);

        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(repo.requestPhotoUploadCalled, isTrue);
        expect(repo.uploadDocumentFileCalled, isTrue);
        expect(repo.confirmPhotoUploadCalled, isTrue);
        expect(repo.getPhotoUrlCalled, isTrue);

        final savedDraft = await draftStorage.getOnboardingDraft();
        expect(savedDraft?['profilePhotoConfirmed'], isTrue);
        expect(
          savedDraft?['profilePhotoUrl'],
          'https://cdn.test/workers/photo-doc-1.jpg',
        );
        expect(
          container.read(onboardingStateProvider).photoUrl,
          'https://cdn.test/workers/photo-doc-1.jpg',
        );

        expect(find.text('No route defined for /profile-photo'), findsNothing);
        expect(find.byType(PersonalDetailsScreen), findsOneWidget);
        expect(find.text('Tell us about yourself'), findsOneWidget);
      },
    );

    testWidgets(
      '3. Upload failure stays on ProfilePhotoScreen with retry error and does not navigate forward',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final photoFile = _createTempPhotoFileSync('worker_fail.png');
        addTearDown(() => _cleanupTempPhotoDir(photoFile));

        final draftStorage = _InMemoryDraftStorage({
          'profilePhotoPath': photoFile.path,
          'profilePhotoName': 'worker_fail.png',
        });
        final repo = _FakeOnboardingRepository(
          draftStorage: draftStorage,
          failPhotoUpload: true,
        );
        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(_InMemoryTokenStorage()),
            draftStorageProvider.overrideWithValue(draftStorage),
            authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              initialRoute: RouteNames.profilePhoto,
              onGenerateRoute: AppRouter.onGenerateRoute,
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Looking good!'), findsOneWidget);

        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(repo.requestPhotoUploadCalled, isTrue);
        expect(find.byType(ProfilePhotoScreen), findsOneWidget);
        expect(find.byType(PersonalDetailsScreen), findsNothing);
        expect(find.textContaining('Storage upload failed'), findsOneWidget);

        final savedDraft = await draftStorage.getOnboardingDraft();
        expect(savedDraft?['profilePhotoConfirmed'], isNot(true));

        // Retry after backend recovery succeeds and navigates cleanly
        repo.failPhotoUpload = false;
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(find.byType(PersonalDetailsScreen), findsOneWidget);
      },
    );

    testWidgets(
      '4. Back navigation from PersonalDetailsScreen resolves /profile-photo cleanly',
      (tester) async {
        final draftStorage = _InMemoryDraftStorage({
          'profilePhotoConfirmed': true,
        });
        final repo = _FakeOnboardingRepository(draftStorage: draftStorage);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tokenStorageProvider.overrideWithValue(_InMemoryTokenStorage()),
              draftStorageProvider.overrideWithValue(draftStorage),
              onboardingRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(
              initialRoute: RouteNames.personalDetails,
              onGenerateRoute: AppRouter.onGenerateRoute,
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(PersonalDetailsScreen), findsOneWidget);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.text('No route defined for /profile-photo'), findsNothing);
        expect(find.byType(ProfilePhotoScreen), findsOneWidget);
      },
    );

    testWidgets(
      '5. OTP verification with empty device draft transitions cleanly to /profile-photo',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final draftStorage = _InMemoryDraftStorage();
        final repo = _FakeOnboardingRepository(draftStorage: draftStorage);
        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(_InMemoryTokenStorage()),
            draftStorageProvider.overrideWithValue(draftStorage),
            authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(authStateProvider.notifier)
            .setPendingMobile('9876543210');

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: OtpVerificationScreen(mobileNumber: '9876543210'),
              onGenerateRoute: AppRouter.onGenerateRoute,
            ),
          ),
        );

        await tester.pump();
        await tester.enterText(find.byType(TextField), '123456');
        await tester.pump();
        await tester.ensureVisible(find.byKey(const Key('verifyButton')));
        await tester.tap(find.byKey(const Key('verifyButton')));
        await tester.pumpAndSettle();

        expect(find.text('No route defined for /profile-photo'), findsNothing);
        expect(find.byType(ProfilePhotoScreen), findsOneWidget);
      },
    );

    testWidgets(
      '6. SplashScreen redirect for authenticated new/DRAFT user does not produce No route defined',
      (tester) async {
        final draftStorage = _InMemoryDraftStorage();
        final repo = _FakeOnboardingRepository(draftStorage: draftStorage);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tokenStorageProvider.overrideWithValue(_InMemoryTokenStorage()),
              draftStorageProvider.overrideWithValue(draftStorage),
              authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
              onboardingRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(
              initialRoute: RouteNames.splash,
              onGenerateRoute: AppRouter.onGenerateRoute,
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('No route defined for /profile-photo'), findsNothing);
        expect(find.byType(ProfilePhotoScreen), findsOneWidget);
      },
    );

    testWidgets(
      '7. OnboardingStep1ProfilePhotoScreen upload failure does not invoke onNext',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final photoFile = _createTempPhotoFileSync('step1_fail.png');
        addTearDown(() => _cleanupTempPhotoDir(photoFile));

        final draftStorage = _InMemoryDraftStorage({
          'profilePhotoPath': photoFile.path,
          'profilePhotoName': 'step1_fail.png',
        });
        final repo = _FakeOnboardingRepository(
          draftStorage: draftStorage,
          failPhotoUpload: true,
        );
        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(_InMemoryTokenStorage()),
            draftStorageProvider.overrideWithValue(draftStorage),
            authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        bool advanced = false;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(
                body: OnboardingStep1ProfilePhotoScreen(
                  onNext: () => advanced = true,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Next'));
        await tester.tap(find.text('Next'));
        await tester.pump();
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(advanced, isFalse);
        expect(find.textContaining('Storage upload failed'), findsWidgets);
      },
    );

    testWidgets(
      '8. Cross-device login with persisted remote photo resumes to PersonalDetails and Back opens ProfilePhotoScreen with preview',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final draftStorage = _InMemoryDraftStorage();
        final repo = _FakeOnboardingRepository(
          draftStorage: draftStorage,
          initialProfile: const WorkerProfileModel(
            id: 'worker-123',
            name: 'Worker',
            onboardingStatus: 'DRAFT',
          ),
          initialRemotePhotoUrl: 'https://cdn.test/workers/remote-1.jpg',
        );
        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(_InMemoryTokenStorage()),
            draftStorageProvider.overrideWithValue(draftStorage),
            authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(authStateProvider.notifier)
            .setPendingMobile('9876543210');

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: OtpVerificationScreen(mobileNumber: '9876543210'),
              onGenerateRoute: AppRouter.onGenerateRoute,
            ),
          ),
        );

        await tester.pump();
        await tester.enterText(find.byType(TextField), '123456');
        await tester.pump();
        await tester.ensureVisible(find.byKey(const Key('verifyButton')));
        await tester.tap(find.byKey(const Key('verifyButton')));
        await tester.pumpAndSettle();

        expect(find.text('No route defined for /profile-photo'), findsNothing);
        expect(find.byType(PersonalDetailsScreen), findsOneWidget);

        // Navigating back to /profile-photo renders ProfilePhotoScreen with remote preview
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(ProfilePhotoScreen), findsOneWidget);
        expect(find.text('Looking good!'), findsOneWidget);

        // Continuing with persisted remote photo transitions back to PersonalDetailsScreen
        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.byType(PersonalDetailsScreen), findsOneWidget);
      },
    );

    testWidgets(
      '9. ProfileTabScreen displays persisted worker profile photo from onboardingStateProvider',
      (tester) async {
        final photoFile = _createTempPhotoFileSync('profile_avatar.png');
        addTearDown(() => _cleanupTempPhotoDir(photoFile));

        final draftStorage = _InMemoryDraftStorage({
          'profilePhotoPath': photoFile.path,
          'profilePhotoConfirmed': true,
        });
        final repo = _FakeOnboardingRepository(draftStorage: draftStorage);
        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(_InMemoryTokenStorage()),
            draftStorageProvider.overrideWithValue(draftStorage),
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: ProfileTabScreen()),
          ),
        );

        await tester.pumpAndSettle();

        final fileImages = tester
            .widgetList<Image>(find.byType(Image))
            .where((img) => img.image is FileImage)
            .toList();
        expect(fileImages, isNotEmpty);
      },
    );
  });
}
