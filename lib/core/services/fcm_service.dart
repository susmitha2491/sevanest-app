import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/core/config/app_config.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/state/notifications_state.dart';
import 'package:sevanest_worker_app/firebase_options.dart';

final FlutterLocalNotificationsPlugin _local =
    FlutterLocalNotificationsPlugin();
const AndroidNotificationChannel _ch = AndroidNotificationChannel(
  'sevanest_high_importance',
  'Alerts',
  importance: Importance.max,
);

@pragma('vm:entry-point')
Future<void> _bg(RemoteMessage m) async {
  try {
    if (Firebase.apps.isEmpty) {
      try {
        await Firebase.initializeApp();
      } catch (_) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    }
  } catch (e) {
    developer.log('Firebase background init notice: $e', name: 'FCM');
  }
  developer.log('FCM Background message received: ${m.messageId}', name: 'FCM');
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) =>
    _bg(message);

/// Helper to mask sensitive tokens in logs and UI.
String maskToken(String? token) {
  if (token == null || token.isEmpty) return 'None';
  if (token.length <= 10) return '***';
  return '${token.substring(0, 4)}...${token.substring(token.length - 4)}';
}

/// Global active instance for Riverpod updates
FcmService? activeFcmServiceInstance;

/// Registers device token with the backend (PUT /api/v1/auth/device-token).
Future<void> registerDeviceToken(String token) async {
  try {
    final tokenStorage = SecureTokenStorage();
    final accessToken = await tokenStorage.getAccessToken();
    if (accessToken == null || accessToken.trim().isEmpty) {
      developer.log(
        'Token registration deferred: no authenticated session',
        name: 'FCM',
      );
      return;
    }

    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? 'IOS'
        : 'ANDROID';
    final uri = Uri.parse('${AppConfig.apiBaseUrl}/api/v1/auth/device-token');
    final response = await http
        .put(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $accessToken',
          },
          body: jsonEncode({'token': token, 'platform': platform}),
        )
        .timeout(AppConfig.connectTimeout);

    developer.log(
      'PUT /api/v1/auth/device-token -> ${response.statusCode}: ${response.body}',
      name: 'FCM',
    );

    activeFcmServiceInstance?.onTokenSyncSuccess(token, platform);
  } catch (e) {
    developer.log('Failed to register device token: $e', name: 'FCM');
  }
}

/// Acknowledges push notification on backend (POST /api/v1/notifications/{id}/ack).
/// [eventType] must be one of: 'RECEIVED', 'DISPLAYED', 'TAPPED'.
Future<void> acknowledgePushNotification(
  String notificationId, {
  String eventType = 'RECEIVED',
}) async {
  if (notificationId.isEmpty) return;
  try {
    final tokenStorage = SecureTokenStorage();
    final accessToken = await tokenStorage.getAccessToken();
    final uri = Uri.parse(
      '${AppConfig.apiBaseUrl}/api/v1/notifications/$notificationId/ack',
    );
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }
    await http
        .post(
          uri,
          headers: headers,
          body: jsonEncode({'eventType': eventType.toUpperCase()}),
        )
        .timeout(AppConfig.connectTimeout);
    developer.log(
      'POST /api/v1/notifications/$notificationId/ack ($eventType) sent',
      name: 'FCM',
    );
  } catch (e) {
    developer.log(
      'Failed to ack notification $notificationId: $e',
      name: 'FCM',
    );
  }
}

/// Marks push notification as read on backend (POST /api/v1/notifications/{id}/read).
Future<void> markPushNotificationRead(String notificationId) async {
  if (notificationId.isEmpty) return;
  try {
    final tokenStorage = SecureTokenStorage();
    final accessToken = await tokenStorage.getAccessToken();
    final uri = Uri.parse(
      '${AppConfig.apiBaseUrl}/api/v1/notifications/$notificationId/read',
    );
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }
    await http.post(uri, headers: headers).timeout(AppConfig.connectTimeout);
    developer.log(
      'POST /api/v1/notifications/$notificationId/read sent',
      name: 'FCM',
    );
  } catch (e) {
    developer.log(
      'Failed to mark notification $notificationId read: $e',
      name: 'FCM',
    );
  }
}

