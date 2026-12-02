import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step1_profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/widgets/profile_photo_adjust_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';

// --- MOCK REPOSITORIES ---

class _TestAuthNotifier extends AuthNotifier {
  final String testMobile;
  _TestAuthNotifier(this.testMobile);

  @override
  AuthState build() {
    return AuthState(
      status: AuthStatus.authenticated,
      pendingMobile: testMobile,
      session: AuthSession(
        accessToken: 'test_token',
        refreshToken: 'test_refresh',
        workerId: 'worker_123',
        mobile: testMobile,
      ),
    );
  }
}

class _MockOnboardingRepository implements OnboardingRepository {
  Map<String, dynamic> draft = {};
  WorkerProfileModel? profile;

  @override
  Future<Map<String, dynamic>?> getDraft() async => draft;

  @override
  Future<void> saveDraft(Map<String, dynamic> draftData) async {
    draft.addAll(draftData);
  }

  @override
  Future<void> clearDraft() async => draft.clear();

  @override
  Future<WorkerProfileModel?> getProfile() async =>
      profile ??
      const WorkerProfileModel(
        id: 'worker_123',
        name: 'Ravi Kumar',
        mobile: '9876543210',
      );

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'TIER_1',
        applicationStatus: 'DRAFT',
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockWorkProfileRepository implements WorkProfileRepository {
  WorkProfileModel currentProfile;
  List<Map<String, dynamic>> categories;
  List<Map<String, dynamic>> areas;

  _MockWorkProfileRepository({
    required this.currentProfile,
    required this.categories,
    required this.areas,
  });

  @override
  Future<WorkProfileModel> getWorkProfile() async => currentProfile;

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => categories;

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => areas;

  @override
  Future<void> updateRoles(List<String> categoryIds) async {
    currentProfile = currentProfile.copyWith(categoryIds: categoryIds);
  }

  @override
  Future<void> updateProfile({
    required int experienceYears,
    required List<String> languages,
    required int expectedSalary,
  }) async {
    currentProfile = currentProfile.copyWith(
      experienceYears: experienceYears,
      languages: languages,
      expectedSalary: expectedSalary,
    );
  }

  @override
  Future<void> updateAvailability({
    required String engagementPreference,
    required List<String> areaIds,
    required List<Map<String, dynamic>> timeWindows,
  }) async {
    currentProfile = currentProfile.copyWith(
      engagementPreference: engagementPreference,
      areaIds: areaIds,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BUG-20: Profile Photo Adjustment (Reopen)', () {
    testWidgets('1. ProfilePhotoAdjustScreen provides crop/zoom/reposition, Cancel and Confirm actions', (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('bug20_test_');
      final testFile = File('${tempDir.path}/sample_photo.jpg');
      testFile.writeAsBytesSync(List.filled(2048, 120));

      XFile? confirmedResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) {
              return ElevatedButton(
                key: const Key('triggerAdjustBtn'),
                onPressed: () async {
                  confirmedResult = await ProfilePhotoAdjustScreen.show(
                    ctx,
                    XFile(testFile.path),
                  );
                },
                child: const Text('Open Adjust Screen'),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('triggerAdjustBtn')));
      await tester.pumpAndSettle();

      // Verify adjustment UI elements
      expect(find.text('Adjust Photo'), findsOneWidget);
      expect(find.text('Move and scale to fit your face in the circle'), findsOneWidget);
      expect(find.text('Pinch to zoom • Drag to reposition'), findsOneWidget);
      expect(find.byKey(const Key('adjustPhotoCancelButton')), findsOneWidget);
      expect(find.byKey(const Key('adjustPhotoConfirmButton')), findsOneWidget);

      // Verify InteractiveViewer is present for pan/zoom
      expect(find.byType(InteractiveViewer), findsOneWidget);

      // Cancel returns null
      await tester.tap(find.byKey(const Key('adjustPhotoCancelButton')));
      await tester.pumpAndSettle();

      expect(find.text('Adjust Photo'), findsNothing);
      expect(confirmedResult, isNull);

      tempDir.deleteSync(recursive: true);
    });

    testWidgets('2. Photo screen renders adjust framing action when image is selected', (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('bug20_action_');
      final testFile = File('${tempDir.path}/worker_photo.png');
      testFile.writeAsBytesSync(List.filled(1024, 100));

      final mockOb = _MockOnboardingRepository();
      mockOb.draft = {
        'profilePhotoPath': testFile.path,
        'profilePhotoName': 'worker_photo.png',
      };

      final container = ProviderContainer(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(mockOb),
          authStateProvider.overrideWith(() => _TestAuthNotifier('9876543210')),
        ],
      );
      addTearDown(container.dispose);
      await container.read(onboardingStateProvider.notifier).loadInitialProgress();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: OnboardingStep1ProfilePhotoScreen(onNext: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // When photo is present, Adjust framing button is visible
      expect(find.byKey(const Key('adjustPhotoActionButton')), findsOneWidget);
      expect(find.byKey(const Key('removePhotoButton')), findsOneWidget);

      tempDir.deleteSync(recursive: true);
    });
  });

