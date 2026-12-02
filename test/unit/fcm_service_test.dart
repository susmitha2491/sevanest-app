import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/services/fcm_service.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/state/notifications_state.dart';

class MockNotificationsRepo implements NotificationsRepository {
  String? registeredToken;
  String? registeredPlatform;
  bool unbindCalled = false;
  List<NotificationItemModel> items = [];

  @override
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  }) async => items;

  @override
  Future<int> getUnreadCount() async => items.where((n) => !n.isRead).length;

  @override
  Future<void> acknowledgeNotification(
    String id, {
    String eventType = 'RECEIVED',
  }) async {}

  @override
  Future<bool> markAsRead(String id) async => true;

  @override
  Future<bool> markAllAsRead() async => true;

  @override
  Future<void> registerDeviceToken(String token, {String? platform}) async {
    registeredToken = token;
    registeredPlatform = platform;
  }

  @override
  Future<void> unbindDeviceToken() async {
    unbindCalled = true;
  }

  String? lastTestPushToken;
  String? lastTestPushTitle;
  String? lastTestPushBody;
  Map<String, dynamic>? lastTestPushData;
  bool shouldThrow404 = false;

  @override
  Future<void> sendTestPushNotification({
    required String token,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    if (shouldThrow404) {
      throw Exception('NotFoundFailure (404): Endpoint not found');
    }
    lastTestPushToken = token;
    lastTestPushTitle = title;
    lastTestPushBody = body;
    lastTestPushData = data;
  }
}

class FailingNotificationsRepo extends MockNotificationsRepo {
  @override
  Future<void> registerDeviceToken(String token, {String? platform}) async {
    throw Exception('Network 500: Server unavailable');
  }
}

class MockFcmTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'mock_token';

  @override
  Future<String?> getRefreshToken() async => 'mock_refresh';

  @override
  Future<String?> getWorkerId() async => 'mock_worker';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class MockFcmApiClient extends ApiClient {
  String? lastPath;
  String? lastMethod;
  dynamic lastBody;
  bool? lastRequiresAuth;

  MockFcmApiClient() : super(tokenStorage: MockFcmTokenStorage());

  @override
  Future<dynamic> delete(
    String path, {
    dynamic body,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    lastMethod = 'DELETE';
    lastBody = body;
    lastRequiresAuth = requiresAuth;
    return null;
  }

  @override
  Future<dynamic> put(
    String path, {
    dynamic body,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    lastMethod = 'PUT';
    lastBody = body;
    lastRequiresAuth = requiresAuth;
    return null;
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    bool requiresAuth = true,
  }) async {
    lastPath = path;
    lastMethod = 'POST';
    lastBody = body;
    lastRequiresAuth = requiresAuth;
    return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FcmService Initialization & Guard Tests', () {
    test(
      'initialize() safely no-ops without throwing when Firebase is unconfigured',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final service = container.read(fcmServiceProvider);
        expect(service.isInitialized, isFalse);

        // Should complete without exception even though Firebase is not initialized
        await expectLater(service.initialize(), completes);
        expect(service.isInitialized, isFalse);
      },
    );

    test(
      'syncToken() skips token registration when user is not authenticated',
      () async {
        final mockRepo = MockNotificationsRepo();
        final container = ProviderContainer(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        final service = container.read(fcmServiceProvider);
        await service.syncToken(explicitToken: 'test_token_123');

        expect(mockRepo.registeredToken, isNull);
      },
    );

    test('syncToken() registers token when worker is authenticated', () async {
      final mockRepo = MockNotificationsRepo();
      final container = ProviderContainer(
        overrides: [
          notificationsRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      // Authenticate state
      container.read(authStateProvider.notifier).state = const AuthState(
        status: AuthStatus.authenticated,
        session: AuthSession(
          accessToken: 'mock_jwt_access',
          refreshToken: 'mock_jwt_refresh',
          workerId: 'worker_01',
        ),
      );

      final service = container.read(fcmServiceProvider);
      await service.syncToken(explicitToken: 'fcm_valid_token_abc');

      expect(mockRepo.registeredToken, equals('fcm_valid_token_abc'));
      expect(mockRepo.registeredPlatform, isIn(['ANDROID', 'IOS']));
    });

    test(
      'syncTokenForTesting() registers token with explicit platform',
      () async {
        final mockRepo = MockNotificationsRepo();
        final container = ProviderContainer(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        final service = container.read(fcmServiceProvider);
        await service.syncTokenForTesting('token_ios_999', platform: 'IOS');

        expect(mockRepo.registeredToken, equals('token_ios_999'));
        expect(mockRepo.registeredPlatform, equals('IOS'));
      },
    );

    test('onLogout() unbinds device token and resets state', () async {
      final mockRepo = MockNotificationsRepo();
      final container = ProviderContainer(
        overrides: [
          notificationsRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(fcmServiceProvider);
      await service.onLogout();

      expect(mockRepo.unbindCalled, isTrue);
      expect(service.currentToken, isNull);
    });
  });

  group('FCM Route Resolution & Notification Deep Links', () {
    test('resolves category mappings accurately according to PRD contract', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final service = container.read(fcmServiceProvider);

      expect(
        service.resolveDeepLinkRouteForTesting('BOOKING', null),
        equals(RouteNames.jobs),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('JOB_OFFER', null),
        equals(RouteNames.jobs),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('NEW_JOB', null),
        equals(RouteNames.jobs),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('INTERVIEW', null),
        equals(RouteNames.interviewSchedule),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('SCHEDULE', null),
        equals(RouteNames.interviewSchedule),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('WORK', null),
        equals(RouteNames.activeWork),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('JOB_CONFIRMATION', null),
        equals(RouteNames.activeWork),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('ATTENDANCE', null),
        equals(RouteNames.attendance),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('VERIFICATION', null),
        equals(RouteNames.verificationStatus),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('JOB_OPPORTUNITY', null),
        equals(RouteNames.jobs),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('WORKER_ACCEPTED', null),
        equals(RouteNames.activeWork),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('WORKER_VERIFIED', null),
        equals(RouteNames.verificationStatus),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('WORKER_ACTIVATED', null),
        equals(RouteNames.jobs),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('PAYMENT', null),
        equals(RouteNames.earnings),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('EARNINGS', null),
        equals(RouteNames.earnings),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('SUPPORT', null),
        equals(RouteNames.support),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('RATING', null),
        equals(RouteNames.ratings),
      );
      expect(
        service.resolveDeepLinkRouteForTesting('UNKNOWN_CATEGORY', null),
        equals(RouteNames.notifications),
      );
    });

    test(
      'explicit route in data payload overrides default category mapping',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final service = container.read(fcmServiceProvider);

        expect(
          service.resolveDeepLinkRouteForTesting('BOOKING', '/custom-route'),
          equals('/custom-route'),
        );
      },
    );

    test('maskToken obscures middle characters and guards privacy', () {
      expect(maskToken(null), equals('None'));
      expect(maskToken(''), equals('None'));
      expect(maskToken('short'), equals('***'));
      expect(
        maskToken('fcm_token_super_long_secret_12345'),
        equals('fcm_...2345'),
      );
    });
  });

  group('Diagnostic State Tracing and Simulation Tests', () {
    test('simulateNotification updates inbox and diagnostic trace state', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final service = container.read(fcmServiceProvider);

      service.simulateNotification(
        title: 'Diagnostic Test Alert',
        body: 'Testing notification simulation pipeline',
        category: 'JOB_OPPORTUNITY',
        targetId: 'job_test_999',
      );

      final inboxState = container.read(notificationsStateProvider);
      expect(inboxState.notifications.length, equals(1));
      expect(
        inboxState.notifications.first.title,
        equals('Diagnostic Test Alert'),
      );

      final diagState = container.read(fcmDiagnosticStateProvider);
      expect(diagState.lastReceivedCategory, equals('JOB_OPPORTUNITY'));
      expect(diagState.lastReceivedRoute, equals(RouteNames.jobs));
      expect(diagState.logs, isNotEmpty);
    });

    test(
      'token sync failure is logged and recorded in diagnostic state',
      () async {
        final mockRepo = FailingNotificationsRepo();
        final container = ProviderContainer(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        container.read(authStateProvider.notifier).state = const AuthState(
          status: AuthStatus.authenticated,
          session: AuthSession(
            accessToken: 'mock_jwt_access',
            refreshToken: 'mock_jwt_refresh',
            workerId: 'worker_01',
          ),
        );

        final service = container.read(fcmServiceProvider);
        await service.syncToken(explicitToken: 'test_token_failing');

        final diagState = container.read(fcmDiagnosticStateProvider);
        expect(diagState.backendTokenSyncStatus, startsWith('FAILED:'));
      },
    );
  });

  group('Foreground Notification Parsing & Riverpod State Ingestion', () {
    test(
      'handleForegroundMessage updates notifications inbox and unread count',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final service = container.read(fcmServiceProvider);

        const testMessage = RemoteMessage(
          messageId: 'msg_fcm_001',
          data: {
            'title': 'High Priority Job Match',
            'body': 'Cooking job in Banjara Hills',
            'category': 'BOOKING',
            'targetId': 'job_777',
          },
        );

        service.handleForegroundMessageForTesting(testMessage);

        final state = container.read(notificationsStateProvider);
        expect(state.notifications.length, equals(1));
        final first = state.notifications.first;
        expect(first.id, equals('msg_fcm_001'));
        expect(first.title, equals('High Priority Job Match'));
        expect(first.message, equals('Cooking job in Banjara Hills'));
        expect(first.category, equals('BOOKING'));
        expect(first.deepLinkRoute, equals(RouteNames.jobs));
        expect(first.isRead, isFalse);
        expect(state.unreadCount, equals(1));
      },
    );
  });

  group('Backend Repositories DELETE /api/v1/auth/device-token Contract', () {
    test(
      'NotificationsRepositoryImpl unbinds token on DELETE endpoint',
      () async {
        final mockClient = MockFcmApiClient();
        final repo = NotificationsRepositoryImpl(apiClient: mockClient);

        await repo.unbindDeviceToken();

        expect(mockClient.lastPath, equals('/api/v1/auth/device-token'));
        expect(mockClient.lastMethod, equals('DELETE'));
      },
    );

    test(
      'AuthRepositoryImpl unbinds token on DELETE endpoint with auth header',
      () async {
        final mockClient = MockFcmApiClient();
        final repo = AuthRepositoryImpl(
          apiClient: mockClient,
          tokenStorage: MockFcmTokenStorage(),
        );

        await repo.unbindDeviceToken();

        expect(mockClient.lastPath, equals('/api/v1/auth/device-token'));
        expect(mockClient.lastMethod, equals('DELETE'));
        expect(mockClient.lastRequiresAuth, isTrue);
      },
    );

    test(
      'NotificationsRepositoryImpl.sendTestPushNotification posts to /api/v1/notifications/test-push',
      () async {
        final mockClient = MockFcmApiClient();
        final repo = NotificationsRepositoryImpl(apiClient: mockClient);

        await repo.sendTestPushNotification(
          token: 'device_token_xyz',
          title: 'SevaNest Test Notification',
          body: 'Your push notification setup is working successfully!',
          data: {'eventType': 'TEST_NOTIFICATION'},
        );

        expect(mockClient.lastPath, equals('/api/v1/notifications/test-push'));
        expect(mockClient.lastMethod, equals('POST'));
        expect(mockClient.lastBody['token'], equals('device_token_xyz'));
        expect(
          mockClient.lastBody['title'],
          equals('SevaNest Test Notification'),
        );
      },
    );
  });

  group('Real FCM Send Test Push Notification Pipeline Tests', () {
    test(
      'sendTestPushNotification fails when worker is not authenticated',
      () async {
        final mockRepo = MockNotificationsRepo();
        final container = ProviderContainer(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        final service = container.read(fcmServiceProvider);
        final result = await service.sendTestPushNotification();

        expect(result.success, isFalse);
        expect(result.message, contains('Worker is not authenticated'));
        expect(mockRepo.lastTestPushToken, isNull);
      },
    );

    test(
      'sendTestPushNotification fails when no FCM token is available',
      () async {
        final mockRepo = MockNotificationsRepo();
        final container = ProviderContainer(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        container.read(authStateProvider.notifier).state = const AuthState(
          status: AuthStatus.authenticated,
          session: AuthSession(
            accessToken: 'mock_jwt_access',
            refreshToken: 'mock_jwt_refresh',
            workerId: 'worker_01',
          ),
        );

        final service = container.read(fcmServiceProvider);
        final result = await service.sendTestPushNotification();

        expect(result.success, isFalse);
        expect(result.message, contains('No FCM token available'));
        expect(mockRepo.lastTestPushToken, isNull);
      },
    );

    test(
      'sendTestPushNotification dispatches payload when authenticated with token',
      () async {
        final mockRepo = MockNotificationsRepo();
        final container = ProviderContainer(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        container.read(authStateProvider.notifier).state = const AuthState(
          status: AuthStatus.authenticated,
          session: AuthSession(
            accessToken: 'mock_jwt_access',
            refreshToken: 'mock_jwt_refresh',
            workerId: 'worker_01',
          ),
        );

        final service = container.read(fcmServiceProvider);
        // Simulate token available
        await service.syncToken(explicitToken: 'fcm_valid_active_token_123');

        final result = await service.sendTestPushNotification();

        expect(result.success, isTrue);
        expect(result.message, contains('Backend accepted test push request'));
        expect(
          mockRepo.lastTestPushToken,
          equals('fcm_valid_active_token_123'),
        );
        expect(
          mockRepo.lastTestPushTitle,
          equals('SevaNest Test Notification'),
        );
        expect(
          mockRepo.lastTestPushBody,
          equals('Your push notification setup is working successfully!'),
        );
        expect(
          mockRepo.lastTestPushData?['eventType'],
          equals('TEST_NOTIFICATION'),
        );
      },
    );

    test(
      'sendTestPushNotification reports endpoint missing when backend returns 404',
      () async {
        final mockRepo = MockNotificationsRepo()..shouldThrow404 = true;
        final container = ProviderContainer(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        container.read(authStateProvider.notifier).state = const AuthState(
          status: AuthStatus.authenticated,
          session: AuthSession(
            accessToken: 'mock_jwt_access',
            refreshToken: 'mock_jwt_refresh',
            workerId: 'worker_01',
          ),
        );

        final service = container.read(fcmServiceProvider);
        await service.syncToken(explicitToken: 'fcm_test_token_404');

        final result = await service.sendTestPushNotification();

        expect(result.success, isFalse);
        expect(result.isEndpointMissing, isTrue);
        expect(
          result.message,
          contains('POST /api/v1/notifications/test-push'),
        );
      },
    );
  });
}
