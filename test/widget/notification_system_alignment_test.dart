import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/services/fcm_service.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/state/notifications_state.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';

class _MemTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'worker_jwt';

  @override
  Future<String?> getRefreshToken() async => 'worker_refresh';

  @override
  Future<String?> getWorkerId() async => 'worker_1';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class _MemDraftStorage implements LocalDraftStorage {
  @override
  Future<void> clearOnboardingDraft() async {}

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => {};

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<bool> isFirstLaunchCompleted() async => true;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {}

  @override
  Future<void> setFirstLaunchCompleted() async {}

  @override
  Future<void> setPreferredLanguage(String lang) async {}
}

class _MockHttpClient extends http.BaseClient {
  _MockHttpClient(this._handler);

  final Future<http.Response> Function(http.BaseRequest req) _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final res = await _handler(request);
    return http.StreamedResponse(
      Stream.value(res.bodyBytes),
      res.statusCode,
      headers: res.headers,
    );
  }
}

Future<void> _pumpIo(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Complete Notification System Alignment', () {
    test('parses all 13 verification & application events with optional fields and action flags', () {
      final nowIso = DateTime.now().toIso8601String();
      final specs = <({
        String event,
        String expectedTitlePart,
        bool actionable,
        String expectedRoute,
      })>[
        (
          event: 'VERIFICATION_CHECK_REJECTED',
          expectedTitlePart: 'Document Correction Required',
          actionable: true,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'CORRECTION_REQUIRED',
          expectedTitlePart: 'Document Correction Required',
          actionable: true,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'VERIFICATION_RECHECK_REQUESTED',
          expectedTitlePart: 'Document Re-verification Required',
          actionable: true,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'DOCUMENTS_SUBMITTED',
          expectedTitlePart: 'Replacement Document Submitted',
          actionable: false,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'REVIEW_STARTED',
          expectedTitlePart: 'Document Review Started',
          actionable: false,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'CHECK_APPROVED',
          expectedTitlePart: 'Approved',
          actionable: false,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'CHECK_REJECTED',
          expectedTitlePart: 'Document Correction Required',
          actionable: true,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'ALL_CHECKS_APPROVED',
          expectedTitlePart: 'Awaiting Activation',
          actionable: false,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'VERIFICATION_SIGNED_OFF',
          expectedTitlePart: 'Awaiting Activation',
          actionable: false,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'WORKER_ACTIVATED',
          expectedTitlePart: 'Account Activated',
          actionable: false,
          expectedRoute: RouteNames.jobs,
        ),
        (
          event: 'APPLICATION_REJECTED',
          expectedTitlePart: 'Application Not Approved',
          actionable: false,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'ADDITIONAL_INFO_REQUESTED',
          expectedTitlePart: 'Document Re-verification Required',
          actionable: true,
          expectedRoute: RouteNames.verificationStatus,
        ),
        (
          event: 'DOCUMENT_EXPIRING',
          expectedTitlePart: 'Document Renewal Reminder',
          actionable: true,
          expectedRoute: RouteNames.verificationStatus,
        ),
      ];

      for (final spec in specs) {
        final model = NotificationItemModel.fromJson({
          'id': 'ntf_${spec.event}',
          'event': spec.event,
          'title': null,
          'body': null,
          'route': null,
          'checkType': 'IDENTITY',
          'readAt': null,
          'createdAt': nowIso,
        });

        expect(model.isVerificationNotification, isTrue, reason: spec.event);
        expect(
          model.title,
          contains(spec.expectedTitlePart),
          reason: '${spec.event} title=${model.title}',
        );
        expect(
          model.isActionableCorrectionEvent,
          spec.actionable,
          reason: spec.event,
        );
        expect(model.deepLinkRoute, spec.expectedRoute, reason: spec.event);
      }
    });

    test('deduplicates FCM foreground additions & paginated inbox fetches cleanly', () async {
      var pageCalls = <int>[];
      final mockClient = _MockHttpClient((req) async {
        if (req.url.path == '/api/v1/notifications') {
          final page = int.parse(req.url.queryParameters['page'] ?? '1');
          pageCalls.add(page);
          final data = page == 1
              ? [
                  {
                    'id': 'ntf_1',
                    'event': 'VERIFICATION_RECHECK_REQUESTED',
                    'title': 'Re-verification needed',
                    'body': 'Upload clear Aadhaar.',
                    'route': {'type': 'check', 'id': 'chk_id_1'},
                    'readAt': null,
                    'createdAt': '2026-12-04T10:00:00Z',
                  },
                  {
                    'id': 'ntf_2',
                    'event': 'REVIEW_STARTED',
                    'title': 'Review Started',
                    'body': 'Address check under review.',
                    'route': null,
                    'readAt': '2026-12-04T09:00:00Z',
                    'createdAt': '2026-12-04T08:00:00Z',
                  },
                ]
              : [
                  // Overlapping ntf_2 from page shift + ntf_3 older item
                  {
                    'id': 'ntf_2',
                    'event': 'REVIEW_STARTED',
                    'title': 'Review Started',
                    'body': 'Address check under review.',
                    'route': null,
                    'readAt': '2026-12-04T09:00:00Z',
                    'createdAt': '2026-12-04T08:00:00Z',
                  },
                  {
                    'id': 'ntf_3',
                    'event': 'DOCUMENTS_SUBMITTED',
                    'title': 'Submitted',
                    'body': 'Submitted for review.',
                    'route': null,
                    'readAt': '2026-12-03T12:00:00Z',
                    'createdAt': '2026-12-03T10:00:00Z',
                  },
                ];
          return http.Response(
            jsonEncode({
              'data': data,
              'meta': {'page': page, 'limit': 2, 'total': 3},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path == '/api/v1/notifications/unread-count') {
          return http.Response(jsonEncode({'count': 1, 'unread': 1}), 200);
        }
        return http.Response('{}', 200);
      });

      final repo = NotificationsRepositoryImpl(
        apiClient: ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: mockClient,
        ),
      );
      final container = ProviderContainer(
        overrides: [notificationsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(notificationsStateProvider.notifier);
      await notifier.loadNotifications();
      var state = container.read(notificationsStateProvider);
      expect(state.notifications.map((e) => e.id).toList(), ['ntf_1', 'ntf_2']);
      expect(state.hasMore, isTrue);
      expect(state.unreadCount, 1);

      // Push arrives with same id ntf_1 -> ignored as duplicate, badge stays 1
      notifier.addNotification(
        NotificationItemModel.fromJson({
          'id': 'ntf_1',
          'event': 'VERIFICATION_RECHECK_REQUESTED',
          'title': 'Re-verification needed',
          'body': 'Upload clear Aadhaar.',
          'route': null,
          'readAt': null,
          'createdAt': '2026-12-04T10:00:00Z',
        }),
      );
      expect(container.read(notificationsStateProvider).notifications.length, 2);
      expect(container.read(notificationsStateProvider).unreadCount, 1);

      // System filter includes verification & application notifications
      notifier.setFilter('System');
      expect(
        container.read(notificationsStateProvider).filteredNotifications.length,
        2,
      );

      // Pagination page 2 merges cleanly without duplicating ntf_2
      await notifier.loadMoreNotifications();
      state = container.read(notificationsStateProvider);
      expect(pageCalls, [1, 2]);
      expect(
        state.notifications.map((e) => e.id).toList(),
        ['ntf_1', 'ntf_2', 'ntf_3'],
      );
      expect(state.hasMore, isFalse);
    });

    testWidgets(
      'Inbox distinguishes read/unread, retains read notifications, paginates, and routes informational vs application-rejection vs check-action events',
      (tester) async {
        final readCalls = <String>[];
        final ackCalls = <String>[];
        var verificationCalls = 0;

        final mockClient = _MockHttpClient((req) async {
          final path = req.url.path;
          if (path == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'worker_1', 'name': 'Kavita'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (path == '/api/v1/workers/me/verification') {
            verificationCalls++;
            return http.Response(
              jsonEncode({
                'level': 'IN_PROGRESS',
                'applicationStatus': 'REJECTED',
                'applicationRejection': {
                  'rejectedAt': '2026-12-04T09:00:00Z',
                  'reason': 'Compliance audit rejected application.',
                },
                'requiredChecks': ['IDENTITY', 'ADDRESS'],
                'checks': [
                  {
                    'checkId': 'chk_id_1',
                    'checkType': 'IDENTITY',
                    'status': 'APPROVED',
                    'required': true,
                    'terminal': false,
                    'documents': [],
                  },
                  {
                    'checkId': 'chk_addr_1',
                    'checkType': 'ADDRESS',
                    'status': 'SUBMITTED',
                    'required': true,
                    'terminal': false,
                    'documents': [],
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (path == '/api/v1/notifications') {
            final page = int.parse(req.url.queryParameters['page'] ?? '1');
            final data = page == 1
                ? [
                    {
                      'id': 'ntf_app_rej',
                      'event': 'APPLICATION_REJECTED',
                      'title': 'Application Not Approved',
                      'body': 'Compliance audit rejected application.',
                      'route': {'type': 'application', 'id': 'worker_1'},
                      'readAt': null,
                      'createdAt': '2026-12-04T10:30:00Z',
                    },
                    {
                      'id': 'ntf_submitted',
                      'event': 'DOCUMENTS_SUBMITTED',
                      'title': 'Replacement Submitted',
                      'body': 'Your replacement address proof was submitted.',
                      'route': null,
                      'checkType': 'ADDRESS',
                      'readAt': '2026-12-04T09:00:00Z',
                      'createdAt': '2026-12-04T08:00:00Z',
                    },
                  ]
                : [
                    {
                      'id': 'ntf_old',
                      'event': 'CHECK_APPROVED',
                      'title': 'Identity Approved',
                      'body': 'Aadhaar check approved.',
                      'route': null,
                      'checkType': 'IDENTITY',
                      'readAt': '2026-12-03T10:00:00Z',
                      'createdAt': '2026-12-03T09:00:00Z',
                    },
                  ];
            return http.Response(
              jsonEncode({
                'data': data,
                'meta': {'page': page, 'limit': 20, 'total': 3},
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (path == '/api/v1/notifications/unread-count') {
            return http.Response(jsonEncode({'count': 1, 'unread': 1}), 200);
          }
          if (path.endsWith('/read') && req.method == 'POST') {
            readCalls.add(path);
            return http.Response('{}', 200);
          }
          if (path.endsWith('/ack') && req.method == 'POST') {
            ackCalls.add(path);
            return http.Response('{}', 200);
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
              apiClientProvider.overrideWithValue(
                ApiClient(
                  tokenStorage: _MemTokenStorage(),
                  httpClient: mockClient,
                ),
              ),
            ],
            child: MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: const NotificationInboxScreen(),
            ),
          ),
        );
        await _pumpIo(tester);

        // Unread item has single 'New' badge; both notifications stay visible; pagination button shows
        expect(find.text('New'), findsOneWidget);
        expect(find.text('Application Not Approved'), findsOneWidget);
        expect(find.text('Replacement Submitted'), findsOneWidget);
        expect(find.text('Application Status'), findsOneWidget);
        expect(find.byKey(const Key('loadMoreNotificationsBtn')), findsOneWidget);

        // Load page 2 via button
        await tester.ensureVisible(
          find.byKey(const Key('loadMoreNotificationsBtn')),
        );
        await tester.tap(find.byKey(const Key('loadMoreNotificationsBtn')));
        await _pumpIo(tester);
        expect(find.text('Identity Approved'), findsOneWidget);
        expect(find.byKey(const Key('loadMoreNotificationsBtn')), findsNothing);

        // Tap informational DOCUMENTS_SUBMITTED -> routes to VerificationStatusScreen (NOT upload)
        final subFinder = find.text('Replacement Submitted');
        await tester.ensureVisible(subFinder);
        await tester.tap(subFinder);
        await _pumpIo(tester);

        expect(find.byType(VerificationStatusScreen), findsOneWidget);
        expect(find.byType(ResubmitDocumentScreen), findsNothing);
        expect(verificationCalls, greaterThanOrEqualTo(1));

        // Return to inbox: Replacement Submitted is retained, pop back & tap APPLICATION_REJECTED
        Navigator.of(tester.element(find.byType(VerificationStatusScreen))).pop();
        await _pumpIo(tester);
        await tester.pump(const Duration(milliseconds: 350));

        final appRejFinder = find.text('Application Not Approved');
        await tester.ensureVisible(appRejFinder);
        await tester.tap(appRejFinder);
        await _pumpIo(tester);
        await tester.pump(const Duration(milliseconds: 350));

        expect(readCalls, contains('/api/v1/notifications/ntf_app_rej/read'));
        expect(ackCalls, contains('/api/v1/notifications/ntf_app_rej/ack'));
        expect(find.byType(VerificationStatusScreen), findsOneWidget);
        expect(
          find.textContaining('Compliance audit rejected application.'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'Terminated tap defers until Navigator mounts, dedupes double taps, and foreground push refreshes verification state',
      (tester) async {
        clearPendingNotificationTapForTesting();

        var verificationPollCount = 0;
        var fgPushDelivered = false;
        final mockClient = _MockHttpClient((req) async {
          final path = req.url.path;
          if (path == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'worker_1', 'name': 'Raju'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (path == '/api/v1/workers/me/verification') {
            verificationPollCount++;
            return http.Response(
              jsonEncode({
                'level': 'IN_PROGRESS',
                'applicationStatus': 'ACTIVE',
                'requiredChecks': ['IDENTITY', 'POLICE_VERIFICATION'],
                'checks': [
                  {
                    'checkId': 'chk_id_1',
                    'checkType': 'IDENTITY',
                    'status': 'APPROVED',
                    'required': true,
                    'terminal': false,
                    'documents': [],
                  },
                  {
                    'checkId': 'chk_pvc_1',
                    'checkType': 'POLICE_VERIFICATION',
                    'status': 'IN_REVIEW',
                    'required': true,
                    'isRecheckRequested': true,
                    'recheckRequestedAt': '2026-12-04T07:00:00Z',
                    'remarks': 'Upload latest police clearance certificate.',
                    'terminal': false,
                    'documents': [],
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (path == '/api/v1/notifications') {
            final data = fgPushDelivered
                ? [
                    {
                      'id': 'ntf_fg_1',
                      'event': 'VERIFICATION_RECHECK_REQUESTED',
                      'title': 'Document Re-verification Required',
                      'body': 'Police check needs updated copy.',
                      'route': {'type': 'check', 'id': 'chk_pvc_1'},
                      'checkType': 'POLICE_VERIFICATION',
                      'remarks': 'Upload latest police clearance certificate.',
                      'readAt': null,
                      'createdAt': DateTime.now().toIso8601String(),
                    },
                  ]
                : <Map<String, dynamic>>[];
            return http.Response(
              jsonEncode({
                'data': data,
                'meta': {'page': 1, 'limit': 20, 'total': data.length},
              }),
              200,
            );
          }
          if (path == '/api/v1/notifications/unread-count') {
            return http.Response(jsonEncode({'count': 0, 'unread': 0}), 200);
          }
          return http.Response('{}', 200);
        });

        // Simulate terminated-app tap arriving BEFORE AppRouter.navigatorKey mounts
        await handleNotificationPayloadTapAsync({
          'event': 'VERIFICATION_RECHECK_REQUESTED',
          'route': {'type': 'check', 'id': 'chk_pvc_1'},
        });
        expect(pendingNotificationTapPayloadForTesting, isNotNull);

        late ProviderContainer containerRef;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
              apiClientProvider.overrideWithValue(
                ApiClient(
                  tokenStorage: _MemTokenStorage(),
                  httpClient: mockClient,
                ),
              ),
            ],
            child: MaterialApp(
              navigatorKey: AppRouter.navigatorKey,
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: Consumer(
                builder: (context, ref, _) {
                  containerRef = ProviderScope.containerOf(context);
                  return const Scaffold(body: Text('HOME_ROOT'));
                },
              ),
            ),
          ),
        );
        await _pumpIo(tester);

        unawaited(consumePendingNotificationTap());
        await _pumpIo(tester);
        await tester.pump(const Duration(milliseconds: 350));

        expect(pendingNotificationTapPayloadForTesting, isNull);
        expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
        expect(
          find.text('Upload latest police clearance certificate.'),
          findsOneWidget,
        );

        // Duplicate tap within 2s (without notificationId) is deduped cleanly
        unawaited(
          handleNotificationPayloadTapAsync({
            'event': 'VERIFICATION_RECHECK_REQUESTED',
            'route': {'type': 'check', 'id': 'chk_pvc_1'},
          }),
        );
        await _pumpIo(tester);
        expect(find.byType(ResubmitDocumentScreen), findsOneWidget);

        // Foreground FCM push adds notification and triggers silent verification refresh
        final beforeCount = verificationPollCount;
        fgPushDelivered = true;
        containerRef
            .read(fcmServiceProvider)
            .handleForegroundMessageFromPush(
              const RemoteMessage(
                messageId: 'fg_push_1',
                data: {
                  'notificationId': 'ntf_fg_1',
                  'event': 'VERIFICATION_RECHECK_REQUESTED',
                  'title': 'Document Re-verification Required',
                  'body': 'Police check needs updated copy.',
                  'checkType': 'POLICE_VERIFICATION',
                  'remarks': 'Upload latest police clearance certificate.',
                },
              ),
              refreshBackend: true,
            );
        await _pumpIo(tester);

        expect(
          containerRef
              .read(notificationsStateProvider)
              .notifications
              .any((n) => n.id == 'ntf_fg_1'),
          isTrue,
        );
        expect(verificationPollCount, greaterThan(beforeCount));
      },
    );
  });
}