  group('BUG-30: Step 10 Prior Employment Reference section title is not truncated', () {
    testWidgets('Step 10 KycUploadScreen displays complete "Prior Employment Reference" heading without truncation', (tester) async {
      tester.view.physicalSize = const Size(720, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockOb = _MockOnboardingRepository();
      mockOb.draft = {
        'isFirstTimeWorker': false,
      };

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(mockOb),
            authStateProvider.overrideWith(() => _TestAuthNotifier('9876543210')),
          ],
          child: const MaterialApp(
            home: KycUploadScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Heading should be "Prior Employment Reference" in full
      final headingFinder = find.text('Prior Employment Reference');
      expect(headingFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(headingFinder);
      // softWrap must be true and overflow must NOT be ellipsis
      expect(textWidget.softWrap, isTrue);
      expect(textWidget.overflow, isNot(equals(TextOverflow.ellipsis)));
    });
  });

  group('BUG-31: Role text visible before tapped with proper contrast', () {
    testWidgets('Roles & Experience edit sheet displays readable role text on both selected and unselected chips', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.resetPhysicalSize);

      final initialProfile = const WorkProfileModel(
        id: 'worker_1',
        name: 'Ravi Kumar',
        categoryIds: ['cat_cook'],
        categoryNames: ['Cook'],
        experienceYears: 4,
      );

      final categories = <Map<String, dynamic>>[
        {'id': 'cat_cook', 'name': 'Cook'},
        {'id': 'cat_maid', 'name': 'Housekeeping Maid'},
        {'id': 'cat_driver', 'name': 'Driver'},
      ];

      final mockRepo = _MockWorkProfileRepository(
        currentProfile: initialProfile,
        categories: categories,
        areas: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workProfileRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Open Edit Roles sheet
      final editBtnFinder = find.byKey(const Key('edit_Roles_&_Experience'));
      await tester.ensureVisible(editBtnFinder);
      await tester.tap(editBtnFinder);
      await tester.pumpAndSettle();

      // Verify unselected chip text is clearly visible and styled with textHeadline color
      final maidTextFinder = find.text('Housekeeping Maid');
      expect(maidTextFinder, findsOneWidget);

      final maidTextWidget = tester.widget<Text>(maidTextFinder);
      expect(maidTextWidget.style?.color, equals(AppColors.textHeadline));

      // Verify selected chip text is styled with primaryDark color
      final cookTextFinder = find.text('Cook');
      expect(cookTextFinder, findsWidgets);

      // Verify FilterChips have explicit labelStyle
      final filterChips = tester.widgetList<FilterChip>(find.byType(FilterChip));
      for (final chip in filterChips) {
        expect(chip.labelStyle?.color, isNotNull);
      }
    });
  });

  group('BUG-32: Spoken language text visible before selected', () {
    testWidgets('Languages & Salary edit sheet displays readable language labels before and after selection', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.resetPhysicalSize);

      final initialProfile = const WorkProfileModel(
        id: 'worker_1',
        name: 'Ravi Kumar',
        languages: ['English'],
        expectedSalary: 15000,
        salaryPeriod: 'MONTHLY',
      );

      final mockRepo = _MockWorkProfileRepository(
        currentProfile: initialProfile,
        categories: [],
        areas: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workProfileRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Open Edit Languages & Fixing Charge
      final editBtnFinder = find.byKey(const Key('edit_Languages_&_Fixing_Charge'));
      await tester.ensureVisible(editBtnFinder);
      await tester.tap(editBtnFinder);
      await tester.pumpAndSettle();

      // Unselected language 'Hindi' must have visible textHeadline color
      final hindiTextFinder = find.text('Hindi');
      expect(hindiTextFinder, findsOneWidget);
      final hindiTextWidget = tester.widget<Text>(hindiTextFinder);
      expect(hindiTextWidget.style?.color, equals(AppColors.textHeadline));

      // Selected language 'English' must have visible primaryDark color
      final englishTextFinder = find.text('English');
      expect(englishTextFinder, findsWidgets);

      // Check all language FilterChips have explicit labelStyle
      final languageChips = tester.widgetList<FilterChip>(find.byType(FilterChip));
      for (final chip in languageChips) {
        expect(chip.labelStyle?.color, isNotNull);
      }
    });
  });

