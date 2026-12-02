import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/app.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';

class MockTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<String?> getRefreshToken() async => null;

  @override
  Future<String?> getWorkerId() async => null;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class MockDraftStorage implements LocalDraftStorage {
  @override
  Future<void> clearOnboardingDraft() async {}

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => null;

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {}

  @override
  Future<void> setPreferredLanguage(String lang) async {}

  bool firstLaunchCompleted = false;

  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunchCompleted;

  @override
  Future<void> setFirstLaunchCompleted() async {
    firstLaunchCompleted = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'App initializes and displays Splash and routes to Login when unauthenticated',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(MockTokenStorage()),
            draftStorageProvider.overrideWithValue(MockDraftStorage()),
          ],
          child: const SevaNestWorkerApp(),
        ),
      );
      await tester.pump();

      // Verify splash branding appears
      expect(
        find.text('Connecting you to work opportunities.'),
        findsOneWidget,
      );

      // On first launch, tap Get started to complete intro and navigate to Login
      final getStarted = find.byKey(const Key('getStartedButton'));
      expect(getStarted, findsOneWidget);
      await tester.tap(getStarted);
      await tester.pumpAndSettle();

      // Verify routing lands on Login
      expect(find.text('Welcome to SevaNest'), findsOneWidget);
      expect(find.text('Mobile number'), findsOneWidget);
      expect(find.text('+91'), findsOneWidget);
    },
  );
}