/// Navigates to target screen using routeType and routeId from push data.
void navigateToTargetScreen(String? routeType, String? routeId) {
  if (routeType == null || routeType.isEmpty) {
    AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.notifications);
    return;
  }

  final type = routeType.toUpperCase().trim();
  if (routeType.startsWith('/')) {
    AppRouter.navigatorKey.currentState?.pushNamed(
      routeType,
      arguments: routeId,
    );
    return;
  }

  switch (type) {
    case 'BOOKING':
    case 'JOB':
    case 'JOB_OFFER':
    case 'NEW_JOB':
    case 'JOB_OPPORTUNITY':
      if (routeId != null && routeId.isNotEmpty) {
        AppRouter.navigatorKey.currentState?.pushNamed(
          RouteNames.jobDetail,
          arguments: routeId,
        );
      } else {
        AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.jobs);
      }
      break;

    case 'INTERVIEW':
    case 'INTERVIEWS':
    case 'SCHEDULE':
    case 'INTERVIEW_REQUEST':
    case 'INTERVIEW_REQUESTS':
    case 'INTERVIEW_SCHEDULED':
      if (routeId != null && routeId.isNotEmpty) {
        AppRouter.navigatorKey.currentState?.pushNamed(
          RouteNames.interviewDetail,
          arguments: routeId,
        );
      } else {
        AppRouter.navigatorKey.currentState?.pushNamed(
          RouteNames.interviewRequests,
        );
      }
      break;

    case 'WORK':
    case 'ACTIVE_WORK':
    case 'JOB_CONFIRMATION':
    case 'WORKER_ACCEPTED':
    case 'BOOKING_ACCEPTED':
    case 'BOOKING_CONFIRMED':
      AppRouter.navigatorKey.currentState?.pushNamed(
        RouteNames.activeWork,
        arguments: routeId,
      );
      break;

    case 'CONFIRMED_BOOKING':
      AppRouter.navigatorKey.currentState?.pushNamed(
        RouteNames.confirmedBooking,
        arguments: routeId,
      );
      break;

    case 'ATTENDANCE':
      AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.attendance);
      break;

    case 'DOCUMENT_REJECTED':
    case 'DOCUMENTS':
    case 'KYC':
      AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.documents);
      break;

    case 'VERIFICATION':
    case 'VERIFICATION_REJECTED':
    case 'VERIFICATION_APPROVED':
    case 'REVERIFICATION':
    case 'REVERIFICATION_REQUESTED':
    case 'REVERIFY':
    case 'RECHECK_DUE':
    case 'CHECK_REOPENED':
    case 'RESUBMISSION_REQUIRED':
    case 'ACTION_REQUIRED':
    case 'WORKER_VERIFIED':
      AppRouter.navigatorKey.currentState?.pushNamed(
        RouteNames.verificationStatus,
      );
      break;

    case 'WORKER_ACTIVATED':
      AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.jobs);
      break;

    case 'PAYMENT':
    case 'EARNINGS':
      AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.earnings);
      break;

    case 'WALLET':
      AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.wallet);
      break;

    case 'SUPPORT':
    case 'SUPPORT_TICKET':
    case 'SUPPORT_MESSAGE':
    case 'TICKET':
    case 'TICKET_REPLY':
      if (routeId != null && routeId.isNotEmpty) {
        AppRouter.navigatorKey.currentState?.pushNamed(
          RouteNames.supportTicketDetail,
          arguments: routeId,
        );
      } else {
        AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.support);
      }
      break;

    case 'MESSAGE':
    case 'MESSAGES':
    case 'NOTIFICATION':
    case 'NOTIFICATIONS':
    case 'GENERAL':
    case 'SYSTEM':
    case 'ANNOUNCEMENT':
    case 'ALERT':
      if (routeId != null && routeId.isNotEmpty && type == 'MESSAGE') {
        AppRouter.navigatorKey.currentState?.pushNamed(
          RouteNames.supportTicketDetail,
          arguments: routeId,
        );
      } else {
        AppRouter.navigatorKey.currentState?.pushNamed(
          RouteNames.notifications,
        );
      }
      break;

    case 'RATING':
    case 'RATINGS':
      AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.ratings);
      break;

    default:
      AppRouter.navigatorKey.currentState?.pushNamed(RouteNames.notifications);
      break;
  }
}

