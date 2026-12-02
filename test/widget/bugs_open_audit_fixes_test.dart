import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/services/location_service.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step4_reference_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_experience_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _MockOnboardingRepository implements OnboardingRepository {
  Map<String, dynamic>? draft;
  Map<String, dynamic>? resolveResponse;
  Map<String, dynamic>? lastUpdatedStep;
  Map<String, dynamic>? savedPreviousEmployer;
  List<Map<String, dynamic>> serviceAreas = [
    {
      'id': 'area_banjara',
      'name': 'Banjara Hills',
      'city': 'Hyderabad',
      'pincode': '500034',
      'active': true,
    },
    {
      'id': 'area_hitech',
      'name': 'Hitec City',
      'city': 'Hyderabad',
      'pincode': '500081',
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
  }) async {
    lastUpdatedStep = Map<String, dynamic>.from(stepData);
    if (stepData['previousEmployer'] != null) {
      savedPreviousEmployer =
          stepData['previousEmployer'] as Map<String, dynamic>;
    }
  }

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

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
          'id': 'area_banjara',
          'name': 'Banjara Hills',
          'city': 'Hyderabad',
          'pincode': '500034',
        };
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async {
    if (city != null && city.toLowerCase().contains('kurnool')) {
      return [
        {
          'id': 'area_kurnool_main',
          'name': 'Kurnool Old City',
          'city': 'Kurnool',
          'pincode': '518001',
          'active': true,
        }
      ];
    }
    return serviceAreas;
  }

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [];

  @override
  Future<void> updateRoles(List<String> roleCategoryIds) async {}

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  Future<WorkerProfileModel> savePreviousEmployer({
    required String name,
    required String phone,
    String? relationship,
  }) async {
    savedPreviousEmployer = {
      'name': name,
      'mobile': phone,
      'relationship': relationship,
    };
    return const WorkerProfileModel(name: 'Test Worker');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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
        accessToken: 'test_access',
        refreshToken: 'test_refresh',
        workerId: 'test_worker',
        mobile: testMobile,
      ),
    );
  }
}

class _MockLocationService extends LocationService {
  @override
  Future<LocationCoordinates> getCurrentPosition() async {
    return const LocationCoordinates(latitude: 17.4156, longitude: 78.4357);
  }
}

