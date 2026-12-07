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
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/domain/entities/kyc_document_category.dart';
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

/// Stores an initial push notification tap received before Navigator mounts (terminated app launch).
Map<String, dynamic>? _pendingNotificationTapPayload;
bool _topLevelPushListenersAttached = false;
String? _lastHandledTapNotifId;
DateTime? _lastHandledTapAt;

@visibleForTesting
Map<String, dynamic>? get pendingNotificationTapPayloadForTesting =>
    _pendingNotificationTapPayload;

@visibleForTesting
void clearPendingNotificationTapForTesting() {
  _pendingNotificationTapPayload = null;
}

/// Consumes any deferred notification tap after Splash / Auth bootstrap has mounted Home.
Future<void> consumePendingNotificationTap() async {
  final pending = _pendingNotificationTapPayload;
  if (pending == null) return;
  if (AppRouter.navigatorKey.currentState == null) return;
  _pendingNotificationTapPayload = null;
  await handleNotificationPayloadTapAsync(pending);
}

bool _isVerificationNotificationToken(String token) {
  final upper = token.toUpperCase().trim();
  if (upper.isEmpty) return false;
  return upper.contains('VERIF') ||
      upper.contains('RECHECK') ||
      upper.contains('RESUBMIT') ||
      upper.contains('REOPEN') ||
      upper.contains('DOCUMENT_REJECT') ||
      upper.contains('DOCUMENTS_SUBMITTED') ||
      upper.contains('CHECK_') ||
      upper.contains('CHECKS_') ||
      upper.contains('CORRECTION') ||
      upper.contains('APPLICATION_') ||
      upper.contains('WORKER_ACTIVAT') ||
      upper.contains('WORKER_REJECT') ||
      upper.contains('SIGN_OFF') ||
      upper.contains('SIGNED_OFF') ||
      upper.contains('REVIEW_STARTED') ||
      upper.contains('ADDITIONAL_') ||
      upper.contains('INFO_REQUESTED') ||
      upper.contains('EXPIR') ||
      upper.contains('REMIND') ||
      upper == 'DOCUMENTS' ||
      upper == 'KYC' ||
      upper == 'ACTION_REQUIRED' ||
      upper == 'CHECK' ||
      upper == 'DOCUMENT';
}

bool _isActionableVerificationToken(String upperToken) {
  if (upperToken.contains('APPLICATION_REJECT') ||
      upperToken.contains('WORKER_REJECT')) {
    return false;
  }
  return upperToken.contains('REVERIF') ||
      upperToken.contains('RECHECK') ||
      upperToken.contains('RESUBMIT') ||
      upperToken.contains('REOPEN') ||
      upperToken.contains('ACTION_REQUIRED') ||
      upperToken.contains('CORRECTION') ||
      upperToken.contains('ADDITIONAL_') ||
      upperToken.contains('INFO_REQUESTED') ||
      upperToken.contains('EXPIR') ||
      upperToken.contains('REMIND') ||
      upperToken.contains('REJECT');
}

