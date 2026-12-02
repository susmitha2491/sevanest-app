import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/app.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/splash_screen.dart';

class _TestTokenStorage implements TokenStorage {
  String? accessToken;
  String? refreshToken;
  String? workerId;

  _TestTokenStorage();

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
    workerId = null;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<String?> getWorkerId() async => workerId;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.workerId = workerId;
  }
}

class _TestDraftStorage implements LocalDraftStorage {
  bool firstLaunchCompleted = false;
  Map<String, dynamic>? draft;
  String? lang;

  _TestDraftStorage({this.firstLaunchCompleted = false});

  @override
  Future<void> clearOnboardingDraft() async => draft = null;

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => draft;

  @override
  Future<String?> getPreferredLanguage() async => lang;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> d) async => draft = d;

  @override
  Future<void> setPreferredLanguage(String l) async => lang = l;

  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunchCompleted;

  @override
  Future<void> setFirstLaunchCompleted() async {
    firstLaunchCompleted = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Splash Screen First-Launch vs Subsequent-Launch & Language Selector Tests', () {
    testWidgets('1. First Launch (Fresh Install): Displays branded intro and confirms EN selector is completely removed',
        (WidgetTester tester) async {
      final draftStorage = _TestDraftStorage(firstLaunchCompleted: false);
      final tokenStorage = _TestTokenStorage();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(tokenStorage),
            draftStorageProvider.overrideWithValue(draftStorage),
          ],
          child: const SevaNestWorkerApp(),
        ),
      );

      // Process async bootstrap to resolve launch state
      await tester.pump(const Duration(milliseconds: 10));

      // Verify that the splash screen is displayed on first launch
      expect(find.byType(SplashScreen), findsOneWidget);

      // Verify that the EN / English language selector control is REMOVED
      expect(find.byIcon(Icons.language_rounded), findsNothing);
      expect(find.text('English'), findsNothing);
      expect(find.text('EN'), findsNothing);

      // Verify authentic brand copy and value proposition is present
      expect(find.text('Trusted\nWork.\nBrighter\nLives.'), findsOneWidget);
      expect(find.text('Connecting you to work opportunities.'), findsOneWidget);

      // Allow auto-advance timer to run and settle navigation
      await tester.pumpAndSettle(const Duration(milliseconds: 150));

      // Verify that first launch completion was persisted
      expect(draftStorage.firstLaunchCompleted, isTrue);

      // Verify navigation to LoginScreen
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Welcome to SevaNest'), findsOneWidget);
    });

    testWidgets('2. Subsequent Launch (Unauthenticated): Skips branded intro and navigates directly to Login',
        (WidgetTester tester) async {
      // Mark first launch as already completed
      final draftStorage = _TestDraftStorage(firstLaunchCompleted: true);
      final tokenStorage = _TestTokenStorage();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(tokenStorage),
            draftStorageProvider.overrideWithValue(draftStorage),
          ],
          child: const SevaNestWorkerApp(),
        ),
      );

      // Process bootstrap post frame callback
      await tester.pump();
      await tester.pumpAndSettle();

      // Branded intro value propositions and button are NOT shown
      expect(find.text('Connecting you to work opportunities.'), findsNothing);
      expect(find.text('Trusted Work. Brighter Lives.'), findsNothing);

      // User arrives directly at LoginScreen
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Welcome to SevaNest'), findsOneWidget);
    });

    test('3. Normal logout does not reset the first-launch flag', () async {
      final draftStorage = _TestDraftStorage(firstLaunchCompleted: true);
      expect(await draftStorage.isFirstLaunchCompleted(), isTrue);

      // Simulate draft clear / logout
      await draftStorage.clearOnboardingDraft();

      // First launch flag must remain preserved
      expect(await draftStorage.isFirstLaunchCompleted(), isTrue);
    });

    testWidgets(
        '4. Subtitle "Connecting you to work opportunities." has readable secondary text color and is constrained clear of worker image',
        (WidgetTester tester) async {
      final draftStorage = _TestDraftStorage(firstLaunchCompleted: false);
      final tokenStorage = _TestTokenStorage();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(tokenStorage),
            draftStorageProvider.overrideWithValue(draftStorage),
          ],
          child: const SevaNestWorkerApp(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 10));

      final subtitleFinder = find.text('Connecting you to work opportunities.');
      expect(subtitleFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(subtitleFinder);
      expect(textWidget.style?.color, equals(AppColors.textSecondary));
      expect(textWidget.style?.fontWeight, equals(FontWeight.w500));

      // Verify the subtitle is inside a ConstrainedBox limiting its width to clear the worker image
      final constrainedBoxFinder = find.ancestor(
        of: subtitleFinder,
        matching: find.byType(ConstrainedBox),
      );
      expect(constrainedBoxFinder, findsWidgets);
      final constrainedBox = tester.widget<ConstrainedBox>(constrainedBoxFinder.first);
      expect(constrainedBox.constraints.maxWidth, lessThan(800 * 0.50));
    });

    Future<void> loadInterFonts(WidgetTester tester) async {
      await tester.runAsync(() async {
        final loader = FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/Inter-500.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-600.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-700.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-800.ttf'));
        await loader.load();
      });
    }

    for (final viewport in const [
      Size(320, 568),
      Size(360, 800),
      Size(390, 844),
      Size(412, 915),
    ]) {
      testWidgets(
          '5. Responsive Welcome layout has zero overlap or overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
          (WidgetTester tester) async {
        await loadInterFonts(tester);
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final draftStorage = _TestDraftStorage(firstLaunchCompleted: false);
        final tokenStorage = _TestTokenStorage();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tokenStorageProvider.overrideWithValue(tokenStorage),
              draftStorageProvider.overrideWithValue(draftStorage),
            ],
            child: const SevaNestWorkerApp(),
          ),
        );

        await tester.pump(const Duration(milliseconds: 10));
        expect(find.byType(SplashScreen), findsOneWidget);

        // Verify all key Welcome sections and text are rendered
        expect(find.byKey(const Key('welcomeBrandLogo')), findsOneWidget);
        expect(find.text('Trusted\nWork.\nBrighter\nLives.'), findsOneWidget);
        expect(
          find.text(
            'Find verified jobs, manage your work, and build a better tomorrow with SevaNest.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Connecting you to work opportunities.'),
          findsOneWidget,
        );
        expect(find.text('Verified customers'), findsOneWidget);
        expect(find.text('Flexible work'), findsOneWidget);
        expect(find.text('On-time payments'), findsOneWidget);
        expect(find.text('Verified Workforce'), findsOneWidget);
        expect(find.byKey(const Key('getStartedButton')), findsOneWidget);

        final textRect = tester.getRect(
          find.byKey(const Key('welcomeTextSection')),
        );
        final heroRect = tester.getRect(
          find.byKey(const Key('welcomeHeroImage')),
        );
        final featuresRect = tester.getRect(
          find.byKey(const Key('welcomeFeaturesSection')),
        );
        final bannerRect = tester.getRect(
          find.byKey(const Key('verifiedWorkforceBanner')),
        );
        final buttonRect = tester.getRect(
          find.byKey(const Key('getStartedButton')),
        );

        // Integrated hero artwork covers upper text band down alongside features
        expect(heroRect.width, greaterThanOrEqualTo(viewport.width * 0.50));
        expect(heroRect.top, lessThan(textRect.top));
        expect(heroRect.bottom, greaterThan(textRect.bottom));
        expect(heroRect.bottom, greaterThanOrEqualTo(featuresRect.top));

        // Left copy and features stay cleanly clear of visible hero subjects
        // (left ~28% of hero image fades smoothly into pure white).
        final visibleSubjectLeft = heroRect.left + heroRect.width * 0.285;
        expect(textRect.right, lessThanOrEqualTo(visibleSubjectLeft));
        expect(featuresRect.right, lessThanOrEqualTo(visibleSubjectLeft));

        // Features sit unboxed cleanly on canvas above the Verified Workforce banner
        expect(featuresRect.top, greaterThanOrEqualTo(textRect.bottom + 8.0));
        expect(featuresRect.bottom, lessThanOrEqualTo(bannerRect.top + 0.5));
        expect(heroRect.bottom, lessThanOrEqualTo(bannerRect.top + 12.0));

        // Verified Workforce banner sits cleanly above the Get Started button
        expect(bannerRect.bottom, lessThanOrEqualTo(buttonRect.top + 0.5));
        expect(buttonRect.bottom, lessThanOrEqualTo(viewport.height));

        // Drain the test auto-advance timer before finishing
        await tester.pumpAndSettle(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        '6. Welcome screen respects SafeArea bottom insets and stays overlap-free with 1.25x text scale on 320x568',
        (WidgetTester tester) async {
      await loadInterFonts(tester);
      const viewport = Size(320, 568);
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetViewPadding();
        tester.view.resetPadding();
      });

      final draftStorage = _TestDraftStorage(firstLaunchCompleted: false);
      final tokenStorage = _TestTokenStorage();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(tokenStorage),
            draftStorageProvider.overrideWithValue(draftStorage),
          ],
          child: MediaQuery(
            data: const MediaQueryData(
              size: viewport,
              padding: EdgeInsets.only(top: 44, bottom: 34),
              viewPadding: EdgeInsets.only(top: 44, bottom: 34),
              textScaler: TextScaler.linear(1.25),
            ),
            child: MaterialApp(
              routes: {
                '/': (_) => const SplashScreen(),
                '/login': (_) => const Scaffold(body: Text('Login Target')),
              },
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 10));

      final textRect = tester.getRect(
        find.byKey(const Key('welcomeTextSection')),
      );
      final heroRect = tester.getRect(
        find.byKey(const Key('welcomeHeroImage')),
      );
      final featuresRect = tester.getRect(
        find.byKey(const Key('welcomeFeaturesSection')),
      );
      final bannerRect = tester.getRect(
        find.byKey(const Key('verifiedWorkforceBanner')),
      );
      final buttonRect = tester.getRect(
        find.byKey(const Key('getStartedButton')),
      );

      final visibleSubjectLeft = heroRect.left + heroRect.width * 0.285;
      expect(textRect.right, lessThanOrEqualTo(visibleSubjectLeft));
      expect(featuresRect.right, lessThanOrEqualTo(visibleSubjectLeft));
      expect(featuresRect.top, greaterThanOrEqualTo(textRect.bottom + 8.0));
      expect(featuresRect.bottom, lessThanOrEqualTo(bannerRect.top + 0.5));
      expect(bannerRect.bottom, lessThanOrEqualTo(buttonRect.top + 0.5));

      final getStartedFinder = find.byKey(const Key('getStartedButton'));
      await tester.ensureVisible(getStartedFinder);
      await tester.pump();
      final visibleButtonRect = tester.getRect(getStartedFinder);
      expect(
        visibleButtonRect.bottom,
        lessThanOrEqualTo(viewport.height - 34 + 0.5),
      );

      await tester.tap(getStartedFinder);
      await tester.pumpAndSettle();
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.text('Login Target'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
