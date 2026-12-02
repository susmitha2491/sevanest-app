import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/services/location_service.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/personal_details_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _MockOnboardingRepository implements OnboardingRepository {
  Map<String, dynamic>? draft;
  Map<String, dynamic>? resolveResponse;
  List<Map<String, dynamic>> serviceAreas = [
    {
      'id': 'area_hitech',
      'name': 'Hitec City',
      'city': 'Hyderabad',
      'pincode': '500081',
      'active': true,
    },
    {
      'id': 'area_kukatpally',
      'name': 'Kukatpally',
      'city': 'Hyderabad',
      'pincode': '500072',
      'active': true,
    },
    {
      'id': 'area_indiranagar',
      'name': 'Indiranagar',
      'city': 'Bengaluru',
      'pincode': '560038',
      'active': true,
    },
  ];

  @override
  Future<WorkerProfileModel?> getProfile() async => null;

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
  Future<Map<String, dynamic>?> getDraft() async => draft;

  @override
  Future<void> saveDraft(Map<String, dynamic> d) async {
    draft = Map<String, dynamic>.from(d);
  }

  @override
  Future<void> clearDraft() async {
    draft = null;
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(level: 'BASIC', applicationStatus: 'DRAFT');

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async {
    return resolveResponse ??
        {
          'id': 'area_hitech',
          'name': 'Hitec City',
          'city': 'Hyderabad',
          'pincode': '500081',
          'line': 'Phase 2 Near Cyber Towers',
        };
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      serviceAreas;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockLocationService extends LocationService {
  LocationCoordinates? mockCoords;
  LocationException? mockException;

  @override
  Future<LocationCoordinates> getCurrentPosition() async {
    if (mockException != null) {
      throw mockException!;
    }
    return mockCoords ??
        const LocationCoordinates(latitude: 17.4485, longitude: 78.3748);
  }
}

class _TestAuthNotifier extends AuthNotifier {
  final String testMobile;
  _TestAuthNotifier(this.testMobile);

  @override
  AuthState build() {
    return AuthState(
      status: AuthStatus.authenticated,
      pendingMobile: testMobile,
      session: AuthSession(
        accessToken: 'test_access_token',
        refreshToken: 'test_refresh_token',
        workerId: 'test_worker',
        mobile: testMobile,
      ),
    );
  }
}

void main() {
  group('BUG-22: Full Name validation message wrapping', () {
    testWidgets('Full Name input displays multi-line validation error without truncation', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _MockOnboardingRepository();
      repo.draft = {'phone': '9876543210'};

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
            authStateProvider.overrideWith(() => _TestAuthNotifier('9876543210')),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: PersonalDetailsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the name field (first TextField)
      final nameFieldFinder = find.byType(TextField).first;
      expect(nameFieldFinder, findsOneWidget);

      // Enter invalid characters (symbols/special chars)
      await tester.enterText(nameFieldFinder, 'John@#%');
      await tester.pumpAndSettle();

      // Tap Continue to trigger validation
      final continueButton = find.text('Continue');
      expect(continueButton, findsOneWidget);
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      // Check validation error
      final errorFinder = find.text('Name can only contain letters, spaces, and punctuation');
      expect(errorFinder, findsOneWidget);

      // Verify TextField InputDecoration has errorMaxLines >= 3
      final textField = tester.widget<TextField>(nameFieldFinder);
      expect(textField.decoration?.errorMaxLines, greaterThanOrEqualTo(3));
    });
  });

  group('BUG-23: Registered mobile number lock explanation', () {
    testWidgets('Displays lock icon and explanation that mobile is locked for security', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _MockOnboardingRepository();
      repo.draft = {'phone': '9876543210'};

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
            authStateProvider.overrideWith(() => _TestAuthNotifier('9876543210')),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: PersonalDetailsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify lock icon is rendered
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

      // Verify helper explanation text is displayed
      expect(
        find.textContaining('This mobile number is verified via OTP and locked for security'),
        findsOneWidget,
      );

      // Verify "Change" button is available
      expect(find.text('Change'), findsOneWidget);

      // Verify phone number is read-only (not a TextField) and formatted
      expect(find.text('+91 98765 43210'), findsOneWidget);
    });
  });

  group('BUG-24: Missing "Use My Current Location" option on Step 5', () {
    testWidgets('Prominent "Use My Current Location" button triggers location detection', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _MockOnboardingRepository();
      final locService = _MockLocationService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
            locationServiceProvider.overrideWithValue(locService),
            authStateProvider.overrideWith(() => _TestAuthNotifier('9876543210')),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: AddressScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find "Use My Current Location" button by key
      final locationButton = find.byKey(const Key('useCurrentLocationButton'));
      expect(locationButton, findsOneWidget);
      expect(find.text('Use My Current Location'), findsOneWidget);

      // Tap the location button
      await tester.ensureVisible(locationButton);
      await tester.tap(locationButton);
      await tester.pump(); // Start async call

      // Verify settling updates address fields
      await tester.pumpAndSettle();

      // Verify resolved service area data populated in text fields
      expect(find.text('Phase 2 Near Cyber Towers'), findsOneWidget);
      expect(find.text('Hitec City'), findsWidgets);
      expect(find.text('Hyderabad'), findsWidgets);
      expect(find.text('500081'), findsOneWidget);
    });
  });

  group('BUG-25: Emergency contact validation message is truncated', () {
    testWidgets('Emergency phone field displays full duplicate phone error with errorMaxLines >= 3', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _MockOnboardingRepository();
      repo.draft = {
        'phone': '9876543210',
        'line': 'Flat 101, Test App',
        'area': 'Hitec City',
        'city': 'Hyderabad',
        'pincode': '500081',
        'emergencyRelation': 'Friend',
      };

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
            authStateProvider.overrideWith(() => _TestAuthNotifier('9876543210')),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: AddressScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter emergency contact name and phone matching registered mobile
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(5), 'Jane Doe'); // emergency contact name
      await tester.enterText(textFields.at(6), '9876543210'); // same as registered mobile
      await tester.pumpAndSettle();

      // Tap Continue to trigger validation
      final continueButton = find.text('Continue');
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      // Check full message is displayed
      const expectedError =
          'Emergency contact number cannot be the same as your registered mobile number.';
      expect(find.text(expectedError), findsOneWidget);

      // Verify the TextField decoration has errorMaxLines >= 3
      final emergencyPhoneWidget = tester.widget<TextField>(textFields.at(6));
      expect(emergencyPhoneWidget.decoration?.errorMaxLines, greaterThanOrEqualTo(3));
    });
  });

  group('BUG-26: Home Address search suggestions and population', () {
    testWidgets('Searching an area displays backend service area suggestions and populates fields on select', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _MockOnboardingRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
            authStateProvider.overrideWith(() => _TestAuthNotifier('9876543210')),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: AddressScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the search input
      final searchInput = find.byKey(const Key('homeAddressSearchInput'));
      expect(searchInput, findsOneWidget);

      // Type "Hitec" to filter suggestions
      await tester.enterText(searchInput, 'Hitec');
      await tester.pumpAndSettle();

      // Verify suggestions container is visible
      expect(find.byKey(const Key('addressSearchSuggestionsContainer')), findsOneWidget);
      expect(find.text('Hitec City'), findsOneWidget);

      // Tap the suggestion item
      final suggestionItem = find.byKey(const Key('suggestion_area_hitech'));
      expect(suggestionItem, findsOneWidget);
      await tester.tap(suggestionItem);
      await tester.pumpAndSettle();

      // Verify fields got populated
      expect(find.text('Hitec City'), findsWidgets);
      expect(find.text('Hyderabad'), findsWidgets);
      expect(find.text('500081'), findsOneWidget);

      // Verify suggestions container is dismissed after selection
      expect(find.byKey(const Key('addressSearchSuggestionsContainer')), findsNothing);
    });
  });
}