/// Navigates to the specific reopened/rejected document upload screen when resolvable,
/// or routes informational/application-level notifications to Verification Status or Jobs.
Future<void> openNotificationTarget({
  NavigatorState? navigator,
  ProviderContainer? container,
  String? routeType,
  String? routeId,
  String? checkType,
  String? checkId,
  String? remarks,
  String? rejectionCode,
  bool? isActionableEvent,
  String? explicitRoute,
}) async {
  final nav = navigator ?? AppRouter.navigatorKey.currentState;
  if (nav == null) return;

  final type = (routeType ?? '').toUpperCase().trim();
  if (type == 'WORKER_ACTIVATED' || type.contains('APPLICATION_APPROVED')) {
    ProviderContainer? effectiveContainer = container;
    if (effectiveContainer == null) {
      try {
        effectiveContainer = ProviderScope.containerOf(nav.context, listen: false);
      } catch (_) {}
    }
    if (effectiveContainer != null) {
      unawaited(
        effectiveContainer
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress(silent: true),
      );
    }
    await nav.pushNamed(RouteNames.jobs);
    return;
  }

  if (explicitRoute != null &&
      explicitRoute.isNotEmpty &&
      explicitRoute != RouteNames.verificationStatus &&
      explicitRoute != RouteNames.documents &&
      explicitRoute != RouteNames.resubmitDocument) {
    nav.pushNamed(explicitRoute, arguments: routeId);
    return;
  }

  final isVerification = explicitRoute == RouteNames.resubmitDocument ||
      explicitRoute == RouteNames.verificationStatus ||
      explicitRoute == RouteNames.documents ||
      _isVerificationNotificationToken(type) ||
      (checkType != null && checkType.trim().isNotEmpty) ||
      (checkId != null && checkId.trim().isNotEmpty);

  if (isVerification) {
    ProviderContainer? effectiveContainer = container;
    if (effectiveContainer == null) {
      try {
        effectiveContainer = ProviderScope.containerOf(nav.context, listen: false);
      } catch (_) {}
    }

    OnboardingWizardState? obState;
    if (effectiveContainer != null) {
      var loaded = effectiveContainer.read(onboardingStateProvider);
      if (loaded.verificationStatus == null) {
        try {
          await effectiveContainer
              .read(onboardingStateProvider.notifier)
              .loadInitialProgress(silent: true);
          loaded = effectiveContainer.read(onboardingStateProvider);
        } catch (_) {}
      }
      obState = loaded;
    }

    final checks = obState?.verificationStatus?.checks ?? const <CheckViewModel>[];
    CheckViewModel? matchedCheck;
    final cleanCheckId = checkId?.trim();
    if (cleanCheckId != null && cleanCheckId.isNotEmpty) {
      for (final c in checks) {
        if (c.id == cleanCheckId) {
          matchedCheck = c;
          break;
        }
      }
    }

    final explicitCategory = KycCategoryConfig.findByCheckType(checkType) ??
        KycCategoryConfig.findByCheckType(routeId);
    if (matchedCheck == null && explicitCategory != null) {
      for (final alias in explicitCategory.aliases) {
        final found = checks
            .where((c) => c.checkType.toUpperCase() == alias.toUpperCase())
            .firstOrNull;
        if (found != null) {
          matchedCheck = found;
          break;
        }
      }
    }

    if (matchedCheck == null && checks.isNotEmpty) {
      final reopened = checks
          .where((c) => c.requiresWorkerReverification)
          .toList();
      if (reopened.length == 1) {
        matchedCheck = reopened.first;
      }
    }

    final resolvedCheckType = matchedCheck?.checkType ??
        explicitCategory?.checkType ??
        (checkType != null && checkType.trim().isNotEmpty
            ? checkType.trim().toUpperCase()
            : null);

    final shouldOpenCorrection =
        isActionableEvent ?? _isActionableVerificationToken(type);
    final checkAllowsUpload = matchedCheck == null ||
        matchedCheck.requiresWorkerReverification ||
        !matchedCheck.isApproved;

    if (shouldOpenCorrection &&
        resolvedCheckType != null &&
        checkAllowsUpload) {
      final resolvedRemarks =
          (matchedCheck != null && matchedCheck.effectiveRemark.isNotEmpty)
              ? matchedCheck.effectiveRemark
              : remarks;
      await nav.pushNamed(
        RouteNames.resubmitDocument,
        arguments: <String, dynamic>{
          'checkType': resolvedCheckType,
          'checkTitle': KycCategoryConfig.displayTitleForCheckType(resolvedCheckType),
          'reviewerRemarks': resolvedRemarks,
          'rejectionCode': matchedCheck?.rejectionCode ?? rejectionCode,
          'isTerminal': matchedCheck?.terminal ?? false,
        },
      );
      if (effectiveContainer != null) {
        unawaited(
          effectiveContainer
              .read(onboardingStateProvider.notifier)
              .loadInitialProgress(silent: true),
        );
      }
      return;
    }

    final fallback = (explicitRoute == RouteNames.resubmitDocument ||
            explicitRoute == null ||
            explicitRoute.isEmpty)
        ? ((type == 'DOCUMENT_REJECTED' || type == 'DOCUMENTS' || type == 'KYC')
            ? RouteNames.documents
            : RouteNames.verificationStatus)
        : explicitRoute;
    await nav.pushNamed(fallback);
    if (effectiveContainer != null) {
      unawaited(
        effectiveContainer
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress(silent: true),
      );
    }
    return;
  }

  if (routeType == null || routeType.isEmpty) {
    nav.pushNamed(RouteNames.notifications);
    return;
  }

  if (routeType.startsWith('/')) {
    nav.pushNamed(routeType, arguments: routeId);
    return;
  }

  switch (type) {
    case 'BOOKING':
    case 'JOB':
    case 'JOB_OFFER':
    case 'NEW_JOB':
    case 'JOB_OPPORTUNITY':
      if (routeId != null && routeId.isNotEmpty) {
        nav.pushNamed(RouteNames.jobDetail, arguments: routeId);
      } else {
        nav.pushNamed(RouteNames.jobs);
      }
      break;

    case 'INTERVIEW':
    case 'INTERVIEWS':
    case 'SCHEDULE':
    case 'INTERVIEW_REQUEST':
    case 'INTERVIEW_REQUESTS':
    case 'INTERVIEW_SCHEDULED':
      if (routeId != null && routeId.isNotEmpty) {
        nav.pushNamed(RouteNames.interviewDetail, arguments: routeId);
      } else {
        nav.pushNamed(RouteNames.interviewRequests);
      }
      break;

    case 'WORK':
    case 'ACTIVE_WORK':
    case 'JOB_CONFIRMATION':
    case 'WORKER_ACCEPTED':
    case 'BOOKING_ACCEPTED':
    case 'BOOKING_CONFIRMED':
      nav.pushNamed(RouteNames.activeWork, arguments: routeId);
      break;

    case 'CONFIRMED_BOOKING':
      nav.pushNamed(RouteNames.confirmedBooking, arguments: routeId);
      break;

    case 'ATTENDANCE':
      nav.pushNamed(RouteNames.attendance);
      break;

    case 'WORKER_ACTIVATED':
      nav.pushNamed(RouteNames.jobs);
      break;

    case 'PAYMENT':
    case 'EARNINGS':
      nav.pushNamed(RouteNames.earnings);
      break;

    case 'WALLET':
      nav.pushNamed(RouteNames.wallet);
      break;

    case 'SUPPORT':
    case 'SUPPORT_TICKET':
    case 'SUPPORT_MESSAGE':
    case 'TICKET':
    case 'TICKET_REPLY':
      if (routeId != null && routeId.isNotEmpty) {
        nav.pushNamed(RouteNames.supportTicketDetail, arguments: routeId);
      } else {
        nav.pushNamed(RouteNames.support);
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
        nav.pushNamed(RouteNames.supportTicketDetail, arguments: routeId);
      } else {
        nav.pushNamed(RouteNames.notifications);
      }
      break;

    case 'RATING':
    case 'RATINGS':
      nav.pushNamed(RouteNames.ratings);
      break;

    default:
      nav.pushNamed(RouteNames.notifications);
      break;
  }
}