/// Handles notification payload click/tap.
void handleNotificationPayloadTap(Map<String, dynamic> data) {
  final notificationId = data['notificationId'] ?? data['id'];
  if (notificationId != null) {
    final idStr = notificationId.toString();
    unawaited(acknowledgePushNotification(idStr, eventType: 'TAPPED'));
    unawaited(markPushNotificationRead(idStr));
  }

  final routeType =
      data['routeType']?.toString() ??
      data['type']?.toString() ??
      data['category']?.toString() ??
      data['eventType']?.toString() ??
      data['route']?.toString();
  final routeId =
      data['routeId']?.toString() ??
      data['targetId']?.toString() ??
      data['id']?.toString();

  navigateToTargetScreen(routeType, routeId);
}

/// Initializes Firebase, push notifications, local notifications channel, and listeners.
Future<void> initPush() async {
  try {
    if (Firebase.apps.isEmpty) {
      if (kIsWeb) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } else {
        try {
          await Firebase.initializeApp();
        } catch (_) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        }
      }
    }
  } catch (e) {
    developer.log('Firebase initPush notice: $e', name: 'FCM');
  }

  try {
    FirebaseMessaging.onBackgroundMessage(_bg);
  } catch (e) {
    developer.log('onBackgroundMessage setup: $e', name: 'FCM');
  }

  try {
    unawaited(
      FirebaseMessaging.instance.requestPermission().then<void>(
        (_) {},
        onError: (Object e) {
          developer.log('requestPermission notice: $e', name: 'FCM');
        },
      ),
    );
  } catch (e) {
    developer.log('requestPermission notice: $e', name: 'FCM');
  }

  try {
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null && response.payload!.isNotEmpty) {
          try {
            final data = jsonDecode(response.payload!) as Map<String, dynamic>;
            handleNotificationPayloadTap(data);
          } catch (_) {
            AppRouter.navigatorKey.currentState?.pushNamed(
              RouteNames.notifications,
            );
          }
        } else {
          AppRouter.navigatorKey.currentState?.pushNamed(
            RouteNames.notifications,
          );
        }
      },
    );
  } catch (e) {
    developer.log('_local.initialize notice: $e', name: 'FCM');
  }

  try {
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_ch);
  } catch (e) {
    developer.log('createNotificationChannel notice: $e', name: 'FCM');
  }

  try {
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
  } catch (e) {
    developer.log(
      'setForegroundNotificationPresentationOptions notice: $e',
      name: 'FCM',
    );
  }

  try {
    FirebaseMessaging.onMessage.listen((RemoteMessage m) {
      final notifId = m.data['notificationId'] ?? m.data['id'];
      if (notifId != null) {
        unawaited(
          acknowledgePushNotification(
            notifId.toString(),
            eventType: 'RECEIVED',
          ),
        );
      }

      // Refresh inbox list + unread badge here
      activeFcmServiceInstance?.handleForegroundMessageFromPush(
        m,
        refreshBackend: true,
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        final title =
            m.notification?.title ?? m.data['title'] ?? m.data['heading'];
        final body =
            m.notification?.body ?? m.data['body'] ?? m.data['message'];
        if (title != null && title.isNotEmpty) {
          _local.show(
            id: m.hashCode,
            title: title,
            body: body,
            notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                _ch.id,
                _ch.name,
                importance: _ch.importance,
                priority: Priority.high,
                icon: '@mipmap/ic_launcher',
              ),
            ),
            payload: jsonEncode(m.data),
          );
          if (notifId != null) {
            unawaited(
              acknowledgePushNotification(
                notifId.toString(),
                eventType: 'DISPLAYED',
              ),
            );
          }
        }
      }
    });
  } catch (e) {
    developer.log('onMessage.listen notice: $e', name: 'FCM');
  }

  try {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      handleNotificationPayloadTap(message.data);
    });
  } catch (e) {
    developer.log('onMessageOpenedApp.listen notice: $e', name: 'FCM');
  }

  try {
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        handleNotificationPayloadTap(message.data);
      }
    });
  } catch (e) {
    developer.log('getInitialMessage notice: $e', name: 'FCM');
  }

  try {
    FirebaseMessaging.instance.onTokenRefresh.listen(registerDeviceToken);
  } catch (e) {
    developer.log('onTokenRefresh.listen notice: $e', name: 'FCM');
  }

  try {
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null && token.isNotEmpty) {
      unawaited(registerDeviceToken(token));
    }
  } catch (e) {
    developer.log('getToken notice: $e', name: 'FCM');
  }
}

