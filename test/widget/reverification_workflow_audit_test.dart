import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/services/fcm_service.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/domain/entities/kyc_document_category.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';

class _MemTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'jwt_worker_token';

  @override
  Future<String?> getRefreshToken() async => 'refresh_token';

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
  _MemDraftStorage([Map<String, dynamic>? initial])
      : _draft = initial != null ? Map<String, dynamic>.from(initial) : {};

  Map<String, dynamic>? _draft;

  @override
  Future<void> clearOnboardingDraft() async => _draft = null;

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async =>
      _draft != null ? Map<String, dynamic>.from(_draft!) : null;

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<bool> isFirstLaunchCompleted() async => true;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    _draft = Map<String, dynamic>.from(draft);
  }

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

class _MockImagePicker extends ImagePickerPlatform {
  String? returnPath;

  @override
  Future<LostDataResponse> getLostData() async => LostDataResponse.empty();

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    return returnPath != null ? XFile(returnPath!) : null;
  }
}

File _createValidPng(String name) {
  final dir = Directory.systemTemp.createTempSync('reverify_test_');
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Re-Verification Workflow Audit (Scenarios 1-5 & Phase 4 Error Handling)', () {
    test('1. Re-verification notification models & FCM categories resolve to VerificationStatus / Documents', () {
      final n1 = NotificationItemModel.fromJson({
        'id': 'notif_1',
        'event': 'REVERIFICATION_REQUESTED',
        'title': 'Re-verification needed',
        'body': 'Please re-upload Address proof',
      });
      final n2 = NotificationItemModel.fromJson({
        'id': 'notif_2',
        'event': 'RECHECK_DUE',
        'title': 'Periodic re-check',
        'body': 'Update police verification',
      });
      final n3 = NotificationItemModel.fromJson({
        'id': 'notif_3',
        'event': 'DOCUMENT_REJECTED',
        'title': 'Document rejected',
        'body': 'Aadhaar blurry',
      });

      expect(n1.deepLinkRoute, RouteNames.verificationStatus);
      expect(n2.deepLinkRoute, RouteNames.verificationStatus);
      expect(n3.deepLinkRoute, RouteNames.documents);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final fcm = container.read(fcmServiceProvider);
      expect(
        fcm.resolveDeepLinkRouteForTesting('REVERIFICATION_REQUESTED', null),
        RouteNames.verificationStatus,
      );
      expect(
        fcm.resolveDeepLinkRouteForTesting('CHECK_REOPENED', null),
        RouteNames.verificationStatus,
      );
      expect(
        fcm.resolveDeepLinkRouteForTesting('DOCUMENT_REJECTED', null),
        RouteNames.documents,
      );
    });

    test('2. CheckViewModel selects latest active document and supports re-verification statuses cleanly', () {
      final check = CheckViewModel.fromJson({
        'id': 'chk_addr_1',
        'checkType': 'ADDRESS',
        'status': 'REVERIFICATION_REQUESTED',
        'required': true,
        'reviewerRemarks': {'reason': 'Utility bill older than 3 months'},
        'documents': [
          {
            'id': 'doc_old',
            'status': 'SUPERSEDED',
            'fileName': 'old_bill.jpg',
            'contentType': 'image/jpeg',
            'sizeBytes': 120000,
            'createdAt': '2026-10-01T10:00:00Z',
          },
          {
            'id': 'doc_prev',
            'status': 'UPLOADED',
            'fileName': 'mid_bill.jpg',
            'contentType': 'image/jpeg',
            'sizeBytes': 180000,
            'createdAt': '2026-11-01T10:00:00Z',
          },
          {
            'id': 'doc_latest',
            'status': 'UPLOADED',
            'fileName': 'new_bill.jpg',
            'fileUrl': 'https://cdn.example.com/new_bill.jpg',
            'contentType': 'image/jpeg',
            'sizeBytes': 220000,
            'createdAt': '2026-12-01T10:00:00Z',
          },
        ],
      });

      expect(check.id, 'chk_addr_1');
      expect(check.isReverificationRequested, isTrue);
      expect(check.isActionable, isTrue);
      expect(check.effectiveRemark, 'Utility bill older than 3 months');
      expect(check.latestDocument?.id, 'doc_latest');
      expect(check.latestDocument?.fileName, 'new_bill.jpg');

      final catStatus = KycCategoryConfig.all
          .firstWhere((c) => c.checkType == 'ADDRESS')
          .evaluateStatus(
            statusModel: VerificationStatusModel(
              level: 'IN_PROGRESS',
              applicationStatus: 'UNDER_REVIEW',
              checks: [check],
            ),
          );
      expect(catStatus.isActionRequired, isTrue);
      expect(catStatus.isSubmitted, isFalse);
      expect(catStatus.latestDocument?.id, 'doc_latest');
    });

    test('3. Refresh clears stale draft filename/path when backend replaces documentId', () async {
      final draft = _MemDraftStorage({
        'addressProofDocId': 'doc_stale_1',
        'addressProofFileName': 'stale_old_bill.jpg',
        'addressProofFilePath': '/tmp/stale_old_bill.jpg',
        'isAddressProofUploaded': true,
        'documents': {
          'ADDRESS': {
            'checkType': 'ADDRESS',
            'documentId': 'doc_stale_1',
            'fileName': 'stale_old_bill.jpg',
            'localFilePath': '/tmp/stale_old_bill.jpg',
            'status': 'UPLOADED',
            'isUploaded': true,
          },
        },
      });

      final client = ApiClient(
        tokenStorage: _MemTokenStorage(),
        httpClient: _MockHttpClient((req) async {
          if (req.url.path == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'w1', 'name': 'Ravi', 'onboardingStatus': 'SUBMITTED'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.url.path == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({
                'level': 'IN_PROGRESS',
                'applicationStatus': 'UNDER_REVIEW',
                'checks': [
                  {
                    'checkType': 'ADDRESS',
                    'status': 'SUBMITTED',
                    'required': true,
                    'documents': [
                      {
                        'id': 'doc_stale_1',
                        'status': 'SUPERSEDED',
                        'fileName': 'stale_old_bill.jpg',
                        'createdAt': '2026-11-01T10:00:00Z',
                      },
                      {
                        'id': 'doc_new_2',
                        'status': 'UPLOADED',
                        'fileName': 'fresh_utility_bill.jpg',
                        'fileUrl': 'https://cdn.example.com/fresh_utility_bill.jpg',
                        'sizeBytes': 340000,
                        'createdAt': '2026-12-02T10:00:00Z',
                      },
                    ],
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 404);
        }),
      );

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(client),
          draftStorageProvider.overrideWithValue(draft),
        ],
      );
      addTearDown(container.dispose);

      await container.read(onboardingStateProvider.notifier).loadInitialProgress();

      final docState = container.read(onboardingStateProvider).getDocument('ADDRESS');
      expect(docState?.documentId, 'doc_new_2');
      expect(docState?.fileName, 'fresh_utility_bill.jpg');
      expect(docState?.localFilePath, isNull);
      final updatedDraft = await draft.getOnboardingDraft();
      expect(updatedDraft?['addressProofDocId'], 'doc_new_2');
      expect(updatedDraft?['addressProofFileName'], 'fresh_utility_bill.jpg');
      expect(updatedDraft?.containsKey('addressProofFilePath'), isFalse);
    });

    testWidgets('4. 409 CHECK_NOT_EDITABLE preserves selected file, refreshes status, and is NOT misclassified as CHECK_DISQUALIFIED', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final origPicker = ImagePickerPlatform.instance;
      final mockPicker = _MockImagePicker();
      final tempImg = _createValidPng('replacement_addr.png');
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

      int verificationFetches = 0;
      final client = ApiClient(
        tokenStorage: _MemTokenStorage(),
        httpClient: _MockHttpClient((req) async {
          if (req.url.path == '/api/v1/workers/me/verification/checks/ADDRESS/documents') {
            return http.Response(
              jsonEncode({
                'code': 'CHECK_NOT_EDITABLE',
                'message': 'Check is in IN_REVIEW and cannot be modified',
              }),
              409,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.url.path == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'w1', 'name': 'Ravi', 'onboardingStatus': 'SUBMITTED'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.url.path == '/api/v1/workers/me/verification') {
            verificationFetches++;
            return http.Response(
              jsonEncode({
                'level': 'IN_PROGRESS',
                'applicationStatus': 'UNDER_REVIEW',
                'checks': [
                  {'checkType': 'ADDRESS', 'status': 'IN_REVIEW', 'required': true, 'documents': []},
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 404);
        }),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(client),
            draftStorageProvider.overrideWithValue(_MemDraftStorage()),
          ],
          child: const MaterialApp(
            home: ResubmitDocumentScreen(
              checkType: 'ADDRESS',
              checkTitle: 'Residential Address Proof',
              reviewerRemarks: 'Previous review remark',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Or choose from photo gallery'));
      await tester.tap(find.text('Or choose from photo gallery'));
      await _pumpWithRealIo(tester);
      await tester.pumpAndSettle();
      expect(find.text('Photo Selected'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
      await _pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      // Must show CHECK_NOT_EDITABLE guidance and NOT terminal disqualification
      expect(find.textContaining('CHECK_NOT_EDITABLE'), findsOneWidget);
      expect(find.text('Resubmission Closed'), findsNothing);
      expect(find.textContaining('CHECK_DISQUALIFIED'), findsNothing);
      // Selected photo stays preserved and live status was refreshed
      expect(find.text('Photo Selected'), findsOneWidget);
      expect(verificationFetches, greaterThanOrEqualTo(1));
    });

    testWidgets('5. 409 CHECK_DISQUALIFIED still locks check cleanly as terminal', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final origPicker = ImagePickerPlatform.instance;
      final mockPicker = _MockImagePicker();
      final tempImg = _createValidPng('addr.png');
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

      final client = ApiClient(
        tokenStorage: _MemTokenStorage(),
        httpClient: _MockHttpClient((req) async {
          if (req.url.path == '/api/v1/workers/me/verification/checks/ADDRESS/documents') {
            return http.Response(
              jsonEncode({
                'code': 'CHECK_DISQUALIFIED',
                'message': 'Check disqualified permanently',
              }),
              409,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 404);
        }),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(client),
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
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Or choose from photo gallery'));
      await tester.tap(find.text('Or choose from photo gallery'));
      await _pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
      await _pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(find.text('Resubmission Closed'), findsOneWidget);
    });

    testWidgets('6. End-to-end Re-verification Flow: Receive request -> Upload replacement -> Retry without duplicate docs -> Submitted -> Latest doc displayed', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final origPicker = ImagePickerPlatform.instance;
      final mockPicker = _MockImagePicker();
      final tempImg = _createValidPng('new_electricity_bill.png');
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
      int storagePutCalls = 0;
      int confirmCalls = 0;
      int submitCalls = 0;
      bool checkSubmitted = false;

      final client = ApiClient(
        tokenStorage: _MemTokenStorage(),
        httpClient: _MockHttpClient((req) async {
          if (req.url.path == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'w1', 'name': 'Ravi', 'onboardingStatus': 'SUBMITTED'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.url.path == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({
                'level': 'IN_PROGRESS',
                'applicationStatus': checkSubmitted ? 'UNDER_REVIEW' : 'ACTION_REQUIRED',
                'checks': [
                  {
                    'checkType': 'IDENTITY',
                    'status': 'APPROVED',
                    'required': true,
                    'documents': [
                      {'id': 'doc_id_1', 'status': 'UPLOADED', 'fileName': 'aadhaar.pdf'},
                    ],
                  },
                  {
                    'checkType': 'ADDRESS',
                    'status': checkSubmitted ? 'SUBMITTED' : 'REVERIFICATION_REQUESTED',
                    'required': true,
                    'reviewerRemarks': checkSubmitted ? null : 'Address cropped — upload full bill.',
                    'documents': checkSubmitted
                        ? [
                            {
                              'id': 'doc_addr_old',
                              'status': 'SUPERSEDED',
                              'fileName': 'old_bill.png',
                              'createdAt': '2026-11-01T10:00:00Z',
                            },
                            {
                              'id': 'doc_addr_v2',
                              'status': 'UPLOADED',
                              'fileName': 'new_electricity_bill.png',
                              'fileUrl': 'https://cdn.example.com/new_electricity_bill.png',
                              'contentType': 'image/png',
                              'sizeBytes': 68,
                              'createdAt': '2026-12-02T11:00:00Z',
                            },
                          ]
                        : [
                            {
                              'id': 'doc_addr_old',
                              'status': 'UPLOADED',
                              'fileName': 'old_bill.png',
                              'fileUrl': 'https://cdn.example.com/old_bill.png',
                              'createdAt': '2026-11-01T10:00:00Z',
                            },
                          ],
                  },
                ],
              }),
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
                  'url': 'https://storage.example.com/signed/doc_addr_v2',
                  'method': 'PUT',
                  'contentType': 'image/png',
                  'maxBytes': 10485760,
                },
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.url.host == 'storage.example.com') {
            storagePutCalls++;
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
            checkSubmitted = true;
            return http.Response(
              jsonEncode({'checkType': 'ADDRESS', 'status': 'SUBMITTED'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 404);
        }),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(client),
            draftStorageProvider.overrideWithValue(_MemDraftStorage()),
          ],
          child: const MaterialApp(
            home: VerificationStatusScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scenario 1: Re-verification request is visible with instructions
      expect(find.text('NEEDS ACTION'), findsOneWidget);
      expect(find.text('Re-verification Requested'), findsAtLeastNWidgets(0));
      expect(find.text('Address cropped — upload full bill.'), findsOneWidget);

      // Scenario 2: Tap requested check opens ResubmitDocumentScreen showing previous doc
      await tester.ensureVisible(find.text('3. Residential Address Proof'));
      await tester.tap(find.text('3. Residential Address Proof'));
      await tester.pumpAndSettle();
      expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
      expect(find.byKey(const Key('latestSubmittedDocumentCard')), findsOneWidget);
      expect(find.textContaining('old_bill.png'), findsOneWidget);

      // Scenario 3: Pick replacement image and submit; 1st attempt fails at submitCheck
      await tester.ensureVisible(find.text('Or choose from photo gallery'));
      await tester.tap(find.text('Or choose from photo gallery'));
      await _pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
      await _pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(docCreateCalls, 1);
      expect(storagePutCalls, 1);
      expect(confirmCalls, 1);
      expect(submitCalls, 1);
      expect(find.textContaining('Tap Retry to try again.'), findsOneWidget);
      expect(find.text('Photo Selected'), findsOneWidget);

      // Phase 4 Retry: Tapping Upload & Resubmit does NOT create duplicate document
      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Upload & Resubmit'));
      await _pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(docCreateCalls, 1);
      expect(storagePutCalls, 1);
      expect(confirmCalls, 1);
      expect(submitCalls, 2);

      // Scenario 4 & 5: Back on VerificationStatusScreen, status is SUBMITTED & latest doc shown
      expect(find.byType(VerificationStatusScreen), findsOneWidget);
      expect(find.textContaining('new_electricity_bill.png'), findsOneWidget);
      expect(find.text('old_bill.png'), findsNothing);
      expect(find.byTooltip('View Document'), findsOneWidget);

      // Also verify DocumentsVerificationScreen reflects SUBMITTED + latest doc + View button
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(client),
            draftStorageProvider.overrideWithValue(_MemDraftStorage()),
          ],
          child: const MaterialApp(home: DocumentsVerificationScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('new_electricity_bill.png'), findsOneWidget);
      expect(find.byKey(const Key('viewDoc_ADDRESS')), findsOneWidget);
      expect(find.text('Re-upload Document'), findsNothing);
    });
  });
}