/// Navigates to target screen using routeType and routeId from push data.
void navigateToTargetScreen(String? routeType, String? routeId) {
  unawaited(openNotificationTarget(routeType: routeType, routeId: routeId));
}

/// Handles notification payload click/tap (foreground/background/terminated).
Future<void> handleNotificationPayloadTapAsync(Map<String, dynamic> data) async {
  if (AppRouter.navigatorKey.currentState == null) {
    _pendingNotificationTapPayload = Map<String, dynamic>.from(data);
    return;
  }

  final parsed = NotificationItemModel.fromJson(data);
  final rawNotifId = data['notificationId'] ?? data['id'];
  final idStr = rawNotifId?.toString();
  final dedupeKey = (idStr != null && idStr.isNotEmpty)
      ? idStr
      : '${parsed.category}|${parsed.checkId ?? ''}|${parsed.checkType ?? ''}|${parsed.targetId ?? ''}';
  final now = DateTime.now();
  if (_lastHandledTapNotifId == dedupeKey &&
      _lastHandledTapAt != null &&
      now.difference(_lastHandledTapAt!) < const Duration(seconds: 2)) {
    return;
  }
  _lastHandledTapNotifId = dedupeKey;
  _lastHandledTapAt = now;
  if (idStr != null && idStr.isNotEmpty) {
    final activeService = activeFcmServiceInstance;
    if (activeService != null) {
      unawaited(activeService.markNotificationReadAndAck(idStr));
    } else {
      unawaited(acknowledgePushNotification(idStr, eventType: 'TAPPED'));
      unawaited(markPushNotificationRead(idStr));
    }
  }

  final routeType =
      data['routeType']?.toString() ??
      data['event']?.toString() ??
      data['eventType']?.toString() ??
      data['type']?.toString() ??
      data['category']?.toString() ??
      (data['route'] is String ? data['route']?.toString() : null);
  final routeId =
      parsed.targetId ??
      data['routeId']?.toString() ??
      data['targetId']?.toString() ??
      data['id']?.toString();

  await openNotificationTarget(
    routeType: routeType,
    routeId: routeId,
    checkType: parsed.checkType,
    checkId: parsed.checkId,
    remarks: parsed.remarks,
    rejectionCode: parsed.rejectionCode,
    isActionableEvent: parsed.isActionableCorrectionEvent,
    explicitRoute: parsed.deepLinkRoute,
  );
}

