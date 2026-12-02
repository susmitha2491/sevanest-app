import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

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

class _MockApiClient extends ApiClient {
  _MockApiClient() : super(tokenStorage: _FakeTokenStorage());

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    if (path.contains('service-areas') || path.contains('areas')) {
      return [
        {'id': 'indiranagar', 'name': 'Indiranagar'},
        {'id': 'koramangala', 'name': 'Koramangala'},
        {'id': 'whitefield', 'name': 'Whitefield'},
      ];
    }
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

  @override
  Future<dynamic> patch(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    return <String, dynamic>{};
  }

  @override
  Future<dynamic> put(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    return <String, dynamic>{};
  }
}

class _InMemoryDraftStorage implements LocalDraftStorage {
  Map<String, dynamic> _data = {};

  @override
  Future<void> clearOnboardingDraft() async => _data.clear();
  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => Map.from(_data);
  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    _data = Map.from(draft);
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

void main() {
  testWidgets('ProfilePhotoScreen requires photo selection before continuing', (tester) async {
    final mockClient = _MockApiClient();
    final draftStorage = _InMemoryDraftStorage();
    final repo = OnboardingRepositoryImpl(
      apiClient: mockClient,
      draftStorage: draftStorage,
    );

    String? pushedRoute;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          routes: {
            RouteNames.personalDetails: (_) {
              pushedRoute = RouteNames.personalDetails;
              return const Scaffold(body: Text('Personal Details Screen'));
            },
          },
          home: const ProfilePhotoScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify UI contains Continue button and photo guidelines
    expect(find.text('Add your profile photo'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);

    // Tap Continue without selecting a photo
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Should display validation error and NOT navigate
    expect(
      find.text('Please upload or capture a clear profile photo to continue.'),
      findsOneWidget,
    );
    expect(pushedRoute, isNull);
  });

  testWidgets('WorkPreferencesScreen displays all four work types including Live-in', (tester) async {
    final mockClient = _MockApiClient();
    final draftStorage = _InMemoryDraftStorage();
    final repo = OnboardingRepositoryImpl(
      apiClient: mockClient,
      draftStorage: draftStorage,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: WorkPreferencesScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify all four engagement types exist
    expect(find.text('Full-time'), findsOneWidget);
    expect(find.text('Part-time'), findsOneWidget);
    expect(find.text('Hourly'), findsOneWidget);
    expect(find.text('Live-in'), findsOneWidget);
  });

  testWidgets('WorkPreferencesScreen routes Full-time to Availability screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockClient = _MockApiClient();
    final draftStorage = _InMemoryDraftStorage();
    final repo = OnboardingRepositoryImpl(
      apiClient: mockClient,
      draftStorage: draftStorage,
    );

    String? pushedRoute;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          routes: {
            RouteNames.kycUpload: (_) {
              pushedRoute = RouteNames.kycUpload;
              return const Scaffold(body: Text('KYC Upload Screen'));
            },
            RouteNames.availability: (_) {
              pushedRoute = RouteNames.availability;
              return const Scaffold(body: Text('Availability Screen'));
            },
          },
          home: const WorkPreferencesScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Select Full-time and an area
    await tester.tap(find.text('Full-time'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Indiranagar'));
    await tester.pumpAndSettle();

    // Tap Continue
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Must navigate to Availability screen
    expect(pushedRoute, RouteNames.availability);
  });

  testWidgets('WorkPreferencesScreen routes Live-in to Availability screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockClient = _MockApiClient();
    final draftStorage = _InMemoryDraftStorage();
    final repo = OnboardingRepositoryImpl(
      apiClient: mockClient,
      draftStorage: draftStorage,
    );

    String? pushedRoute;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          routes: {
            RouteNames.kycUpload: (_) {
              pushedRoute = RouteNames.kycUpload;
              return const Scaffold(body: Text('KYC Upload Screen'));
            },
            RouteNames.availability: (_) {
              pushedRoute = RouteNames.availability;
              return const Scaffold(body: Text('Availability Screen'));
            },
          },
          home: const WorkPreferencesScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Select Live-in and an area
    await tester.tap(find.text('Live-in'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Indiranagar'));
    await tester.pumpAndSettle();

    // Tap Continue
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Must navigate to Availability screen
    expect(pushedRoute, RouteNames.availability);
  });

  testWidgets('WorkPreferencesScreen routes Part-time to Availability screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockClient = _MockApiClient();
    final draftStorage = _InMemoryDraftStorage();
    final repo = OnboardingRepositoryImpl(
      apiClient: mockClient,
      draftStorage: draftStorage,
    );

    String? pushedRoute;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          routes: {
            RouteNames.kycUpload: (_) {
              pushedRoute = RouteNames.kycUpload;
              return const Scaffold(body: Text('KYC Upload Screen'));
            },
            RouteNames.availability: (_) {
              pushedRoute = RouteNames.availability;
              return const Scaffold(body: Text('Availability Screen'));
            },
          },
          home: const WorkPreferencesScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Select Part-time and an area
    await tester.tap(find.text('Part-time'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Indiranagar'));
    await tester.pumpAndSettle();

    // Tap Continue
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Must navigate to Availability screen
    expect(pushedRoute, RouteNames.availability);
  });
}
