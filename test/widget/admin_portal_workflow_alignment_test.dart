import 'dart:convert';
import 'dart:io';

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
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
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
  final dir = Directory.systemTemp.createTempSync('admin_align_');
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

  group('Admin Portal Verification Workflow Alignment', () {
    test('CheckViewModel parses Swagger CheckView fields and prioritizes custom remarks', () {
      final status = VerificationStatusModel.fromJson({
        'level': 'IN_PROGRESS',
        'applicationStatus': 'ACTION_REQUIRED',
        'applicationReference': 'SEVA00000042',
        'applicationRejection': {
          'rejectedAt': '2026-12-03T12:00:00Z',
          'reason': 'Compliance rejection note',
        },
        'requiredChecks': ['IDENTITY', 'ADDRESS'],
        'checks': [
          {
            'checkId': 'chk_addr_1',
            'checkType': 'ADDRESS',
            'status': 'IN_REVIEW',
            'required': true,
            'isRecheckRequested': true,
            'recheckRequestedAt': '2026-12-03T10:15:00Z',
            'rejectionCode': null,
            'rejectionMessage': null,
            'remarks': 'Please upload a clearer utility bill.',
            'terminal': false,
            'documents': [],
          },
          {
            'checkId': 'chk_id_1',
            'checkType': 'IDENTITY',
            'status': 'REJECTED',
            'required': true,
            'isRecheckRequested': false,
            'recheckRequestedAt': null,
            'rejectionCode': 'BLURRY_IMAGE',
            'rejectionMessage': 'Standard image blurry message',
            'remarks': 'Back side Aadhaar photo is out of focus.',
            'terminal': false,
            'documents': [],
          },
        ],
      });

      expect(status.applicationRejection?.reason, 'Compliance rejection note');
      final addr = status.getCheck('ADDRESS')!;
      expect(addr.id, 'chk_addr_1');
      expect(addr.isRecheckRequestedFlag, isTrue);
      expect(addr.isExplicitRecheckInReview, isTrue);
      expect(addr.requiresWorkerReverification, isTrue);
      expect(addr.formattedRecheckDate, isNotNull);

      final idCheck = status.getCheck('IDENTITY')!;
      expect(idCheck.effectiveRemark, 'Back side Aadhaar photo is out of focus.');
      expect(CheckViewModel.formatRejectionCode(idCheck.rejectionCode), 'Blurry Image');
      expect(CheckViewModel.formatRejectionCode('DOCUMENT_EXPIRED'), 'Document Expired');
      expect(
        CheckViewModel.formatRejectionCode('CRIMINAL_RECORD_DISQUALIFIED'),
        'Criminal Record Disqualified',
      );
    });

    testWidgets(
      'Rejection notification displays document, category and remarks and routes to exact check',
      (tester) async {
        final item = NotificationItemModel.fromJson({
          'id': 'ntf_rej_1',
          'event': 'VERIFICATION_CHECK_REJECTED',
          'title': null,
          'body': null,
          'route': {'type': 'check', 'id': 'chk_id_1'},
          'checkType': 'IDENTITY',
          'rejectionCode': 'BLURRY_IMAGE',
          'remarks': 'Text on front Aadhaar is unreadable.',
          'readAt': null,
          'createdAt': DateTime.now().toIso8601String(),
        });

        expect(item.title, 'Document Correction Required');
        expect(item.rejectionCode, 'BLURRY_IMAGE');
        expect(item.body, contains('Aadhaar Identity Card'));
        expect(item.body, contains('Text on front Aadhaar is unreadable.'));

        final mockClient = _MockHttpClient((req) async {
          final path = req.url.path;
          if (path == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'worker_1', 'name': 'Ramesh'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (path == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({
                'level': 'IN_PROGRESS',
                'applicationStatus': 'ACTION_REQUIRED',
                'requiredChecks': ['IDENTITY', 'ADDRESS'],
                'checks': [
                  {
                    'checkId': 'chk_id_1',
                    'checkType': 'IDENTITY',
                    'status': 'REJECTED',
                    'required': true,
                    'rejectionCode': 'BLURRY_IMAGE',
                    'remarks': 'Text on front Aadhaar is unreadable.',
                    'terminal': false,
                    'documents': [],
                  },
                  {
                    'checkId': 'chk_addr_1',
                    'checkType': 'ADDRESS',
                    'status': 'APPROVED',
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
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 'ntf_rej_1',
                    'event': 'VERIFICATION_CHECK_REJECTED',
                    'title': 'Identity Proof Needs Correction',
                    'body': 'Text on front Aadhaar is unreadable.',
                    'route': {'type': 'check', 'id': 'chk_id_1'},
                    'checkType': 'IDENTITY',
                    'rejectionCode': 'BLURRY_IMAGE',
                    'remarks': 'Text on front Aadhaar is unreadable.',
                    'readAt': null,
                    'createdAt': DateTime.now().toIso8601String(),
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (path == '/api/v1/notifications/unread-count') {
            return http.Response(jsonEncode({'count': 1}), 200);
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

        await _pumpWithRealIo(tester);

        expect(find.text('Identity Proof Needs Correction'), findsOneWidget);
        expect(find.text('Aadhaar Identity Card'), findsOneWidget);
        expect(find.text('Reason: Blurry Image'), findsOneWidget);

        await tester.tap(find.text('Identity Proof Needs Correction'));
        await _pumpWithRealIo(tester);

        expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
        expect(find.text('Blurry Image'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ResubmitDocumentScreen),
            matching: find.text('Text on front Aadhaar is unreadable.'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'One rejected check leaves approved checks intact and supports repeated reject -> resubmit -> submit without duplicates',
      (tester) async {
        final mockPicker = _MockImagePicker();
        final originalPicker = ImagePickerPlatform.instance;
        ImagePickerPlatform.instance = mockPicker;
        final img1 = _createValidPng('addr_v1.png');
        final img2 = _createValidPng('addr_v2.png');

        var uploadLinkRequests = 0;
        var confirmRequests = 0;
        var submitRequests = 0;
        Map<String, dynamic> addressCheckState = {
          'checkId': 'chk_addr_1',
          'checkType': 'ADDRESS',
          'status': 'REJECTED',
          'required': true,
          'rejectionCode': 'INCOMPLETE_DOCUMENT',
          'remarks': 'Front page missing address section.',
          'terminal': false,
          'documents': [
            {
              'id': 'doc_addr_0',
              'status': 'REJECTED',
              'fileName': 'old_bill.png',
              'createdAt': '2026-12-01T10:00:00Z',
            },
          ],
        };

        final mockClient = _MockHttpClient((req) async {
          final path = req.url.path;
          if (path == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'worker_1', 'name': 'Sita'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (path == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({
                'level': 'IN_PROGRESS',
                'applicationStatus': 'ACTION_REQUIRED',
                'requiredChecks': ['IDENTITY', 'ADDRESS'],
                'checks': [
                  {
                    'checkId': 'chk_id_1',
                    'checkType': 'IDENTITY',
                    'status': 'APPROVED',
                    'required': true,
                    'terminal': false,
                    'documents': [
                      {
                        'id': 'doc_id_ok',
                        'status': 'APPROVED',
                        'fileName': 'aadhaar_ok.pdf',
                        'createdAt': '2026-12-01T09:00:00Z',
                      },
                    ],
                  },
                  addressCheckState,
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (path == '/api/v1/workers/me/verification/checks/ADDRESS/documents' &&
              req.method == 'POST') {
            uploadLinkRequests++;
            final docId = 'doc_addr_$uploadLinkRequests';
            return http.Response(
              jsonEncode({
                'documentId': docId,
                'upload': {
                  'url': 'https://storage.example.com/upload/$docId',
                  'method': 'PUT',
                  'contentType': 'image/png',
                },
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.url.host == 'storage.example.com') {
            return http.Response('', 200);
          }
          if (path.endsWith('/confirm') && req.method == 'POST') {
            confirmRequests++;
            return http.Response(jsonEncode({'confirmed': true}), 200);
          }
          if (path == '/api/v1/workers/me/verification/checks/ADDRESS/submit' &&
              req.method == 'POST') {
            submitRequests++;
            addressCheckState = {
              'checkId': 'chk_addr_1',
              'checkType': 'ADDRESS',
              'status': 'SUBMITTED',
              'required': true,
              'rejectionCode': null,
              'remarks': null,
              'terminal': false,
              'documents': [
                {
                  'id': 'doc_addr_$uploadLinkRequests',
                  'status': 'SUBMITTED',
                  'fileName': 'addr_v$submitRequests.png',
                  'createdAt': '2026-12-03T11:00:00Z',
                },
              ],
            };
            return http.Response(jsonEncode({'submitted': true}), 200);
          }
          return http.Response('{}', 200);
        });

        try {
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
              child: const MaterialApp(
                home: DocumentsVerificationScreen(),
              ),
            ),
          );

          await _pumpWithRealIo(tester);

          // Only ADDRESS should offer Re-upload; IDENTITY stays Verified with 1 Re-upload button total
          expect(find.text('Reason: Incomplete Document'), findsOneWidget);
          expect(find.text('Category: Incomplete Document'), findsOneWidget);
          expect(find.text('Re-upload Document'), findsOneWidget);
          expect(find.text('Verified'), findsWidgets);

          // First correction cycle
          mockPicker.returnPath = img1.path;
          final reuploadBtn = find.text('Re-upload Document');
          await tester.ensureVisible(reuploadBtn);
          await tester.tap(reuploadBtn);
          await _pumpWithRealIo(tester);

          expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
          expect(find.text('Incomplete Document'), findsOneWidget);

          final galleryBtn1 = find.text('Or choose from photo gallery');
          await tester.ensureVisible(galleryBtn1);
          await tester.tap(galleryBtn1);
          await _pumpWithRealIo(tester);
          final submitBtn1 = find.text('Upload & Resubmit');
          await tester.ensureVisible(submitBtn1);
          await tester.tap(submitBtn1);
          await _pumpWithRealIo(tester);

          expect(uploadLinkRequests, 1);
          expect(confirmRequests, 1);
          expect(submitRequests, 1);

          // Admin claims & rejects a second time with a different category
          addressCheckState = {
            'checkId': 'chk_addr_1',
            'checkType': 'ADDRESS',
            'status': 'REJECTED',
            'required': true,
            'rejectionCode': 'NAME_MISMATCH',
            'remarks': 'Bill holder name does not match worker profile.',
            'terminal': false,
            'documents': [
              {
                'id': 'doc_addr_1',
                'status': 'REJECTED',
                'fileName': 'addr_v1.png',
                'createdAt': '2026-12-03T11:00:00Z',
              },
            ],
          };

          // Unmount cleanly and start cycle 2 from DocumentsVerificationScreen
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          mockPicker.returnPath = img2.path;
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
              child: const MaterialApp(
                home: DocumentsVerificationScreen(),
              ),
            ),
          );
          await _pumpWithRealIo(tester);

          expect(find.text('Reason: Name Mismatch'), findsOneWidget);
          final reuploadBtn2 = find.text('Re-upload Document');
          await tester.ensureVisible(reuploadBtn2);
          await tester.tap(reuploadBtn2);
          await _pumpWithRealIo(tester);

          expect(find.text('Name Mismatch'), findsOneWidget);
          final galleryBtn2 = find.text('Or choose from photo gallery');
          await tester.ensureVisible(galleryBtn2);
          await tester.tap(galleryBtn2);
          await _pumpWithRealIo(tester);
          final submitBtn2 = find.text('Upload & Resubmit');
          await tester.ensureVisible(submitBtn2);
          await tester.tap(submitBtn2);
          await _pumpWithRealIo(tester);

          expect(uploadLinkRequests, 2);
          expect(confirmRequests, 2);
          expect(submitRequests, 2);
        } finally {
          ImagePickerPlatform.instance = originalPicker;
          if (img1.existsSync()) img1.deleteSync();
          if (img2.existsSync()) img2.deleteSync();
        }
      },
    );

    testWidgets(
      'VERIFIED waits for Operations activation while ACTIVE with explicit recheck highlights Step 1 without blocking Home access',
      (tester) async {
        // 1. VERIFIED (all checks approved) cannot access Home until backend sets ACTIVE
        var guardAppStatus = 'VERIFIED';
        var guardLevel = 'VERIFIED';
        var guardAddressStatus = 'APPROVED';
        var guardIsRecheck = false;

        final mockClient = _MockHttpClient((req) async {
          if (req.url.path == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'worker_1', 'name': 'Anita'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.url.path == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({
                'level': guardLevel,
                'applicationStatus': guardAppStatus,
                'applicationReference': 'SEVA00000055',
                'requiredChecks': ['IDENTITY', 'ADDRESS'],
                'checks': [
                  {
                    'checkId': 'c1',
                    'checkType': 'IDENTITY',
                    'status': 'APPROVED',
                    'required': true,
                    'terminal': false,
                    'documents': [],
                  },
                  {
                    'checkId': 'c2',
                    'checkType': 'ADDRESS',
                    'status': guardAddressStatus,
                    'required': true,
                    'isRecheckRequested': guardIsRecheck,
                    'recheckRequestedAt':
                        guardIsRecheck ? '2026-12-03T14:00:00Z' : null,
                    'remarks':
                        guardIsRecheck ? 'Upload latest rental agreement.' : null,
                    'terminal': false,
                    'documents': [],
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 200);
        });

        final guardContainer = ProviderContainer(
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
        );
        addTearDown(guardContainer.dispose);
        await tester.runAsync(
          () => guardContainer
              .read(onboardingStateProvider.notifier)
              .loadInitialProgress(),
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: guardContainer,
            child: const MaterialApp(
              home: VerificationRouteGuard(
                child: Scaffold(body: Text('PROTECTED_HOME')),
              ),
            ),
          ),
        );
        await _pumpWithRealIo(tester);

        expect(find.text('PROTECTED_HOME'), findsNothing);
        expect(find.text('Awaiting Operations Activation'), findsOneWidget);

        // 2. Backend Operations activates account (ACTIVE) and later requests ADDRESS recheck
        guardAppStatus = 'ACTIVE';
        guardLevel = 'IN_PROGRESS';
        guardAddressStatus = 'IN_REVIEW';
        guardIsRecheck = true;

        await tester.runAsync(
          () => guardContainer
              .read(onboardingStateProvider.notifier)
              .loadInitialProgress(),
        );
        await _pumpWithRealIo(tester);
        expect(find.text('PROTECTED_HOME'), findsOneWidget);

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
            child: const MaterialApp(
              home: VerificationStatusScreen(),
            ),
          ),
        );

        await _pumpWithRealIo(tester);

        expect(find.byKey(const Key('activeReverificationCallout')), findsOneWidget);
        expect(find.text('Upload latest rental agreement.'), findsOneWidget);
        expect(
          find.text(
            'Action required: post-approval document re-verification requested. Tap to upload.',
          ),
          findsOneWidget,
        );
        expect(find.text('Go to Jobs & Home'), findsOneWidget);
      },
    );
  });
}