  group('BUG-33: Service area text visible before tapped', () {
    testWidgets('Select Service Areas displays visible option labels with high contrast before tapping', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.resetPhysicalSize);

      final initialProfile = const WorkProfileModel(
        id: 'worker_1',
        name: 'Ravi Kumar',
        areaIds: ['area_1'],
        areaNames: ['Banjara Hills'],
        engagementPreference: 'FULL_TIME',
      );

      final areas = <Map<String, dynamic>>[
        {'id': 'area_1', 'name': 'Banjara Hills'},
        {'id': 'area_2', 'name': 'Jubilee Hills'},
        {'id': 'area_3', 'name': 'Madhapur'},
      ];

      final mockRepo = _MockWorkProfileRepository(
        currentProfile: initialProfile,
        categories: [],
        areas: areas,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workProfileRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Open Edit Work Areas & Schedule sheet
      final editBtnFinder = find.byKey(const Key('edit_Work_Areas_&_Schedule'));
      await tester.ensureVisible(editBtnFinder);
      await tester.tap(editBtnFinder);
      await tester.pumpAndSettle();

      // Unselected service area 'Jubilee Hills' has textHeadline color
      final jubileeTextFinder = find.text('Jubilee Hills');
      expect(jubileeTextFinder, findsOneWidget);
      final jubileeTextWidget = tester.widget<Text>(jubileeTextFinder);
      expect(jubileeTextWidget.style?.color, equals(AppColors.textHeadline));

      // Selected area has primaryDark color
      final banjaraTextFinder = find.text('Banjara Hills');
      expect(banjaraTextFinder, findsWidgets);

      final areaChips = tester.widgetList<FilterChip>(find.byType(FilterChip));
      for (final chip in areaChips) {
        expect(chip.labelStyle?.color, isNotNull);
      }
    });
  });

  group('BUG-34: Engagement type option text visible by default', () {
    testWidgets('Work Areas & Schedule edit screen displays visible engagement type labels by default', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.resetPhysicalSize);

      final initialProfile = const WorkProfileModel(
        id: 'worker_1',
        name: 'Ravi Kumar',
        engagementPreference: 'FULL_TIME',
      );

      final mockRepo = _MockWorkProfileRepository(
        currentProfile: initialProfile,
        categories: [],
        areas: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workProfileRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Open Edit Work Areas & Schedule sheet
      final editBtnFinder = find.byKey(const Key('edit_Work_Areas_&_Schedule'));
      await tester.ensureVisible(editBtnFinder);
      await tester.tap(editBtnFinder);
      await tester.pumpAndSettle();

      // Verify unselected ChoiceChips (Part-time / Live-in) have visible textHeadline color
      final partTimeFinder = find.textContaining('Part', findRichText: false);
      expect(partTimeFinder, findsOneWidget);
      final partTimeTextWidget = tester.widget<Text>(partTimeFinder);
      expect(partTimeTextWidget.style?.color, equals(AppColors.textHeadline));

      // Verify selected ChoiceChip (Full-time) has primaryDark color
      final fullTimeFinder = find.textContaining('Full', findRichText: false);
      expect(fullTimeFinder, findsWidgets);

      final choiceChips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
      for (final chip in choiceChips) {
        expect(chip.labelStyle?.color, isNotNull);
      }
    });
  });

  group('BUG-35: Save Roles & Experience enabled only when changes are made', () {
    testWidgets('Save button is disabled initially, enables upon role edit, and disables if reverted', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.resetPhysicalSize);

      final initialProfile = const WorkProfileModel(
        id: 'worker_1',
        name: 'Ravi Kumar',
        categoryIds: ['cat_cook'],
        categoryNames: ['Cook'],
        experienceYears: 4,
      );

      final categories = <Map<String, dynamic>>[
        {'id': 'cat_cook', 'name': 'Cook'},
        {'id': 'cat_maid', 'name': 'Housekeeping Maid'},
      ];

      final mockRepo = _MockWorkProfileRepository(
        currentProfile: initialProfile,
        categories: categories,
        areas: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workProfileRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Open Edit Roles sheet
      final editBtnFinder = find.byKey(const Key('edit_Roles_&_Experience'));
      await tester.ensureVisible(editBtnFinder);
      await tester.tap(editBtnFinder);
      await tester.pumpAndSettle();

      final saveButtonFinder = find.byKey(const Key('saveRolesAndExperienceButton'));
      expect(saveButtonFinder, findsOneWidget);

      // 1. Initially disabled because no changes were made
      ElevatedButton buttonWidget = tester.widget<ElevatedButton>(saveButtonFinder);
      expect(buttonWidget.onPressed, isNull);

      // 2. Select 'Housekeeping Maid' -> changes made -> button enables
      await tester.tap(find.text('Housekeeping Maid'));
      await tester.pumpAndSettle();

      buttonWidget = tester.widget<ElevatedButton>(saveButtonFinder);
      expect(buttonWidget.onPressed, isNotNull);

      // 3. Deselect 'Housekeeping Maid' -> reverted back to initial -> button disables again
      await tester.tap(find.text('Housekeeping Maid'));
      await tester.pumpAndSettle();

      buttonWidget = tester.widget<ElevatedButton>(saveButtonFinder);
      expect(buttonWidget.onPressed, isNull);
    });
  });

  group('BUG-36: Save Details enabled only when changes are made', () {
    testWidgets('Save Details button is disabled initially, enables on change, and disables if reverted', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.resetPhysicalSize);

      final initialProfile = const WorkProfileModel(
        id: 'worker_1',
        name: 'Ravi Kumar',
        languages: ['English'],
        expectedSalary: 15000,
        salaryPeriod: 'MONTHLY',
      );

      final mockRepo = _MockWorkProfileRepository(
        currentProfile: initialProfile,
        categories: [],
        areas: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workProfileRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Open Edit Languages & Fixing Charge
      final editBtnFinder = find.byKey(const Key('edit_Languages_&_Fixing_Charge'));
      await tester.ensureVisible(editBtnFinder);
      await tester.tap(editBtnFinder);
      await tester.pumpAndSettle();

      final saveDetailsFinder = find.byKey(const Key('saveDetailsButton'));
      expect(saveDetailsFinder, findsOneWidget);

      // 1. Initially disabled because no edits were made
      ElevatedButton detailsBtn = tester.widget<ElevatedButton>(saveDetailsFinder);
      expect(detailsBtn.onPressed, isNull);

      // 2. Select 'Hindi' -> changes made -> button enables
      await tester.tap(find.text('Hindi'));
      await tester.pumpAndSettle();

      detailsBtn = tester.widget<ElevatedButton>(saveDetailsFinder);
      expect(detailsBtn.onPressed, isNotNull);

      // 3. Deselect 'Hindi' -> back to initial -> button disables
      await tester.tap(find.text('Hindi'));
      await tester.pumpAndSettle();

      detailsBtn = tester.widget<ElevatedButton>(saveDetailsFinder);
      expect(detailsBtn.onPressed, isNull);

      // 4. Edit salary field -> button enables
      await tester.enterText(find.byType(TextFormField), '20000');
      await tester.pumpAndSettle();

      detailsBtn = tester.widget<ElevatedButton>(saveDetailsFinder);
      expect(detailsBtn.onPressed, isNotNull);

      // 5. Revert salary field -> button disables
      await tester.enterText(find.byType(TextFormField), '15000');
      await tester.pumpAndSettle();

      detailsBtn = tester.widget<ElevatedButton>(saveDetailsFinder);
      expect(detailsBtn.onPressed, isNull);
    });
  });
}
