import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/app/verification_route_guard.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/services/fcm_service.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/splash_screen.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/profile_tab_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';

class _MemTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'active_jwt_token';

  @override
  Future<String?> getRefreshToken() async => 'active_refresh_token';

  @override
  Future<String?> getWorkerId() async => 'worker_active_1';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class _MemDraftStorage implements LocalDraftStorage {
  _MemDraftStorage([Map<String, dynamic>? initial])
      : _draft = initial != null ? Map<String, dynamic>.from(initial) : {};

  Map<String, dynamic>? _draft;
  bool firstLaunch = true;

  @override
  Future<void> clearOnboardingDraft() async => _draft = null;

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async =>
      _draft != null ? Map<String, dynamic>.from(_draft!) : null;

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunch;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    _draft = Map<String, dynamic>.from(draft);
  }

  @override
  Future<void> setFirstLaunchCompleted() async {
    firstLaunch = true;
  }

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

class _MockImagePicker extends ImagePickerPlatform {
  String? returnPath;

  @override
  Future<LostDataResponse> getLostData() async => LostDataResponse.empty();

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async =>
      returnPath != null ? XFile(returnPath!) : null;
}

File _createValidPng(String name) {
  final dir = Directory.systemTemp.createTempSync('post_reverify_');
  final file = File('${dir.path}/$name');
  const pngBytes = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
    0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ];
  file.writeAsBytesSync(pngBytes);
  return file;
}