/// Result returned from real test push notification dispatch requests.
class TestPushResult {
  const TestPushResult({
    required this.success,
    required this.message,
    this.isEndpointMissing = false,
    this.rawResponse,
  });

  final bool success;
  final String message;
  final bool isEndpointMissing;
  final dynamic rawResponse;
}

/// Structured diagnostic state for notification tracing.
class FcmDiagnosticData {
  const FcmDiagnosticData({
    this.isFirebaseInitialized = false,
    this.firebaseInitError,
    this.permissionStatus = 'NOT_INITIALIZED',
    this.maskedToken,
    this.backendTokenSyncStatus = 'IDLE',
    this.lastTokenSyncTime,
    this.lastTokenRefreshTime,
    this.lastReceivedMessageId,
    this.lastReceivedMessageTime,
    this.lastReceivedCategory,
    this.lastReceivedRoute,
    this.lastTappedMessageId,
    this.lastTappedRoute,
    this.logs = const [],
  });

  final bool isFirebaseInitialized;
  final String? firebaseInitError;
  final String permissionStatus;
  final String? maskedToken;
  final String backendTokenSyncStatus;
  final DateTime? lastTokenSyncTime;
  final DateTime? lastTokenRefreshTime;
  final String? lastReceivedMessageId;
  final DateTime? lastReceivedMessageTime;
  final String? lastReceivedCategory;
  final String? lastReceivedRoute;
  final String? lastTappedMessageId;
  final String? lastTappedRoute;
  final List<String> logs;

  FcmDiagnosticData copyWith({
    bool? isFirebaseInitialized,
    String? firebaseInitError,
    String? permissionStatus,
    String? maskedToken,
    String? backendTokenSyncStatus,
    DateTime? lastTokenSyncTime,
    DateTime? lastTokenRefreshTime,
    String? lastReceivedMessageId,
    DateTime? lastReceivedMessageTime,
    String? lastReceivedCategory,
    String? lastReceivedRoute,
    String? lastTappedMessageId,
    String? lastTappedRoute,
    List<String>? logs,
  }) {
    return FcmDiagnosticData(
      isFirebaseInitialized:
          isFirebaseInitialized ?? this.isFirebaseInitialized,
      firebaseInitError: firebaseInitError ?? this.firebaseInitError,
      permissionStatus: permissionStatus ?? this.permissionStatus,
      maskedToken: maskedToken ?? this.maskedToken,
      backendTokenSyncStatus:
          backendTokenSyncStatus ?? this.backendTokenSyncStatus,
      lastTokenSyncTime: lastTokenSyncTime ?? this.lastTokenSyncTime,
      lastTokenRefreshTime: lastTokenRefreshTime ?? this.lastTokenRefreshTime,
      lastReceivedMessageId:
          lastReceivedMessageId ?? this.lastReceivedMessageId,
      lastReceivedMessageTime:
          lastReceivedMessageTime ?? this.lastReceivedMessageTime,
      lastReceivedCategory: lastReceivedCategory ?? this.lastReceivedCategory,
      lastReceivedRoute: lastReceivedRoute ?? this.lastReceivedRoute,
      lastTappedMessageId: lastTappedMessageId ?? this.lastTappedMessageId,
      lastTappedRoute: lastTappedRoute ?? this.lastTappedRoute,
      logs: logs ?? this.logs,
    );
  }
}

