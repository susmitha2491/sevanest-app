import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/services/location_service.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step5_roles_languages_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step6_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class MockBatch3LocationService extends LocationService {
  final bool isEnabled;
  final bool hasPermission;
  final LocationCoordinates? coordinates;
  final LocationException? errorToThrow;

  MockBatch3LocationService({
    this.isEnabled = true,
    this.hasPermission = true,
    this.coordinates,
    this.errorToThrow,
  });

  @override
  Future<bool> isLocationServiceEnabled() async => isEnabled;

  @override
  Future<bool> checkPermission() async => hasPermission;

  @override
  Future<bool> requestPermission() async => hasPermission;

  @override
  Future<LocationCoordinates> getCurrentPosition() async {
    if (errorToThrow != null) throw errorToThrow!;
    if (!isEnabled) {
      throw const LocationException(
        LocationFailureReason.serviceDisabled,
        'Location services are disabled on your device. Please enable GPS.',
      );
    }
    if (!hasPermission) {
      throw const LocationException(
        LocationFailureReason.permissionDenied,
        'Location permission was denied. Please allow location access in your device settings.',
      );
    }
    return coordinates ?? const LocationCoordinates(latitude: 17.4483, longitude: 78.3915);
  }
}

class MockBatch3OnboardingRepo implements OnboardingRepository {
  Map<String, dynamic>? lastStepData;
  List<String>? lastCategoryIds;
  List<String>? lastAreaIds;
  int? lastExpectedSalary;
  bool submitShouldSucceed = true;
  String? submitErrorMessage;
  Map<String, dynamic>? draftToReturn;

  @override
  Future<WorkerProfileModel?> getProfile() async =>
      const WorkerProfileModel(id: 'wp_1', name: 'Test Worker');

  @override
  Future<void> createProfile({required String name, String? dateOfBirth, String? gender}) async {}

  @override
  Future<void> updateProfileStep(Map<String, dynamic> stepData, {String? defaultName}) async {
    lastStepData = stepData;
  }