void main() {
  group('BUG-010: Language selection options & Other option', () {
    testWidgets('WorkExperienceScreen offers comprehensive languages and Other custom text input', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _MockOnboardingRepository();
      repo.draft = {'experienceYears': 3};

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            routes: {
              RouteNames.workPreferences: (_) => const Scaffold(),
            },
            home: const Scaffold(
              body: WorkExperienceScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify comprehensive language options exist (including Telugu, Tamil, Kannada, etc.)
      expect(find.text('Telugu'), findsOneWidget);
      expect(find.text('Hindi'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Tamil'), findsOneWidget);
      expect(find.text('Kannada'), findsOneWidget);
      expect(find.text('Marathi'), findsOneWidget);
      expect(find.text('Odia'), findsOneWidget);

      // Verify 'Other' chip exists
      final otherChip = find.byKey(const Key('otherLanguageChip'));
      expect(otherChip, findsOneWidget);

      // Tap 'Other' chip to open custom language input
      await tester.ensureVisible(otherChip);
      await tester.tap(otherChip);
      await tester.pumpAndSettle();

      // Verify custom language text input appears
      final customInput = find.byKey(const Key('otherLanguageTextInput'));
      expect(customInput, findsOneWidget);

      // Type a custom dialect/language e.g. "Tulu"
      await tester.enterText(customInput, 'Tulu');
      await tester.pumpAndSettle();

      // Verify 'Tulu' or 'Other' appears in preferred language options
      expect(find.byKey(const Key('preferredOtherLanguageChip')), findsOneWidget);
      expect(find.text('Tulu'), findsWidgets);

      // Select an experience level
      await tester.tap(find.text('3-5 years'));
      await tester.pumpAndSettle();

      // Select Telugu and tap Continue
      final teluguChip = find.text('Telugu');
      await tester.tap(teluguChip);
      await tester.pumpAndSettle();

      final continueBtn = find.text('Continue');
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Verify repository received the updated languages list including the custom language
      expect(repo.lastUpdatedStep, isNotNull);
      final languagesSent = repo.lastUpdatedStep!['languages'] as List;
      expect(languagesSent, contains('te'));
      expect(languagesSent.any((l) => l == 'tu' || l == 'Tulu'), isTrue);
    });
  });

  group('BUG-26: Home Address search suggestions and population', () {
    testWidgets('Home Address search displays backend suggestions and populates address on selection', (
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

      final searchInput = find.byKey(const Key('homeAddressSearchInput'));
      expect(searchInput, findsOneWidget);

      // Type "Banjara" into search field
      await tester.enterText(searchInput, 'Banjara');
      await tester.pumpAndSettle();

      // Suggestions dropdown should be visible
      expect(find.byKey(const Key('addressSearchSuggestionsContainer')), findsOneWidget);
      expect(find.text('Banjara Hills'), findsOneWidget);

      // Tap the suggestion
      final suggestion = find.byKey(const Key('suggestion_area_banjara'));
      expect(suggestion, findsOneWidget);
      await tester.tap(suggestion);
      await tester.pumpAndSettle();

      // Verify fields are populated
      expect(find.text('Banjara Hills'), findsWidgets);
      expect(find.text('Hyderabad'), findsWidgets);
      expect(find.text('500034'), findsWidgets);

      // Verify suggestions container is dismissed after selection
      expect(find.byKey(const Key('addressSearchSuggestionsContainer')), findsNothing);

      // Verify current location button is still intact
      expect(find.byKey(const Key('useCurrentLocationButton')), findsOneWidget);
    });

    testWidgets('Home Address search queries backend for out-of-initial-list query e.g. Kurnool', (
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

      final searchInput = find.byKey(const Key('homeAddressSearchInput'));

      // Type "Kurnool" which triggers backend search
      await tester.enterText(searchInput, 'Kurnool');
      await tester.pumpAndSettle();

      // Suggestions should appear with Kurnool from backend
      expect(find.byKey(const Key('addressSearchSuggestionsContainer')), findsOneWidget);
      expect(find.text('Kurnool Old City'), findsOneWidget);

      // Select it
      final suggestion = find.byKey(const Key('suggestion_area_kurnool_main'));
      await tester.tap(suggestion);
      await tester.pumpAndSettle();

      expect(find.text('Kurnool Old City'), findsWidgets);
      expect(find.text('Kurnool'), findsOneWidget);
      expect(find.text('518001'), findsOneWidget);
    });
  });

  group('BUG-27: Hyderabad address placeholders', () {
    testWidgets('Area, City, and Pincode fields show Hyderabad placeholders instead of Bengaluru', (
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

      // Verify Area placeholder is Hyderabad example
      expect(find.text('e.g. Banjara Hills'), findsOneWidget);
      expect(find.text('e.g. Indiranagar'), findsNothing);

      // Verify City placeholder is Hyderabad
      expect(find.text('Hyderabad'), findsOneWidget);
      expect(find.text('Bengaluru'), findsNothing);

      // Verify Pincode placeholder is Hyderabad pincode
      expect(find.text('500034'), findsOneWidget);
      expect(find.text('560038'), findsNothing);
    });
  });

  group('BUG-28: Always-visible +91 prefix on Previous Employer contact', () {
    testWidgets('+91 prefix is visible before focus, during typing, and after blur', (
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
            home: Scaffold(
              body: OnboardingStep4ReferenceScreen(
                onNext: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Before focus: verify '+91' is rendered and visible
      expect(find.text('+91'), findsOneWidget);

      // 2. Focus and type phone number into referee phone field
      final textFields = find.byType(TextFormField);
      final phoneField = textFields.at(1); // Employer/referee phone field
      await tester.tap(phoneField);
      await tester.pumpAndSettle();
      expect(find.text('+91'), findsOneWidget);

      await tester.enterText(phoneField, '9123456789');
      await tester.pumpAndSettle();

      // Verify '+91' remains visible while typing
      expect(find.text('+91'), findsOneWidget);
      expect(find.text('9123456789'), findsOneWidget);

      // 3. Blur by tapping another field
      final nameField = textFields.at(0);
      await tester.tap(nameField);
      await tester.pumpAndSettle();

      // Verify '+91' remains visible after blur
      expect(find.text('+91'), findsOneWidget);
    });
  });

  group('BUG-29: Previous Employer / Supervisor Name validation', () {
    testWidgets('Rejects numeric characters in employer/referee name with clear error', (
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
            home: Scaffold(
              body: OnboardingStep4ReferenceScreen(
                onNext: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFields = find.byType(TextFormField);
      final nameField = textFields.at(0);
      final phoneField = textFields.at(1);

      // Enter numbers into employer name (e.g., 'Raj123' or '12345')
      await tester.enterText(nameField, 'Raj123');
      await tester.enterText(phoneField, '9123456789');
      await tester.pumpAndSettle();

      // Tap Next/Continue
      final nextBtn = find.text('Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      // Validation error must appear rejecting numbers
      expect(find.text('Employer name cannot contain numbers'), findsOneWidget);
      expect(repo.savedPreviousEmployer, isNull);

      // Now enter valid alphabetic name with standard punctuation (e.g. 'Anand Sharma')
      await tester.enterText(nameField, 'Anand Sharma');
      await tester.pumpAndSettle();

      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      // Error disappears and employer details are saved
      expect(find.text('Employer name cannot contain numbers'), findsNothing);
      expect(repo.savedPreviousEmployer?['name'], 'Anand Sharma');
      expect(repo.savedPreviousEmployer?['mobile'], '9123456789');
    });
  });
}