Future<void> _pumpWithRealIo(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Map<String, dynamic> _activeVerificationPayload({
  required String addressStatus,
  String? remarks = 'Electricity bill expired; upload a recent bill.',
  String? recheckAt = '2026-12-03T10:15:00Z',
  bool submittedNewDoc = false,
}) {
  return {
    'level': 'VERIFIED',
    'applicationStatus': 'ACTIVE',
    'applicationReference': 'SEVA20260099',
    'checks': [
      {
        'id': 'chk_id_1',
        'checkType': 'IDENTITY',
        'status': 'APPROVED',
        'required': true,
        'documents': [
          {
            'id': 'doc_aadhaar_v1',
            'status': 'APPROVED',
            'fileName': 'aadhaar_approved.pdf',
            'createdAt': '2026-09-01T10:00:00Z',
          },
        ],
      },
      {
        'id': 'chk_addr_1',
        'checkType': 'ADDRESS',
        'status': addressStatus,
        'required': true,
        'reviewerRemarks': ?remarks,
        'recheckAt': ?recheckAt,
        'documents': submittedNewDoc
            ? [
                {
                  'id': 'doc_addr_v1',
                  'status': 'SUPERSEDED',
                  'fileName': 'old_bill_v1.png',
                  'createdAt': '2026-09-01T10:00:00Z',
                },
                {
                  'id': 'doc_addr_v2',
                  'status': 'UPLOADED',
                  'fileName': 'new_bill_v2.png',
                  'fileUrl': 'https://cdn.sevanest.com/new_bill_v2.png',
                  'contentType': 'image/png',
                  'sizeBytes': 68,
                  'createdAt': '2026-12-03T12:00:00Z',
                },
              ]
            : [
                {
                  'id': 'doc_addr_v1',
                  'status': 'UPLOADED',
                  'fileName': 'old_bill_v1.png',
                  'fileUrl': 'https://cdn.sevanest.com/old_bill_v1.png',
                  'contentType': 'image/png',
                  'sizeBytes': 68,
                  'createdAt': '2026-09-01T10:00:00Z',
                },
              ],
      },
      {
        'id': 'chk_police_1',
        'checkType': 'POLICE_VERIFICATION',
        'status': 'APPROVED',
        'required': true,
        'documents': [],
      },
      {
        'id': 'chk_ec_1',
        'checkType': 'EMERGENCY_CONTACT',
        'status': 'APPROVED',
        'required': true,
        'documents': [],
      },
    ],
  };
}

http.Response _defaultBackgroundResponse(String path) {
  if (path == '/api/v1/workers/me') {
    return http.Response(
      jsonEncode({
        'id': 'worker_active_1',
        'name': 'Anitha',
        'mobile': '9876543210',
        'onboardingStatus': 'SUBMITTED',
        'status': 'ACTIVE',
      }),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
  if (path == '/api/v1/jobs/opportunities' ||
      path == '/api/v1/workers/me/bookings' ||
      path == '/api/v1/workers/me/ratings' ||
      path == '/api/v1/service-categories' ||
      path == '/api/v1/service-areas') {
    return http.Response(
      jsonEncode({'items': [], 'bookings': [], 'categories': [], 'areas': []}),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
  if (path == '/api/v1/workers/me/ratings/summary') {
    return http.Response(
      jsonEncode({'overallScore': 4.9, 'totalReviews': 12}),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
  if (path == '/api/v1/notifications/unread-count') {
    return http.Response(
      jsonEncode({'count': 1}),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
  return http.Response('{}', 404);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Post-Approval Document Re-verification (15 Required Scenarios)', () {
    testWidgets(
      '1-3. ACTIVE worker receives foreground & inbox notification with document name/remarks, marks read, and navigates directly to target ResubmitDocumentScreen',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        String? readNotifId;
        String? ackedNotifId;
        final client = ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: _MockHttpClient((req) async {
            if (req.url.path == '/api/v1/workers/me/verification') {
              return http.Response(
                jsonEncode(_activeVerificationPayload(addressStatus: 'RECHECK_DUE')),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.path == '/api/v1/notifications') {
              return http.Response(
                jsonEncode({
                  'items': [
                    {
                      'id': 'ntf_recheck_addr_1',
                      'event': 'RECHECK_DUE',
                      'title': '',
                      'body': '',
                      'checkType': 'ADDRESS',
                      'remarks': 'Electricity bill expired; upload a recent bill.',
                      'route': {'type': 'verification', 'id': 'chk_addr_1'},
                      'readAt': null,
                      'createdAt': '2026-12-03T10:15:00Z',
                    },
                  ],
                }),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.path == '/api/v1/notifications/ntf_recheck_addr_1/read') {
              readNotifId = 'ntf_recheck_addr_1';
              return http.Response('{}', 200);
            }
            if (req.url.path == '/api/v1/notifications/ntf_recheck_addr_1/ack') {
              ackedNotifId = 'ntf_recheck_addr_1';
              return http.Response('{}', 200);
            }
            return _defaultBackgroundResponse(req.url.path);
          }),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            ],
            child: MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: const NotificationInboxScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(NotificationInboxScreen));
        final container = ProviderScope.containerOf(ctx);

        // 1. Also simulate foreground FCM push for Aadhaar REVERIFICATION_REQUESTED
        container.read(fcmServiceProvider).handleForegroundMessageForTesting(
          const RemoteMessage(
            messageId: 'fcm_recheck_aadhaar',
            data: {
              'notificationId': 'ntf_fcm_aadhaar',
              'event': 'REVERIFICATION_REQUESTED',
              'checkType': 'IDENTITY',
              'remarks': 'Masking unclear on back side',
            },
          ),
        );
        await tester.pump();

        // 2. Notification inbox displays title, document name, and Admin remarks
        expect(find.text('Document Re-verification Required'), findsNWidgets(2));
        expect(
          find.textContaining('Your Residential Address Proof requires re-verification'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Electricity bill expired; upload a recent bill.'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Your Aadhaar Identity Card requires re-verification'),
          findsOneWidget,
        );

        // 3. Tapping inbox notification marks read and opens ResubmitDocumentScreen for ADDRESS
        await tester.tap(
          find.textContaining('Your Residential Address Proof requires re-verification'),
        );
        await tester.pumpAndSettle();

        expect(readNotifId, 'ntf_recheck_addr_1');
        expect(ackedNotifId, 'ntf_recheck_addr_1');
        expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
        expect(find.text('Resubmit Residential Address Proof'), findsOneWidget);
        expect(find.textContaining('old_bill_v1.png'), findsOneWidget);
      },
    );

    testWidgets(
      '3b. Terminated launch pending push notification is consumed after Splash authenticates ACTIVE worker',
      (tester) async {
        clearPendingNotificationTapForTesting();
        final client = ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: _MockHttpClient((req) async {
            if (req.url.path == '/api/v1/workers/me/verification') {
              return http.Response(
                jsonEncode(_activeVerificationPayload(addressStatus: 'RECHECK_DUE')),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return _defaultBackgroundResponse(req.url.path);
          }),
        );

        // Simulate tap arriving while navigatorKey.currentState is still null (terminated launch)
        handleNotificationPayloadTap({
          'notificationId': 'ntf_term_1',
          'event': 'RECHECK_DUE',
          'route': {'type': 'verification', 'id': 'chk_addr_1'},
        });
        expect(pendingNotificationTapPayloadForTesting, isNotNull);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            ],
            child: MaterialApp(
              navigatorKey: AppRouter.navigatorKey,
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: const SplashScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(pendingNotificationTapPayloadForTesting, isNull);
        expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
        expect(find.text('Resubmit Residential Address Proof'), findsOneWidget);
      },
    );

    testWidgets(
      '4-5. Only requested document becomes actionable ("Action Required – Re-verification" + request date); approved checks stay Verified',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final client = ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: _MockHttpClient((req) async {
            if (req.url.path == '/api/v1/workers/me/verification') {
              return http.Response(
                jsonEncode(_activeVerificationPayload(addressStatus: 'RECHECK_DUE')),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return _defaultBackgroundResponse(req.url.path);
          }),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            ],
            child: const MaterialApp(home: DocumentsVerificationScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Action Required (1 Document)'), findsOneWidget);
        expect(find.text('Action Required – Re-verification'), findsOneWidget);
        expect(find.textContaining('Requested: 03 Dec 2026'), findsAtLeastNWidgets(1));
        expect(find.text('Verified'), findsNWidgets(3));
        expect(find.text('Re-upload Document'), findsOneWidget);
      },
    );

    testWidgets(
      '6-8. IN_REVIEW blocks upload with Refresh Status option; RECHECK_DUE after refresh unlocks upload with preserved file',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final origPicker = ImagePickerPlatform.instance;
        final mockPicker = _MockImagePicker();
        final tempImg = _createValidPng('new_bill_v2.png');
        mockPicker.returnPath = tempImg.path;
        ImagePickerPlatform.instance = mockPicker;
        addTearDown(() {
          ImagePickerPlatform.instance = origPicker;
          PaintingBinding.instance.imageCache.clear();
          try {
            if (tempImg.parent.existsSync()) {
              tempImg.parent.deleteSync(recursive: true);
            }
          } catch (_) {}
        });

        String backendStatus = 'IN_REVIEW';
        int uploadRequests = 0;

        final client = ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: _MockHttpClient((req) async {
            if (req.url.path == '/api/v1/workers/me/verification') {
              return http.Response(
                jsonEncode(
                  _activeVerificationPayload(
                    addressStatus: backendStatus,
                    remarks: backendStatus == 'IN_REVIEW' ? null : 'Electricity bill expired; upload a recent bill.',
                    recheckAt: backendStatus == 'IN_REVIEW' ? null : '2026-12-03T10:15:00Z',
                  ),
                ),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.path == '/api/v1/workers/me/verification/checks/ADDRESS/documents') {
              uploadRequests++;
              return http.Response(
                jsonEncode({
                  'documentId': 'doc_addr_v2',
                  'checkType': 'ADDRESS',
                  'upload': {
                    'url': 'https://storage.sevanest.com/signed/v2',
                    'method': 'PUT',
                    'contentType': 'image/png',
                    'maxBytes': 10485760,
                  },
                }),
                201,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.host == 'storage.sevanest.com') {
              return http.Response('', 200);
            }
            if (req.url.path == '/api/v1/workers/me/verification/documents/doc_addr_v2/confirm') {
              return http.Response(
                jsonEncode({'documentId': 'doc_addr_v2', 'status': 'READY'}),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.path == '/api/v1/workers/me/verification/checks/ADDRESS/submit') {
              backendStatus = 'SUBMITTED';
              return http.Response(
                jsonEncode({'checkType': 'ADDRESS', 'status': 'SUBMITTED'}),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return _defaultBackgroundResponse(req.url.path);
          }),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            ],
            child: const MaterialApp(
              home: ResubmitDocumentScreen(
                checkType: 'ADDRESS',
                checkTitle: 'Residential Address Proof',
              ),
            ),
          ),
        );
        await tester.pump();
        final ctx = tester.element(find.byType(ResubmitDocumentScreen));
        await ProviderScope.containerOf(ctx)
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();
        await tester.pumpAndSettle();

        // 6. IN_REVIEW locks upload & disables picker + submit
        expect(find.byKey(const Key('checkNotEditableBanner')), findsOneWidget);
        expect(find.byKey(const Key('refreshCheckStatusButton')), findsOneWidget);
        final submitBtnDisabled = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Upload & Resubmit'),
        );
        expect(submitBtnDisabled.onPressed, isNull);
        expect(uploadRequests, 0);

        // Backend transitions IN_REVIEW -> RECHECK_DUE; worker refreshes
        backendStatus = 'RECHECK_DUE';
        await tester.ensureVisible(find.byKey(const Key('refreshCheckStatusButton')));
        await tester.tap(find.byKey(const Key('refreshCheckStatusButton')));
        await tester.pumpAndSettle();

        // 8. RECHECK_DUE clears lock banner and allows upload
        expect(find.byKey(const Key('checkNotEditableBanner')), findsNothing);
        final submitBtnEnabled = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Upload & Resubmit'),
        );
        expect(submitBtnEnabled.onPressed, isNotNull);

        await tester.ensureVisible(find.text('Or choose from photo gallery'));
        await tester.tap(find.text('Or choose from photo gallery'));
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
        await tester.tap(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(uploadRequests, 1);
        expect(backendStatus, 'SUBMITTED');
      },
    );

    testWidgets(
      '9-13 & 15. Upload/confirm/submit sequence, retry without duplicates, check SUBMITTED, latest doc shown, history preserved & visible after restart',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final origPicker = ImagePickerPlatform.instance;
        final mockPicker = _MockImagePicker();
        final tempImg = _createValidPng('new_bill_v2.png');
        mockPicker.returnPath = tempImg.path;
        ImagePickerPlatform.instance = mockPicker;
        addTearDown(() {
          ImagePickerPlatform.instance = origPicker;
          PaintingBinding.instance.imageCache.clear();
          try {
            if (tempImg.parent.existsSync()) {
              tempImg.parent.deleteSync(recursive: true);
            }
          } catch (_) {}
        });

        int docCreateCalls = 0;
        int putCalls = 0;
        int confirmCalls = 0;
        int submitCalls = 0;
        bool isSubmitted = false;

        final client = ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: _MockHttpClient((req) async {
            if (req.url.path == '/api/v1/workers/me/verification') {
              return http.Response(
                jsonEncode(
                  _activeVerificationPayload(
                    addressStatus: isSubmitted ? 'SUBMITTED' : 'REJECTED',
                    submittedNewDoc: isSubmitted,
                  ),
                ),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.path == '/api/v1/workers/me/verification/checks/ADDRESS/documents') {
              docCreateCalls++;
              return http.Response(
                jsonEncode({
                  'documentId': 'doc_addr_v2',
                  'checkType': 'ADDRESS',
                  'upload': {
                    'url': 'https://storage.sevanest.com/signed/doc_addr_v2',
                    'method': 'PUT',
                    'contentType': 'image/png',
                    'maxBytes': 10485760,
                  },
                }),
                201,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.host == 'storage.sevanest.com') {
              putCalls++;
              return http.Response('', 200);
            }
            if (req.url.path == '/api/v1/workers/me/verification/documents/doc_addr_v2/confirm') {
              confirmCalls++;
              return http.Response(
                jsonEncode({'documentId': 'doc_addr_v2', 'status': 'READY'}),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.path == '/api/v1/workers/me/verification/checks/ADDRESS/submit') {
              submitCalls++;
              if (submitCalls == 1) {
                return http.Response(
                  jsonEncode({'message': 'Temporary DB error'}),
                  500,
                  headers: {'content-type': 'application/json'},
                );
              }
              isSubmitted = true;
              return http.Response(
                jsonEncode({'checkType': 'ADDRESS', 'status': 'SUBMITTED'}),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return _defaultBackgroundResponse(req.url.path);
          }),
        );

        final draftStorage = _MemDraftStorage();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(draftStorage),
            ],
            child: const MaterialApp(
              home: ResubmitDocumentScreen(
                checkType: 'ADDRESS',
                checkTitle: 'Residential Address Proof',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Or choose from photo gallery'));
        await tester.tap(find.text('Or choose from photo gallery'));
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        // 1st attempt fails on submit (504)
        await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
        await tester.tap(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(docCreateCalls, 1);
        expect(putCalls, 1);
        expect(confirmCalls, 1);
        expect(submitCalls, 1);
        expect(find.text('Photo Selected'), findsOneWidget);

        // Retry completes submit without creating duplicate docs
        await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
        await tester.tap(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(docCreateCalls, 1);
        expect(putCalls, 1);
        expect(confirmCalls, 1);
        expect(submitCalls, 2);

        // Simulated app restart (brand new ProviderScope reading live verification + persisted draft)
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('restarted_app_scope'),
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(draftStorage),
            ],
            child: const MaterialApp(home: DocumentsVerificationScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('new_bill_v2.png'), findsOneWidget);
        expect(find.text('old_bill_v1.png'), findsNothing);
        expect(find.byKey(const Key('viewDoc_ADDRESS')), findsOneWidget);

        // Verify history preservation in model (old v1 + active v2)
        final container = ProviderScope.containerOf(
          tester.element(find.byType(DocumentsVerificationScreen)),
        );
        final addrChk = container
            .read(onboardingStateProvider)
            .verificationStatus
            ?.getCheck('ADDRESS');
        expect(addrChk?.status, 'SUBMITTED');
        expect(addrChk?.documents.length, 2);
        expect(addrChk?.documents.first.status, 'SUPERSEDED');
        expect(addrChk?.latestDocument?.id, 'doc_addr_v2');
      },
    );

    testWidgets(
      '14. ACTIVE worker retains full dashboard access (VerificationRouteGuard + Jobs + Profile Verified) during single-check re-verification',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final client = ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: _MockHttpClient((req) async {
            if (req.url.path == '/api/v1/workers/me/verification') {
              return http.Response(
                jsonEncode(_activeVerificationPayload(addressStatus: 'RECHECK_DUE')),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return _defaultBackgroundResponse(req.url.path);
          }),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            ],
            child: MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: const VerificationRouteGuard(
                featureName: 'Job Opportunities',
                child: JobsOpportunityListScreen(),
              ),
            ),
          ),
        );
        await tester.pump();
        await ProviderScope.containerOf(
          tester.element(find.byType(VerificationRouteGuard)),
        ).read(onboardingStateProvider.notifier).loadInitialProgress();
        await tester.pumpAndSettle();

        // Guard grants dashboard access while showing non-blocking re-verification banner
        expect(find.byType(JobsOpportunityListScreen), findsOneWidget);
        expect(find.text('Verification Required'), findsNothing);
        expect(find.byKey(const Key('jobsReverificationBanner')), findsOneWidget);
        expect(find.text('Document Re-verification Required'), findsOneWidget);

        // Profile tab keeps 'Verified' badge and shows non-blocking re-verification alert
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('profile_active_reverify_scope'),
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            ],
            child: MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: const ProfileTabScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Verified'), findsAtLeastNWidgets(1));
        expect(find.byKey(const Key('profileReverificationBanner')), findsOneWidget);
      },
    );

    testWidgets(
      '16. All APPROVED ACTIVE worker shows NO re-verification banner',
      (tester) async {
        final client = ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: _MockHttpClient((req) async {
            if (req.url.path == '/api/v1/workers/me/verification') {
              return http.Response(
                jsonEncode(
                  _activeVerificationPayload(
                    addressStatus: 'APPROVED',
                    remarks: null,
                    recheckAt: null,
                  ),
                ),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return _defaultBackgroundResponse(req.url.path);
          }),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            ],
            child: const MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: JobsOpportunityListScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('jobsReverificationBanner')), findsNothing);
        expect(find.text('Document Re-verification Required'), findsNothing);
      },
    );

    testWidgets(
      '17. Live /recheck contract (ACTIVE + IN_REVIEW + admin remarks) shows dashboard banner, permits upload, and clears banner when SUBMITTED',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final origPicker = ImagePickerPlatform.instance;
        final mockPicker = _MockImagePicker();
        final tempImg = _createValidPng('recheck_live_bill.png');
        mockPicker.returnPath = tempImg.path;
        ImagePickerPlatform.instance = mockPicker;
        addTearDown(() {
          ImagePickerPlatform.instance = origPicker;
          PaintingBinding.instance.imageCache.clear();
          try {
            if (tempImg.parent.existsSync()) {
              tempImg.parent.deleteSync(recursive: true);
            }
          } catch (_) {}
        });

        bool submitted = false;
        final client = ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: _MockHttpClient((req) async {
            if (req.url.path == '/api/v1/workers/me/verification') {
              final payload = _activeVerificationPayload(
                addressStatus: submitted ? 'SUBMITTED' : 'IN_REVIEW',
                remarks: 'Please upload latest electricity bill',
                recheckAt: '2026-12-03',
                submittedNewDoc: submitted,
              );
              payload['level'] = 'IN_PROGRESS';
              return http.Response(
                jsonEncode(payload),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.path ==
                '/api/v1/workers/me/verification/checks/ADDRESS/documents') {
              return http.Response(
                jsonEncode({
                  'documentId': 'doc_addr_v2',
                  'checkType': 'ADDRESS',
                  'upload': {
                    'url': 'https://storage.sevanest.com/signed/v2',
                    'method': 'PUT',
                    'contentType': 'image/png',
                    'maxBytes': 10485760,
                  },
                }),
                201,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.host == 'storage.sevanest.com') {
              return http.Response('', 200);
            }
            if (req.url.path ==
                '/api/v1/workers/me/verification/documents/doc_addr_v2/confirm') {
              return http.Response(
                jsonEncode({'documentId': 'doc_addr_v2', 'status': 'READY'}),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (req.url.path ==
                '/api/v1/workers/me/verification/checks/ADDRESS/submit') {
              submitted = true;
              return http.Response(
                jsonEncode({'checkType': 'ADDRESS', 'status': 'SUBMITTED'}),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return _defaultBackgroundResponse(req.url.path);
          }),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            ],
            child: const MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: JobsOpportunityListScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('jobsReverificationBanner')), findsOneWidget);
        expect(find.text('Document Re-verification Required'), findsOneWidget);
        expect(
          find.textContaining('Your Residential Address Proof requires an updated submission.'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Please upload latest electricity bill'),
          findsOneWidget,
        );

        // Open directly from dashboard banner -> upload -> submit -> banner disappears
        await tester.tap(find.byKey(const Key('jobsReverifyAction_ADDRESS')));
        await tester.pumpAndSettle();

        expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
        expect(find.byKey(const Key('checkNotEditableBanner')), findsNothing);

        await tester.ensureVisible(find.text('Or choose from photo gallery'));
        await tester.tap(find.text('Or choose from photo gallery'));
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Upload & Resubmit'),
        );
        await tester.tap(
          find.widgetWithText(ElevatedButton, 'Upload & Resubmit'),
        );
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(find.byType(JobsOpportunityListScreen), findsOneWidget);
        expect(find.byKey(const Key('jobsReverificationBanner')), findsNothing);
      },
    );

    testWidgets(
      '18. Multiple reopened checks show count and per-document quick action buttons on Home Dashboard',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final client = ApiClient(
          tokenStorage: _MemTokenStorage(),
          httpClient: _MockHttpClient((req) async {
            if (req.url.path == '/api/v1/workers/me/verification') {
              final payload = _activeVerificationPayload(addressStatus: 'RECHECK_DUE');
              (payload['checks'] as List)[0]['status'] = 'IN_REVIEW';
              (payload['checks'] as List)[0]['reviewerRemarks'] =
                  'Re-verify masked Aadhaar';
              return http.Response(
                jsonEncode(payload),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return _defaultBackgroundResponse(req.url.path);
          }),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(client),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            ],
            child: const MaterialApp(
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: JobsOpportunityListScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('2 Documents'), findsOneWidget);
        expect(find.text('2 documents require an updated submission.'), findsOneWidget);
        expect(find.byKey(const Key('jobsReverifyAction_IDENTITY')), findsOneWidget);
        expect(find.byKey(const Key('jobsReverifyAction_ADDRESS')), findsOneWidget);
      },
    );
  });
}
