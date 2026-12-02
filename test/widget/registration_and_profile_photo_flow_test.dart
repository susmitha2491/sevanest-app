import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/register_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/widgets/profile_photo_adjust_screen.dart';

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}
  @override
  Future<String?> getAccessToken() async => 'test-token';
  @override
  Future<String?> getRefreshToken() async => 'test-refresh';
  @override
  Future<String?> getWorkerId() async => 'worker-1';
  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class _InMemoryDraftStorage implements LocalDraftStorage {
  Map<String, dynamic> _data;

  _InMemoryDraftStorage([Map<String, dynamic>? initial])
      : _data = Map<String, dynamic>.from(initial ?? {});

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

class _MockAuthRepo implements AuthRepository {
  bool sendOtpResult = true;
  String? mockError;

  @override
  Future<void> requestOtp({required String mobile}) async {
    if (mockError != null) {
      throw Exception(mockError);
    }
  }

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async {
    return const AuthSession(
      accessToken: 'dummy-token',
      refreshToken: 'dummy-refresh',
      workerId: 'worker-1',
      mobile: '9876543210',
    );
  }

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<void> logout() async {}

  @override
  Future<void> exitRegistrationToLogin() async {}

  @override
  Future<List<UserSessionModel>> listSessions() async => const [];

  @override
  Future<void> revokeSession(String sessionId) async {}

  @override
  Future<void> revokeOtherSessions() async {}

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {}

  @override
  Future<void> unbindDeviceToken() async {}

  @override
  Future<DeletionRequestModel> requestAccountDeletion({String? reason}) async {
    throw UnimplementedError();
  }

  @override
  Future<DeletionRequestModel?> getAccountDeletionStatus() async => null;

  @override
  Future<void> cancelAccountDeletion() async {}
}

class _MockApiClient extends ApiClient {
  _MockApiClient() : super(tokenStorage: _FakeTokenStorage());

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    return <String, dynamic>{};
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    return <String, dynamic>{};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Issue 1: Friendly Mobile Number Validation on RegisterScreen', () {
    testWidgets('1. Rejects numbers starting with 1-5 or 0 with friendly message', (tester) async {
      final mockAuth = _MockAuthRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
          ],
          child: const MaterialApp(
            home: RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter number starting with 2
      await tester.enterText(find.byKey(const Key('registerMobileInput')), '2582555333');
      await tester.pumpAndSettle();

      // Tap Send OTP
      await tester.tap(find.byKey(const Key('registerSendOtpButton')));
      await tester.pumpAndSettle();

      // Check friendly error message
      expect(
        find.text('Please enter a valid Indian mobile number starting with 6, 7, 8, or 9.'),
        findsOneWidget,
      );
    });

    testWidgets('2. Rejects incomplete numbers (< 10 digits) with friendly message', (tester) async {
      final mockAuth = _MockAuthRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
          ],
          child: const MaterialApp(
            home: RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('registerMobileInput')), '98765');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('registerSendOtpButton')));
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter a valid Indian mobile number starting with 6, 7, 8, or 9.'),
        findsOneWidget,
      );
    });

    testWidgets('3. Converts raw backend mobile error into friendly message', (tester) async {
      final mockAuth = _MockAuthRepo();
      mockAuth.mockError = '{"statusCode":400,"message":"Invalid mobile number format"}';

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
          ],
          child: const MaterialApp(
            home: RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter a valid 10-digit number starting with 9
      await tester.enterText(find.byKey(const Key('registerMobileInput')), '9876543210');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('registerSendOtpButton')));
      await tester.pumpAndSettle();

      // Ensure friendly message is shown instead of raw backend JSON
      expect(
        find.text('Please enter a valid Indian mobile number starting with 6, 7, 8, or 9.'),
        findsWidgets,
      );
    });

    testWidgets('4. Valid 10-digit number starting with 6, 7, 8, 9 navigates to OTP screen', (tester) async {
      final mockAuth = _MockAuthRepo();
      String? routedName;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
          ],
          child: MaterialApp(
            routes: {
              RouteNames.otpVerification: (_) {
                routedName = RouteNames.otpVerification;
                return const Scaffold(body: Text('OTP Verification Screen'));
              },
            },
            home: const RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('registerMobileInput')), '9876543210');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('registerSendOtpButton')));
      await tester.pumpAndSettle();

      expect(routedName, equals(RouteNames.otpVerification));
    });
  });

  group('Issue 2: Profile Photo Adjustment Screen', () {
    testWidgets('5. ProfilePhotoAdjustScreen displays image, controls, and handles Cancel', (tester) async {
      // Create a temporary test image file
      final tempDir = Directory.systemTemp.createTempSync('photo_test_');
      final testFile = File('${tempDir.path}/test_image.png');
      testFile.writeAsBytesSync(List.filled(2048, 120));

      XFile? resultXFile;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) {
              return ElevatedButton(
                onPressed: () async {
                  resultXFile = await ProfilePhotoAdjustScreen.show(ctx, XFile(testFile.path));
                },
                child: const Text('Open Adjust Screen'),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Adjust Screen'));
      await tester.pumpAndSettle();

      // Verify adjustment screen elements
      expect(find.text('Adjust Photo'), findsOneWidget);
      expect(find.text('Move and scale to fit your face in the circle'), findsOneWidget);
      expect(find.text('Pinch to zoom • Drag to reposition'), findsOneWidget);
      expect(find.byKey(const Key('adjustPhotoCancelButton')), findsOneWidget);
      expect(find.byKey(const Key('adjustPhotoConfirmButton')), findsOneWidget);

      // Tap Cancel
      await tester.tap(find.byKey(const Key('adjustPhotoCancelButton')));
      await tester.pumpAndSettle();

      expect(find.text('Adjust Photo'), findsNothing);
      expect(resultXFile, isNull);

      tempDir.deleteSync(recursive: true);
    });

    testWidgets('6. ProfilePhotoAdjustScreen Use Photo confirms photo adjustment', (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('photo_test_confirm_');
      final testFile = File('${tempDir.path}/test_image.png');
      testFile.writeAsBytesSync(List.filled(4096, 200));

      XFile? resultXFile;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) {
              return ElevatedButton(
                onPressed: () async {
                  resultXFile = await ProfilePhotoAdjustScreen.show(ctx, XFile(testFile.path));
                },
                child: const Text('Open Adjust Screen'),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Adjust Screen'));
      await tester.pumpAndSettle();

      // Tap Use Photo
      await tester.tap(find.byKey(const Key('adjustPhotoConfirmButton')));
      await tester.pumpAndSettle();

      expect(find.text('Adjust Photo'), findsNothing);
      expect(resultXFile, isNotNull);

      tempDir.deleteSync(recursive: true);
    });
  });

  group('Issue 3: Profile Photo Tap Action Menu & Preview', () {
    testWidgets('7. Tapping unselected photo avatar opens action menu with camera and gallery', (tester) async {
      final mockClient = _MockApiClient();
      final draftStorage = _InMemoryDraftStorage();
      final repo = OnboardingRepositoryImpl(apiClient: mockClient, draftStorage: draftStorage);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: ProfilePhotoScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap avatar circle
      await tester.tap(find.byKey(const Key('profilePhotoAvatarTap')));
      await tester.pumpAndSettle();

      // Verify bottom sheet action menu opened
      expect(find.text('Profile Photo Options'), findsOneWidget);
      expect(find.text('Take photo using camera'), findsOneWidget);
      expect(find.text('Choose photo from gallery'), findsOneWidget);
      // Since no photo is selected, preview and remove are not shown
      expect(find.text('Preview photo'), findsNothing);
      expect(find.text('Remove photo'), findsNothing);
    });

    testWidgets('8. Tapping selected photo avatar opens menu with Preview, Camera, Gallery, and Remove', (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('photo_selected_test_');
      final testFile = File('${tempDir.path}/selected_profile.jpg');
      testFile.writeAsBytesSync(List.filled(1024 * 500, 10)); // 500 KB

      final mockClient = _MockApiClient();
      final draftStorage = _InMemoryDraftStorage();
      await draftStorage.saveOnboardingDraft({
        'profilePhotoPath': testFile.path,
        'profilePhotoName': 'selected_profile.jpg',
      });
      final repo = OnboardingRepositoryImpl(apiClient: mockClient, draftStorage: draftStorage);

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(_FakeTokenStorage()),
          draftStorageProvider.overrideWithValue(draftStorage),
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(onboardingStateProvider.notifier).loadInitialProgress();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ProfilePhotoScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify image size is displayed
      expect(find.byKey(const Key('selectedPhotoSizeText')), findsOneWidget);

      // Tap avatar circle
      await tester.tap(find.byKey(const Key('profilePhotoAvatarTap')));
      await tester.pumpAndSettle();

      // Verify action menu displays all 4 actions
      expect(find.text('Profile Photo Options'), findsOneWidget);
      expect(find.text('Preview photo'), findsOneWidget);
      expect(find.text('Take photo using camera'), findsOneWidget);
      expect(find.text('Choose photo from gallery'), findsOneWidget);
      expect(find.byKey(const Key('actionRemovePhoto')), findsOneWidget);

      // Tap Preview photo
      await tester.tap(find.text('Preview photo'));
      await tester.pumpAndSettle();

      // Preview dialog is visible with Close button
      expect(find.byKey(const Key('closePhotoPreviewButton')), findsOneWidget);

      // Close preview
      await tester.tap(find.byKey(const Key('closePhotoPreviewButton')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('closePhotoPreviewButton')), findsNothing);

      // Re-open action menu and tap Remove photo
      await tester.tap(find.byKey(const Key('profilePhotoAvatarTap')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('actionRemovePhoto')));
      await tester.pumpAndSettle();

      // Photo and size display should now be removed
      expect(find.byKey(const Key('selectedPhotoSizeText')), findsNothing);

      tempDir.deleteSync(recursive: true);
    });
  });
}