  @override
  Future<void> updateRoles(List<String> categoryIds) async {
    lastCategoryIds = categoryIds;
  }

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {
    lastAreaIds = areaIds;
  }

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async => const DocumentUploadInstructionModel(
    documentId: 'p_1',
    checkType: 'PHOTO',
    uploadUrl: 'https://mock.upload/photo',
    httpMethod: 'PUT',
    contentType: 'image/jpeg',
    maxBytes: 10485760,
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
    documentId: 'd_1',
    checkType: 'IDENTITY',
    uploadUrl: 'https://mock.upload/doc',
    httpMethod: 'PUT',
    contentType: 'application/pdf',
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
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [
    {'id': 'd3b07384-d113-40e1-a080-69229fbc62be', 'name': 'House Cleaning', 'code': 'CLEANING'},
    {'id': 'c4a12345-e678-4901-b234-56789abcdef0', 'name': 'Cooking & Chef', 'code': 'COOKING'},
  ];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async => [
    {'id': 'area_1', 'name': 'Kukatpally'},
    {'id': 'area_2', 'name': 'Madhapur'},
    {'id': 'area_3', 'name': 'Gachibowli'},
  ];

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async {
    if (latitude == 17.4483 && longitude == 78.3915) {
      return {'id': 'area_2', 'name': 'Madhapur'};
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async => {
    'minMinor': 1500000,
    'maxMinor': 3500000,
    'period': 'MONTH',
    'basis': 'Market benchmark',
  };

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(String categoryId) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {
    if (!submitShouldSucceed) {
      throw Exception(submitErrorMessage ?? 'categoryIds must contain only valid UUIDs');
    }
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'SUBMITTED',
        requiredChecks: [],
        checks: [],
      );

  @override
  Future<Map<String, dynamic>?> getDraft() async => draftToReturn;

  @override
  Future<void> saveDraft(Map<String, dynamic> data) async {
    draftToReturn = data;
  }

  @override
  Future<void> clearDraft() async {
    draftToReturn = null;
  }

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async => const WorkerProfileModel(id: 'wp_1', name: 'Test Worker');
}

class TestOnboardingNotifier extends OnboardingNotifier {
  final OnboardingWizardState _initial;
  TestOnboardingNotifier(this._initial);

  @override
  OnboardingWizardState build() => _initial;
}

Widget createTestApp(
  Widget child, {
  OnboardingRepository? repo,
  LocationService? locationService,
  OnboardingWizardState? initialState,
}) {
  return ProviderScope(
    overrides: [
      onboardingRepositoryProvider.overrideWithValue(
        repo ?? MockBatch3OnboardingRepo(),
      ),
      locationServiceProvider.overrideWithValue(
        locationService ?? MockBatch3LocationService(),
      ),
      if (initialState != null)
        onboardingStateProvider.overrideWith(
          () => TestOnboardingNotifier(initialState),
        ),
    ],
    child: MaterialApp(
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('BUG-011 and BUG-018: Preferred Location GPS Auto-Detection', () {
    testWidgets('Tapping Auto Detect shows GPS disabled error when location service is off', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final locService = MockBatch3LocationService(isEnabled: false);

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep6PreferencesScreen(onSubmit: () {}),
          locationService: locService,
        ),
      );
      await tester.pumpAndSettle();

      final autoDetectBtn = find.text('Auto-Detect');
      expect(autoDetectBtn, findsOneWidget);
      await tester.tap(autoDetectBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Location services are disabled on your device. Please enable GPS.'),
        findsOneWidget,
      );
    });

    testWidgets('Tapping Auto Detect shows permission denied message when permission rejected', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final locService = MockBatch3LocationService(isEnabled: true, hasPermission: false);

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep6PreferencesScreen(onSubmit: () {}),
          locationService: locService,
        ),
      );
      await tester.pumpAndSettle();

      final autoDetectBtn = find.text('Auto-Detect');
      await tester.tap(autoDetectBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Location permission was denied. Please allow location access in your device settings.'),
        findsOneWidget,
      );
    });

    testWidgets('Auto Detect successfully retrieves coordinates and resolves zone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final locService = MockBatch3LocationService(
        isEnabled: true,
        hasPermission: true,
        coordinates: const LocationCoordinates(latitude: 17.4483, longitude: 78.3915),
      );

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep6PreferencesScreen(onSubmit: () {}),
          locationService: locService,
        ),
      );
      await tester.pumpAndSettle();

      final autoDetectBtn = find.text('Auto-Detect');
      await tester.tap(autoDetectBtn);
      await tester.pumpAndSettle();

      expect(find.text('Auto-detected service zone: Madhapur'), findsOneWidget);
    });
  });

  group('BUG-012: Work Preferences: Salary Range (> ₹50,000)', () {
    testWidgets('Displays salary presets above ₹50,000 and tapping sets amount', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep6PreferencesScreen(onSubmit: () {}),
          initialState: const OnboardingWizardState(
            draftData: {'salaryPeriod': 'MONTH', 'expectedSalary': 18000},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check presets > 50,000 exist
      final p65k = find.text('₹65k');
      final p1L = find.text('₹1L');

      await tester.ensureVisible(p65k);
      expect(p65k, findsOneWidget);

      await tester.tap(p65k);
      await tester.pumpAndSettle();

      expect(find.text('65000'), findsOneWidget);

      await tester.ensureVisible(p1L);
      await tester.tap(p1L);
      await tester.pumpAndSettle();

      expect(find.text('100000'), findsOneWidget);
    });
  });

  group('BUG-013: Work Preferences: Experience Range (> 20 Years)', () {
    testWidgets('Step 5 displays experience presets > 20 years and tapping updates experience', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(OnboardingStep5RolesLanguagesScreen(onNext: () {})),
      );
      await tester.pumpAndSettle();

      final chip25 = find.text('25 Yrs');
      await tester.ensureVisible(chip25);
      expect(chip25, findsOneWidget);

      await tester.tap(chip25);
      await tester.pumpAndSettle();

      expect(find.text('25 Years'), findsOneWidget);
    });

    testWidgets('Custom experience dialog allows entering experience > 20 years', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(OnboardingStep5RolesLanguagesScreen(onNext: () {})),
      );
      await tester.pumpAndSettle();

      final customBtn = find.text('Custom...');
      await tester.ensureVisible(customBtn);
      await tester.tap(customBtn);
      await tester.pumpAndSettle();

      expect(find.text('Enter Years of Experience'), findsOneWidget);

      final input = find.byKey(const Key('customExperienceTextField'));
      await tester.enterText(input, '28');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();

      expect(find.text('28 Years'), findsOneWidget);
    });
  });

  group('BUG-014: Preferred Location Search and Custom Locations', () {
    testWidgets('Search field filters location chips and supports adding custom unlisted location', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(OnboardingStep6PreferencesScreen(onSubmit: () {})),
      );
      await tester.pumpAndSettle();

      final searchField = find.widgetWithText(TextField, 'Search or add location...');
      expect(searchField, findsOneWidget);

      // Search for non-existent area to trigger custom addition chip
      await tester.enterText(searchField, 'Banjara Hills');
      await tester.pumpAndSettle();

      final addCustomChip = find.byKey(const Key('addCustomLocationChip'));
      expect(addCustomChip, findsOneWidget);
      expect(find.text('Add "Banjara Hills"'), findsOneWidget);

      await tester.tap(addCustomChip);
      await tester.pumpAndSettle();

      // Location is now in the preferred locations list and selected
      expect(find.widgetWithText(FilterChip, 'Banjara Hills'), findsOneWidget);
    });
  });

  group('BUG-015: Available Timings Mutual Exclusivity', () {
    testWidgets('Selecting Full Day clears individual slots; selecting slot clears Full Day', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestApp(OnboardingStep6PreferencesScreen(onSubmit: () {})),
      );
      await tester.pumpAndSettle();

      final fullDayChip = find.widgetWithText(FilterChip, 'Full Day (08:00 - 18:00)');
      final morningChip = find.widgetWithText(FilterChip, 'Morning (08:00 - 12:00)');
      final eveningChip = find.widgetWithText(FilterChip, 'Evening (16:00 - 20:00)');

      // Initially Morning and Evening are selected by default
      FilterChip morningWidget = tester.widget(morningChip);
      FilterChip eveningWidget = tester.widget(eveningChip);
      FilterChip fullDayWidget = tester.widget(fullDayChip);

      expect(morningWidget.selected, isTrue);
      expect(eveningWidget.selected, isTrue);
      expect(fullDayWidget.selected, isFalse);

      // Select Full Day
      await tester.tap(fullDayChip);
      await tester.pumpAndSettle();

      morningWidget = tester.widget(morningChip);
      eveningWidget = tester.widget(eveningChip);
      fullDayWidget = tester.widget(fullDayChip);

      expect(fullDayWidget.selected, isTrue);
      expect(morningWidget.selected, isFalse);
      expect(eveningWidget.selected, isFalse);

      // Select Morning -> Full Day should be deselected
      await tester.tap(morningChip);
      await tester.pumpAndSettle();

      morningWidget = tester.widget(morningChip);
      fullDayWidget = tester.widget(fullDayChip);

      expect(morningWidget.selected, isTrue);
      expect(fullDayWidget.selected, isFalse);
    });
  });

  group('BUG-016: Review and Submit Success Confirmation', () {
    testWidgets('Shows confirmation dialog, and on success displays Application Submitted confirmation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool submitted = false;
      final repo = MockBatch3OnboardingRepo();

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep6PreferencesScreen(
            onSubmit: () {
              submitted = true;
            },
          ),
          repo: repo,
          initialState: const OnboardingWizardState(
            draftData: {'salaryPeriod': 'MONTH', 'expectedSalary': 18000},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Review and Submit button
      final submitBtn = find.widgetWithText(ElevatedButton, 'Review and Submit');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Submit for Verification?'), findsOneWidget);

      // Tap Confirm & Submit
      final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm & Submit');
      await tester.tap(confirmBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // BUG-016: Dedicated success confirmation dialog appears!
      expect(find.text('Application Submitted!'), findsOneWidget);
      expect(
        find.text(
          'Your profile and KYC documents have been submitted to the SevaNest operations team for verification. You can track your approval status anytime.',
        ),
        findsOneWidget,
      );

      // Tap View Verification Status
      final viewStatusBtn = find.byKey(const Key('viewVerificationStatusButton'));
      expect(viewStatusBtn, findsOneWidget);
      await tester.tap(viewStatusBtn);
      await tester.pumpAndSettle();

      expect(submitted, isTrue);
    });
  });

  group('BUG-017: Category ID Validation Error Sanitization', () {
    testWidgets('Backend UUID validation error is sanitized and does not show raw technical string', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = MockBatch3OnboardingRepo()
        ..submitShouldSucceed = false
        ..submitErrorMessage = 'categoryIds must contain only valid UUIDs';

      await tester.pumpWidget(
        createTestApp(
          OnboardingStep6PreferencesScreen(onSubmit: () {}),
          repo: repo,
          initialState: const OnboardingWizardState(
            draftData: {'salaryPeriod': 'MONTH', 'expectedSalary': 18000},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final submitBtn = find.widgetWithText(ElevatedButton, 'Review and Submit');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final confirmBtn = find.widgetWithText(ElevatedButton, 'Confirm & Submit');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Raw technical error must NOT be shown
      expect(find.text('categoryIds must contain only valid UUIDs'), findsNothing);

      // Sanitized user-friendly message is shown
      expect(
        find.text('Please select at least one standard service category. Custom services will be reviewed by our team.'),
        findsOneWidget,
      );
    });
  });
}