class FcmDiagnosticNotifier extends Notifier<FcmDiagnosticData> {
  @override
  FcmDiagnosticData build() {
    return const FcmDiagnosticData();
  }

  void updateData(FcmDiagnosticData Function(FcmDiagnosticData) updater) {
    state = updater(state);
  }

  void addLog(String entry) {
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    final formatted = '[$timeStr] $entry';
    final newLogs = [formatted, ...state.logs];
    if (newLogs.length > 60) newLogs.removeLast();
    state = state.copyWith(logs: newLogs);
  }
}

final fcmDiagnosticStateProvider =
    NotifierProvider<FcmDiagnosticNotifier, FcmDiagnosticData>(() {
      return FcmDiagnosticNotifier();
    });

final fcmServiceProvider = Provider<FcmService>((ref) {
  final service = FcmService(ref);
  activeFcmServiceInstance = service;
  ref.onDispose(service.dispose);
  return service;
});

class FcmService {
  FcmService(this._ref) {
    activeFcmServiceInstance = this;
  }

  final Ref _ref;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedAppSub;
  bool _initialized = false;
  String? _currentToken;

  bool get isInitialized => _initialized;
  String? get currentToken => _currentToken;

  FcmDiagnosticNotifier get _notifier =>
      _ref.read(fcmDiagnosticStateProvider.notifier);

  void onTokenSyncSuccess(String token, String platform) {
    _currentToken = token;
    _notifier.updateData(
      (d) => d.copyWith(
        backendTokenSyncStatus: 'SUCCESS',
        lastTokenSyncTime: DateTime.now(),
        maskedToken: maskToken(token),
      ),
    );
    _notifier.addLog(
      'Token registered with backend ($platform): ${maskToken(token)}',
    );
  }

  Future<void> initialize() async {
    if (_initialized) return;

    if (Firebase.apps.isEmpty) {
      _notifier.updateData(
        (d) => d.copyWith(
          isFirebaseInitialized: false,
          firebaseInitError:
              'Firebase.apps is empty. Please verify google-services.json and DefaultFirebaseOptions.',
        ),
      );
      _notifier.addLog(
        'Firebase not initialized. Deferring FCM setup until credentials are provided.',
      );
      return;
    }

    try {
      _notifier.updateData(
        (d) => d.copyWith(isFirebaseInitialized: true, firebaseInitError: null),
      );
      _notifier.addLog(
        'Firebase initialized successfully for project sevanest-ab168',
      );

      final messaging = FirebaseMessaging.instance;

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final settings = await messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      final statusStr = settings.authorizationStatus.name.toUpperCase();
      _notifier.updateData((d) => d.copyWith(permissionStatus: statusStr));
      _notifier.addLog('Notification permission status: $statusStr');

      _tokenRefreshSub?.cancel();
      _onMessageSub?.cancel();
      _onOpenedAppSub?.cancel();

      _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) async {
        _currentToken = newToken;
        _notifier.updateData(
          (d) => d.copyWith(
            maskedToken: maskToken(newToken),
            lastTokenRefreshTime: DateTime.now(),
          ),
        );
        _notifier.addLog('FCM Token refreshed: ${maskToken(newToken)}');
        await syncToken(explicitToken: newToken);
      });

      _onMessageSub = FirebaseMessaging.onMessage.listen((
        RemoteMessage message,
      ) {
        handleForegroundMessageFromPush(message);
      });