/// Handles notification payload click/tap synchronously.
void handleNotificationPayloadTap(Map<String, dynamic> data) {
  unawaited(handleNotificationPayloadTapAsync(data));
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
        final parsed = NotificationItemModel.fromJson({
          ...m.data,
          if (m.notification?.title != null) 'title': m.notification!.title,
          if (m.notification?.body != null) 'body': m.notification!.body,
        });
        final title = m.notification?.title ??
            m.data['title']?.toString() ??
            m.data['heading']?.toString() ??
            (parsed.isVerificationNotification ? parsed.title : null);
        final body = m.notification?.body ??
            m.data['body']?.toString() ??
            m.data['message']?.toString() ??
            (parsed.isVerificationNotification ? parsed.message : null);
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
    _topLevelPushListenersAttached = true;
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

      if (!_topLevelPushListenersAttached) {
        _onMessageSub = FirebaseMessaging.onMessage.listen((
          RemoteMessage message,
        ) {
          handleForegroundMessageFromPush(message, refreshBackend: true);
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
      }
      if (_pendingNotificationTapPayload != null) {
        unawaited(consumePendingNotificationTap());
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
        message.data['event'] ??
        message.data['type'] ??
        'BOOKING';
    return raw.toString().trim().toUpperCase();
  }

  void refreshInboxAndBadge() {
    try {
      _ref.read(notificationsStateProvider.notifier).refreshInboxAndBadge();
    } catch (e) {
      developer.log('Failed to refresh notifications state: $e', name: 'FCM');
    }
  }

  Future<void> markNotificationReadAndAck(String notificationId) async {
    if (notificationId.isEmpty) return;
    try {
      await _ref
          .read(notificationsStateProvider.notifier)
          .markAsRead(notificationId);
    } catch (_) {
      await acknowledgePushNotification(notificationId, eventType: 'TAPPED');
      await markPushNotificationRead(notificationId);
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
    final rawCheckType = (message.data['checkType'] ?? message.data['documentType'])
        ?.toString()
        .trim();
    final rawRemarks =
        (message.data['remarks'] ??
                message.data['reviewerRemarks'] ??
                message.data['reason'])
            ?.toString()
            .trim();
    final parsedItem = NotificationItemModel.fromJson({
      ...message.data,
      'id': messageId,
      'event': message.data['event'] ?? message.data['eventType'] ?? category,
      'title': message.notification?.title ??
          message.data['title'] ??
          message.data['heading'],
      'body': message.notification?.body ??
          message.data['body'] ??
          message.data['message'] ??
          message.data['description'],
      if (rawCheckType != null && rawCheckType.isNotEmpty)
        'checkType': rawCheckType,
      if (rawRemarks != null && rawRemarks.isNotEmpty) 'remarks': rawRemarks,
    });
    final title = parsedItem.title;
    final body = parsedItem.message;
    final routeId =
        parsedItem.targetId ??
        message.data['routeId']?.toString() ??
        message.data['targetId']?.toString() ??
        message.data['ticketId']?.toString() ??
        message.data['bookingId']?.toString() ??
        message.data['interviewId']?.toString();
    final explicitRoute = message.data['route'] is String
        ? message.data['route']?.toString().trim()
        : null;
    final routeType = (explicitRoute != null && explicitRoute.isNotEmpty)
        ? explicitRoute
        : (message.data['routeType']?.toString().trim().isNotEmpty == true
              ? message.data['routeType'].toString().trim()
              : category);
    final deepLink =
        parsedItem.deepLinkRoute ?? _resolveDeepLinkRoute(category, explicitRoute);

    _notifier.updateData(
      (d) => d.copyWith(
        lastReceivedMessageId: messageId,
        lastReceivedMessageTime: DateTime.now(),
        lastReceivedCategory: category,
        lastReceivedRoute: deepLink,
      ),
    );
    _notifier.addLog('Foreground message: $messageId ($category)');

    final item = parsedItem.copyWith(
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
        if (parsedItem.isVerificationNotification) {
          unawaited(
            _ref
                .read(onboardingStateProvider.notifier)
                .loadInitialProgress(silent: true),
          );
        }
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
                unawaited(markNotificationReadAndAck(item.id));
                unawaited(
                  openNotificationTarget(
                    routeType: routeType,
                    routeId: routeId,
                    checkType: parsedItem.checkType,
                    checkId: parsedItem.checkId,
                    remarks: parsedItem.remarks,
                    rejectionCode: parsedItem.rejectionCode,
                    isActionableEvent: parsedItem.isActionableCorrectionEvent,
                    explicitRoute: deepLink,
                  ),
                );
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
      case 'APPLICATION_APPROVED':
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
        if (_isVerificationNotificationToken(category)) {
          return RouteNames.verificationStatus;
        }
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
