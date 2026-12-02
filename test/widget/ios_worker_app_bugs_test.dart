import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/constants/category_engagement_config.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/my_work_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/register_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/splash_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/about_screen.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/screens/ratings_received_screen.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/state/ratings_state.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/create_support_request_screen.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_screen.dart';
import 'package:sevanest_worker_app/features/support/presentation/state/support_state.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

class MockSupportNotifier extends SupportNotifier {
  @override
  SupportState build() => const SupportState(isLoading: false, tickets: []);

  @override
  Future<void> loadTickets({String? tab}) async {}

  @override
  Future<void> loadCategories() async {}
}

class MockWorkBookingNotifier extends WorkBookingNotifier {
  @override
  WorkBookingState build() => const WorkBookingState(isLoading: false, bookings: []);

  @override
  Future<void> loadBookings() async {}
}

class MockRatingsNotifier extends RatingsNotifier {
  @override
  RatingsState build() => const RatingsState(isLoading: false, ratings: []);

  @override
  Future<void> loadRatings() async {}
}

class MockOnboardingPrefsNotifier extends OnboardingNotifier {
  final Map<String, dynamic> initialDraft;
  MockOnboardingPrefsNotifier(this.initialDraft);

  @override
  OnboardingWizardState build() {
    return OnboardingWizardState(draftData: initialDraft);
  }
}

class FakeOnboardingRepo implements OnboardingRepository {
  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('iOS Worker App Bugs Verification', () {
    testWidgets('BUG-IOS-WA-001: Register screen has separated Sign In tap target', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Already registered? '), findsOneWidget);
      expect(find.byKey(const Key('registerSignInLink')), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
    });

    testWidgets('BUG-IOS-WA-002: Welcome / Splash screen removed unlinked agreement text', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SplashScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('agree to our Terms of Service'), findsNothing);
    });

    testWidgets('BUG-IOS-WA-011: OnboardingHeader renders back button when onBack is provided', (tester) async {
      bool backTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OnboardingHeader(
              stepId: 'TEST_STEP',
              onBack: () => backTapped = true,
            ),
          ),
        ),
      );

      final backBtn = find.byKey(const Key('onboardingHeaderBackButton'));
      expect(backBtn, findsOneWidget);
      await tester.tap(backBtn);
      expect(backTapped, isTrue);
    });

    testWidgets('BUG-IOS-WA-012: Support screen differentiates Safety Concern card with distinct icon and key', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supportStateProvider.overrideWith(() => MockSupportNotifier()),
          ],
          child: const MaterialApp(
            home: SupportScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('safetyConcernActionCard')), findsOneWidget);
      expect(find.text('Safety concern'), findsOneWidget);
      expect(find.byIcon(Icons.health_and_safety_rounded), findsOneWidget);
    });

    testWidgets('BUG-IOS-WA-013: CreateSupportRequestScreen displays emergency protection banner for safety concern', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supportStateProvider.overrideWith(() => MockSupportNotifier()),
            workBookingStateProvider.overrideWith(() => MockWorkBookingNotifier()),
          ],
          child: const MaterialApp(
            home: CreateSupportRequestScreen(isSafetyConcern: true),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Safety & Workplace Protection'), findsOneWidget);
      expect(find.textContaining('contact local emergency authorities (112) immediately'), findsOneWidget);
    });

    testWidgets('BUG-IOS-WA-018: My Work screen uses consistent "Browse Job Requests" button text', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workBookingStateProvider.overrideWith(() => MockWorkBookingNotifier()),
          ],
          child: const MaterialApp(
            home: MyWorkScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Browse Job Requests'), findsOneWidget);
      expect(find.text('Browse Jobs'), findsNothing);
    });

    test('BUG-IOS-WA-020: Language formatters capitalize ISO language codes and resolve full names', () {
      expect(DisplayFormatters.formatLanguage('en'), equals('English'));
      expect(DisplayFormatters.formatLanguage('hi'), equals('Hindi'));
      expect(DisplayFormatters.formatLanguage('te'), equals('Telugu'));
      expect(DisplayFormatters.formatLanguageCode('en'), equals('En'));
      expect(DisplayFormatters.formatLanguageCode('hi'), equals('Hi'));
      expect(DisplayFormatters.formatLanguageCode('te'), equals('Te'));
    });

    testWidgets('BUG-IOS-WA-025: Ratings screen removed redundant "Find Job Opportunities" button', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ratingsStateProvider.overrideWith(() => MockRatingsNotifier()),
          ],
          child: const MaterialApp(
            home: RatingsReceivedScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Customer Reviews'), findsOneWidget);
      expect(find.text('Find Job Opportunities'), findsNothing);
    });

    testWidgets('BUG-IOS-WA-008: WorkPreferencesScreen shows only House Maid engagements (Part-time, Full-time, Live-in)', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingStateProvider.overrideWith(
              () => MockOnboardingPrefsNotifier({
                'roles': ['House Maid'],
                'engagementPreferences': ['PART_TIME'],
              }),
            ),
            onboardingRepositoryProvider.overrideWithValue(FakeOnboardingRepo()),
          ],
          child: const MaterialApp(
            home: WorkPreferencesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Part-time'), findsOneWidget);
      expect(find.text('Full-time'), findsOneWidget);
      expect(find.text('Live-in'), findsOneWidget);
      expect(find.text('Daily'), findsNothing);
      expect(find.text('Shift'), findsNothing);
      expect(find.text('One-time'), findsNothing);
      expect(find.text('Example Requirement: Cleaning, utensils, basic household support'), findsOneWidget);

      // Multi-select Full-time alongside Part-time
      await tester.tap(find.text('Full-time'));
      await tester.pumpAndSettle();
    });

    testWidgets('BUG-IOS-WA-008: WorkPreferencesScreen shows only Driver engagements (Hourly, Daily, Monthly)', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingStateProvider.overrideWith(
              () => MockOnboardingPrefsNotifier({
                'roles': ['Driver'],
                'engagementPreferences': ['HOURLY'],
              }),
            ),
            onboardingRepositoryProvider.overrideWithValue(FakeOnboardingRepo()),
          ],
          child: const MaterialApp(
            home: WorkPreferencesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hourly'), findsOneWidget);
      expect(find.text('Daily'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Live-in'), findsNothing);
      expect(find.text('Shift'), findsNothing);
      expect(find.text('One-time'), findsNothing);
      expect(find.text('Example Requirement: Personal/family driver, temporary driver'), findsOneWidget);
    });

    testWidgets('BUG-IOS-WA-026: AboutScreen displays version 1.0.0, build number 1 and company details', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AboutScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('About SevaNest'), findsOneWidget);
      expect(find.textContaining('1.0.0'), findsOneWidget);
      expect(find.textContaining('Build 1'), findsOneWidget);
      expect(find.text('November 2026'), findsWidgets);
      expect(find.textContaining('SevaNest Technologies Inc.'), findsOneWidget);
    });
  });
}