      _onOpenedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((
        RemoteMessage message,
      ) {
        handleNotificationPayloadTap(message.data);
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        handleNotificationPayloadTap(initialMessage.data);
      }

      _initialized = true;
      _notifier.addLog('FcmService listeners registered successfully');

      try {
        final token = await messaging.getToken();
        _currentToken = token;
        _notifier.updateData((d) => d.copyWith(maskedToken: maskToken(token)));
        _notifier.addLog('Initial FCM Token: ${maskToken(token)}');
      } catch (tokenErr) {
        _notifier.addLog('Initial token fetch error: $tokenErr');
      }

      await syncToken();
    } catch (e, stack) {
      _notifier.addLog('FcmService init error: $e');
      developer.log(
        'Error during FcmService initialization: $e',
        name: 'FCM',
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<NotificationSettings?> requestPermission() async {
    if (Firebase.apps.isEmpty) {
      _notifier.addLog('Cannot request permissions: Firebase not initialized');
      return null;
    }
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      final statusStr = settings.authorizationStatus.name.toUpperCase();
      _notifier.updateData((d) => d.copyWith(permissionStatus: statusStr));
      _notifier.addLog('Permission re-requested: $statusStr');
      return settings;
    } catch (e) {
      _notifier.addLog('Permission request error: $e');
      return null;
    }
  }

  Future<void> syncToken({String? explicitToken}) async {
    final authState = _ref.read(authStateProvider);
    if (authState.status != AuthStatus.authenticated) {
      _notifier.updateData(
        (d) => d.copyWith(backendTokenSyncStatus: 'SKIPPED_NOT_AUTHENTICATED'),
      );
      _notifier.addLog('Token sync skipped: worker session not authenticated');
      return;
    }

    String? token = explicitToken ?? _currentToken;
    if (explicitToken != null) {
      _currentToken = explicitToken;
    }
    if (token == null && Firebase.apps.isNotEmpty) {
      try {
        final messaging = FirebaseMessaging.instance;
        token = await messaging.getToken();
        _currentToken = token;
        _notifier.updateData((d) => d.copyWith(maskedToken: maskToken(token)));
      } catch (tokenErr) {
        _notifier.updateData(
          (d) => d.copyWith(backendTokenSyncStatus: 'TOKEN_FETCH_FAILED'),
        );
        _notifier.addLog('Failed to fetch FCM token: $tokenErr');
        return;
      }
    }

    if (token != null && token.isNotEmpty) {
      await _syncTokenToBackend(token);
    }
  }

  Future<void> _syncTokenToBackend(
    String token, {
    String? platformOverride,
  }) async {
    final platform =
        platformOverride ??
        (defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID');
    try {
      final repo = _ref.read(notificationsRepositoryProvider);
      await repo.registerDeviceToken(token, platform: platform);
      _notifier.updateData(
        (d) => d.copyWith(
          backendTokenSyncStatus: 'SUCCESS',
          lastTokenSyncTime: DateTime.now(),
          maskedToken: maskToken(token),
        ),
      );
      _notifier.addLog(
        'Token registered with backend ($platform): ${maskToken(token)}',
      );
    } catch (e) {
      _notifier.updateData(
        (d) => d.copyWith(backendTokenSyncStatus: 'FAILED: $e'),
      );
      _notifier.addLog('Failed to register token with backend ($platform): $e');
    }
  }

  Future<void> onLogout() async {
    try {
      final repo = _ref.read(notificationsRepositoryProvider);
      await repo.unbindDeviceToken();
      _notifier.updateData(
        (d) => d.copyWith(
          backendTokenSyncStatus: 'UNBOUND_LOGOUT',
          maskedToken: null,
        ),
      );
      _notifier.addLog('FCM Device token unbound from session');
    } catch (e) {
      _notifier.addLog('Failed to unbind FCM token: $e');
    }

    _currentToken = null;

    if (Firebase.apps.isNotEmpty) {
      try {
        await FirebaseMessaging.instance.deleteToken();
      } catch (_) {}
    }
  }

  String _extractCategory(RemoteMessage message) {
    final raw =
        message.data['routeType'] ??
        message.data['category'] ??
        message.data['eventType'] ??
        message.data['type'] ??
        'BOOKING';
    return raw.toString().trim().toUpperCase();
  }

  String _extractTitle(RemoteMessage message) {
    return message.notification?.title ??
        message.data['title'] ??
        message.data['heading'] ??
        'SevaNest Notification';
  }

  String _extractBody(RemoteMessage message) {
    return message.notification?.body ??
        message.data['body'] ??
        message.data['message'] ??
        message.data['description'] ??
        '';
  }

  void refreshInboxAndBadge() {
    try {
      _ref.read(notificationsStateProvider.notifier).refreshInboxAndBadge();
    } catch (e) {
      developer.log('Failed to refresh notifications state: $e', name: 'FCM');
    }
  }

  void handleForegroundMessageFromPush(
    RemoteMessage message, {
    bool refreshBackend = false,
  }) {
    final rawNotifId = message.data['notificationId']?.toString().trim();
    final rawDataId = message.data['id']?.toString().trim();
    final messageId = (rawNotifId != null && rawNotifId.isNotEmpty)
        ? rawNotifId
        : (rawDataId != null && rawDataId.isNotEmpty)
        ? rawDataId
        : (message.messageId ??
              'fcm_${DateTime.now().millisecondsSinceEpoch}');
    final category = _extractCategory(message);
    final title = _extractTitle(message);
    final body = _extractBody(message);
    final routeId =
        message.data['routeId']?.toString() ??
        message.data['targetId']?.toString() ??
        message.data['ticketId']?.toString() ??
        message.data['bookingId']?.toString() ??
        message.data['interviewId']?.toString();
    final explicitRoute = message.data['route']?.toString().trim();
    final routeType = (explicitRoute != null && explicitRoute.isNotEmpty)
        ? explicitRoute
        : (message.data['routeType']?.toString().trim().isNotEmpty == true
              ? message.data['routeType'].toString().trim()
              : category);
    final deepLink = _resolveDeepLinkRoute(category, explicitRoute);

    _notifier.updateData(
      (d) => d.copyWith(
        lastReceivedMessageId: messageId,
        lastReceivedMessageTime: DateTime.now(),
        lastReceivedCategory: category,
        lastReceivedRoute: deepLink,
      ),
    );
    _notifier.addLog('Foreground message: $messageId ($category)');

    final item = NotificationItemModel(
      id: messageId,
      title: title,
      message: body,
      time: 'Just now',
      category: category,
      isRead: false,
      deepLinkRoute: deepLink,
      targetId: routeId,
    );

    try {
      _ref.read(notificationsStateProvider.notifier).addNotification(item);
      if (refreshBackend) {
        refreshInboxAndBadge();
      }
    } catch (_) {}

    BuildContext? navContext;
    try {
      navContext = AppRouter.navigatorKey.currentContext;
    } catch (_) {}
    if (navContext != null) {
      final messenger = ScaffoldMessenger.maybeOf(navContext);
      if (messenger != null) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_rounded,
                      color: Color(0xFF9CF2E8),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFD1E4E2),
                    ),
                  ),
                ],
              ],
            ),
            backgroundColor: const Color(0xFF003733),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            action: SnackBarAction(
              label: 'View',
              textColor: const Color(0xFF9CF2E8),
              onPressed: () {
                messenger.removeCurrentSnackBar(
                  reason: SnackBarClosedReason.action,
                );
                unawaited(
                  _ref
                      .read(notificationsStateProvider.notifier)
                      .markAsRead(item.id),
                );
                navigateToTargetScreen(routeType, routeId);
              },
            ),
          ),
        );
      }
    }
  }

  String? _resolveDeepLinkRoute(String category, String? explicitRoute) {
    if (explicitRoute != null && explicitRoute.isNotEmpty) {
      return explicitRoute;
    }

    switch (category) {
      case 'BOOKING':
      case 'JOB_OFFER':
      case 'NEW_JOB':
      case 'JOB_OPPORTUNITY':
        return RouteNames.jobs;
      case 'INTERVIEW':
      case 'SCHEDULE':
        return RouteNames.interviewSchedule;
      case 'WORK':
      case 'JOB_CONFIRMATION':
      case 'WORKER_ACCEPTED':
        return RouteNames.activeWork;
      case 'ATTENDANCE':
        return RouteNames.attendance;
      case 'VERIFICATION':
      case 'VERIFICATION_REJECTED':
      case 'VERIFICATION_APPROVED':
      case 'REVERIFICATION':
      case 'REVERIFICATION_REQUESTED':
      case 'REVERIFY':
      case 'RECHECK_DUE':
      case 'CHECK_REOPENED':
      case 'RESUBMISSION_REQUIRED':
      case 'ACTION_REQUIRED':
      case 'WORKER_VERIFIED':
        return RouteNames.verificationStatus;
      case 'DOCUMENT_REJECTED':
      case 'DOCUMENTS':
      case 'KYC':
        return RouteNames.documents;
      case 'WORKER_ACTIVATED':
        return RouteNames.jobs;
      case 'PAYMENT':
      case 'EARNINGS':
        return RouteNames.earnings;
      case 'WALLET':
        return RouteNames.wallet;
      case 'SUPPORT':
        return RouteNames.support;
      case 'RATING':
        return RouteNames.ratings;
      default:
        return RouteNames.notifications;
    }
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _onMessageSub?.cancel();
    _onOpenedAppSub?.cancel();
    if (activeFcmServiceInstance == this) {
      activeFcmServiceInstance = null;
    }
  }

  @visibleForTesting
  void handleForegroundMessageForTesting(RemoteMessage message) {
    handleForegroundMessageFromPush(message);
  }

  @visibleForTesting
  String? resolveDeepLinkRouteForTesting(
    String category,
    String? explicitRoute,
  ) {
    return _resolveDeepLinkRoute(category, explicitRoute);
  }

  @visibleForTesting
  Future<void> syncTokenForTesting(String token, {String? platform}) async {
    await _syncTokenToBackend(token, platformOverride: platform);
  }

  Future<TestPushResult> sendTestPushNotification() async {
    final authState = _ref.read(authStateProvider);
    if (authState.status != AuthStatus.authenticated) {
      _notifier.addLog('Test push rejected: worker not authenticated');
      return const TestPushResult(
        success: false,
        message: 'Worker is not authenticated. Please log in first.',
      );
    }

    final token = _currentToken;
    if (token == null || token.isEmpty) {
      _notifier.addLog('Test push rejected: no FCM token available');
      return const TestPushResult(
        success: false,
        message:
            'No FCM token available for this device. Please verify notification permissions.',
      );
    }

    const title = 'SevaNest Test Notification';
    const body = 'Your push notification setup is working successfully!';
    final payloadData = {
      'eventType': 'TEST_NOTIFICATION',
      'type': 'TEST',
      'category': 'BOOKING',
      'routeType': 'BOOKING',
      'timestamp': DateTime.now().toIso8601String(),
    };

    _notifier.addLog('Initiating real push notification via backend...');
    developer.log(
      'Initiating test push request to backend for token: ${maskToken(token)}',
      name: 'FCM',
    );

    try {
      final repo = _ref.read(notificationsRepositoryProvider);
      final response = await repo.sendTestPushNotification(
        token: token,
        title: title,
        body: body,
        data: payloadData,
      );

      _notifier.addLog('Backend test push response: $response');
      developer.log('Backend test push response: $response', name: 'FCM');
      return TestPushResult(
        success: true,
        rawResponse: response,
        message: 'Backend accepted test push request. Full response: $response',
      );
    } catch (e) {
      final errMsg = e.toString();
      _notifier.addLog('Test push dispatch failed: $errMsg');
      developer.log(
        'Test push dispatch failed: $errMsg',
        name: 'FCM',
        error: e,
      );

      if (errMsg.contains('404') || errMsg.contains('NotFoundFailure')) {
        return const TestPushResult(
          success: false,
          isEndpointMissing: true,
          message:
              'Backend test push endpoint (POST /api/v1/notifications/test-push) returned 404.',
        );
      }

      return TestPushResult(
        success: false,
        message: 'Test push dispatch error: $errMsg',
      );
    }
  }

  void simulateNotification({
    required String title,
    required String body,
    required String category,
    String? targetId,
    String? explicitRoute,
  }) {
    if (!kDebugMode) return;

    final simulatedMessage = RemoteMessage(
      messageId: 'sim_${DateTime.now().millisecondsSinceEpoch}',
      data: {
        'title': title,
        'body': body,
        'category': category,
        'routeType': category,
        'targetId': ?targetId,
        'routeId': ?targetId,
        'route': ?explicitRoute,
      },
    );
    handleForegroundMessageFromPush(simulatedMessage);
  }
}
