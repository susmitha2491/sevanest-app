import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

Future<void> _pumpWithRealIo(WidgetTester tester, {int steps = 35}) async {
  for (int i = 0; i < steps; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump(const Duration(milliseconds: 25));
  }
}

class _MemTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'test_jwt_token';

  @override
  Future<String?> getRefreshToken() async => 'test_refresh_token';

  @override
  Future<String?> getWorkerId() async => 'worker_test_1';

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
  bool _firstLaunch = true;
  String _lang = 'en';

  @override
  Future<void> clearOnboardingDraft() async => _draft = null;

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async =>
      _draft != null ? Map<String, dynamic>.from(_draft!) : null;

  @override
  Future<String?> getPreferredLanguage() async => _lang;

  @override
  Future<bool> isFirstLaunchCompleted() async => _firstLaunch;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    _draft = Map<String, dynamic>.from(draft);
  }

  @override
  Future<void> setFirstLaunchCompleted() async => _firstLaunch = true;

  @override
  Future<void> setPreferredLanguage(String lang) async => _lang = lang;
}

class _RecordedHttpClient extends http.BaseClient {
  _RecordedHttpClient(this._handler);

  final Future<http.Response> Function(http.BaseRequest req) _handler;
  final List<({String method, Uri url, Map<String, String> headers, String body})>
      requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = request is http.Request
        ? utf8.decode(request.bodyBytes, allowMalformed: true)
        : '';
    requests.add((
      method: request.method,
      url: request.url,
      headers: Map<String, String>.from(request.headers),
      body: body,
    ));
    final resp = await _handler(request);
    return http.StreamedResponse(
      Stream.value(resp.bodyBytes),
      resp.statusCode,
      headers: resp.headers,
    );
  }
}

List<int> _validPdfBytes() => utf8.encode('%PDF-1.4\n1 0 obj\n<<>>\nendobj\n');
List<int> _validJpgBytes() => base64Decode(
    '/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAP//////////////////////////////////////////////////////////////////////////////////////wgALCAABAAEBAREA/8QAFBABAAAAAAAAAAAAAAAAAAAAAP/aAAgBAQABPxA=');
List<int> _validPngBytes() => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=');

Future<Widget> _mountKycScreen(
  WidgetTester tester, {
  required _MemDraftStorage draftStorage,
  required http.Client httpClient,
}) async {
  final tokenStorage = _MemTokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage, httpClient: httpClient);
  final repo = OnboardingRepositoryImpl(
    apiClient: apiClient,
    draftStorage: draftStorage,
  );

  final container = ProviderContainer(
    overrides: [
      tokenStorageProvider.overrideWithValue(tokenStorage),
      draftStorageProvider.overrideWithValue(draftStorage),
      apiClientProvider.overrideWithValue(apiClient),
      onboardingRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);

  await container.read(onboardingStateProvider.notifier).loadInitialProgress();

  return UncontrolledProviderScope(
    key: UniqueKey(),
    container: container,
    child: MaterialApp(
      theme: AppTheme.light,
      routes: {
        RouteNames.kycSuccess: (_) => const Scaffold(
              body: Center(child: Text('KYC_SUCCESS_SCREEN')),
            ),
      },
      home: const KycUploadScreen(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File aadhaarPdfFile;
  late File addressJpgFile;
  late File dlPngFile;
  late File skillPdfFile;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('kyc_step10_test_');
    aadhaarPdfFile = File('${tempDir.path}/aadhaar.pdf')
      ..writeAsBytesSync(_validPdfBytes());
    addressJpgFile = File('${tempDir.path}/address.jpg')
      ..writeAsBytesSync(_validJpgBytes());
    dlPngFile = File('${tempDir.path}/driving_licence.png')
      ..writeAsBytesSync(_validPngBytes());
    skillPdfFile = File('${tempDir.path}/skill_cert.pdf')
      ..writeAsBytesSync(_validPdfBytes());
  });

  tearDown(() {
    imageCache.clear();
    imageCache.clearLiveImages();
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('File validation (MIME, extension, size)', () {
    test('3. Rejects invalid MIME content even when extension looks valid', () {
      final spoofedPdf = DocumentValidationUtils.validateDocumentFile(
        fileName: 'aadhaar.pdf',
        bytes: utf8.encode('This is plain text, not a PDF'),
        pdfOnly: true,
      );
      expect(spoofedPdf.isValid, isFalse);

      final mismatchedJpg = DocumentValidationUtils.validateDocumentFile(
        fileName: 'address.jpg',
        bytes: _validPdfBytes(),
      );
      expect(mismatchedJpg.isValid, isFalse);
    });

    test('4. Rejects unsupported file extensions (.webp, .heic, .txt)', () {
      for (final ext in ['doc.webp', 'photo.heic', 'notes.txt', 'img.bmp']) {
        final res = DocumentValidationUtils.validateDocumentFile(
          fileName: ext,
          bytes: _validJpgBytes(),
        );
        expect(res.isValid, isFalse, reason: '$ext must be rejected');
        expect(res.errorMessage, contains('Unsupported file format'));
      }
    });

    test('5. Enforces 10MB max file size and rejects empty files', () {
      final emptyRes = DocumentValidationUtils.validateDocumentFile(
        fileName: 'empty.pdf',
        bytes: const [],
        pdfOnly: true,
      );
      expect(emptyRes.isValid, isFalse);

      final oversizedBytes = List<int>.filled(10 * 1024 * 1024 + 1, 0x25)
        ..[0] = 0x25
        ..[1] = 0x50
        ..[2] = 0x44
        ..[3] = 0x46;
      final tooLargeRes = DocumentValidationUtils.validateDocumentFile(
        fileName: 'huge.pdf',
        bytes: oversizedBytes,
        pdfOnly: true,
      );
      expect(tooLargeRes.isValid, isFalse);
      expect(tooLargeRes.errorMessage, contains('10MB'));
    });
  });

  group('Step 10 KycUploadScreen end-to-end upload, error, status & guard flows', () {
    testWidgets(
      '1 & 7 & 13. Successful multi-document upload sends LICENSE (not DRIVING_LICENSE), submits checks, and navigates when mandatory docs confirmed',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final uploadedChecks = <String>{};
        final client = _RecordedHttpClient((req) async {
          final p = req.url.path;
          if (req.method == 'GET' && p == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'w1', 'name': 'Raju', 'onboardingStatus': 'SUBMITTED'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.method == 'GET' && p == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({
                'applicationReference': 'SEVA001',
                'applicationStatus': uploadedChecks.contains('IDENTITY') &&
                        uploadedChecks.contains('ADDRESS')
                    ? 'SUBMITTED'
                    : 'DRAFT',
                'level': 'IN_PROGRESS',
                'requiredChecks': ['IDENTITY', 'ADDRESS'],
                'checks': [
                  for (final ct in ['IDENTITY', 'ADDRESS', 'LICENSE', 'SKILL_CERTIFICATE'])
                    {
                      'checkType': ct,
                      'status': uploadedChecks.contains(ct) ? 'SUBMITTED' : 'NOT_SUBMITTED',
                      'required': ct == 'IDENTITY' || ct == 'ADDRESS',
                      'rejectionCode': null,
                      'rejectionMessage': null,
                      'terminal': false,
                      'maskedDocumentNumber': null,
                      'documentExpiresOn': null,
                      'submittedAt': null,
                      'reviewedAt': null,
                      'remarks': null,
                      'recheckAt': null,
                      'documents': uploadedChecks.contains(ct)
                          ? [
                              {
                                'id': 'doc_$ct',
                                'status': 'UPLOADED',
                                'contentType': 'application/pdf',
                                'sizeBytes': 100,
                                'submitted': true,
                                'createdAt': '2026-12-01T00:00:00Z',
                              }
                            ]
                          : [],
                    }
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.method == 'PUT' && p == '/api/v1/workers/me/criminal-declaration') {
            return http.Response(
              jsonEncode({'id': 'w1', 'name': 'Raju'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.method == 'POST' && p.contains('/verification/checks/') && p.endsWith('/documents')) {
            final segments = req.url.pathSegments;
            final checkType = segments[segments.length - 2];
            expect(checkType, isNot('DRIVING_LICENSE'));
            return http.Response(
              jsonEncode({
                'documentId': 'doc_$checkType',
                'checkType': checkType,
                'upload': {
                  'url': 'https://storage.example.com/upload/$checkType',
                  'method': 'PUT',
                  'expiresAt': '2026-12-02T00:00:00Z',
                  'maxBytes': 10485760,
                  'contentType': checkType == 'ADDRESS'
                      ? 'image/jpeg'
                      : (checkType == 'LICENSE' ? 'image/png' : 'application/pdf'),
                },
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.method == 'PUT' && req.url.host == 'storage.example.com') {
            final checkType = req.url.pathSegments.last;
            uploadedChecks.add(checkType);
            expect(req.headers['Authorization'], isNull);
            return http.Response('', 200);
          }
          if (req.method == 'POST' && p.endsWith('/confirm')) {
            return http.Response(
              jsonEncode({'applicationStatus': 'SUBMITTED', 'level': 'IN_PROGRESS', 'requiredChecks': [], 'checks': []}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.method == 'POST' && p.endsWith('/submit')) {
            return http.Response(
              jsonEncode({'applicationStatus': 'SUBMITTED', 'level': 'IN_PROGRESS', 'requiredChecks': [], 'checks': []}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 200, headers: {'content-type': 'application/json'});
        });

        final draftStorage = _MemDraftStorage({
          'aadhaarFilePath': aadhaarPdfFile.path,
          'aadhaarFileName': 'aadhaar.pdf',
          'addressProofPath': addressJpgFile.path,
          'addressProofFileName': 'address.jpg',
          'drivingLicencePath': dlPngFile.path,
          'drivingLicenceFileName': 'driving_licence.png',
          'skillCertPath': skillPdfFile.path,
          'skillCertFileName': 'skill_cert.pdf',
          'criminalConsentAccepted': true,
          'isFirstTimeWorker': true,
        });

        await tester.pumpWidget(
          await _mountKycScreen(
            tester,
            draftStorage: draftStorage,
            httpClient: client,
          ),
        );
        await tester.pumpAndSettle();

        // Locally selected files MUST show Selected Locally, never Uploaded / Submitted
        expect(find.text('Selected Locally'), findsNWidgets(4));
        expect(find.text('Uploaded / Submitted'), findsNothing);

        final submitBtn = find.text('Submit for Verification');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        // Confirm LICENSE endpoint was used (never DRIVING_LICENSE)
        final paths = client.requests.map((r) => '${r.method} ${r.url.path}').toList();
        expect(paths, contains('POST /api/v1/workers/me/verification/checks/IDENTITY/documents'));
        expect(paths, contains('POST /api/v1/workers/me/verification/checks/ADDRESS/documents'));
        expect(paths, contains('POST /api/v1/workers/me/verification/checks/LICENSE/documents'));
        expect(paths, contains('POST /api/v1/workers/me/verification/checks/SKILL_CERTIFICATE/documents'));
        expect(paths.any((p) => p.contains('DRIVING_LICENSE')), isFalse);

        expect(find.text('KYC_SUCCESS_SCREEN'), findsOneWidget);
      },
    );

    testWidgets(
      '2 & 8. HTTP 400 hides raw exception, marks failed check Upload Failed, preserves previously uploaded docs, and allows retry',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        bool failLicense = true;
        final docUploadCounts = <String, int>{};

        final client = _RecordedHttpClient((req) async {
          final p = req.url.path;
          if (req.method == 'GET' && p == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'w1', 'name': 'Raju', 'onboardingStatus': 'SUBMITTED'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.method == 'GET' && p == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({
                'applicationReference': 'SEVA001',
                'applicationStatus': 'DRAFT',
                'level': 'IN_PROGRESS',
                'requiredChecks': ['IDENTITY', 'ADDRESS'],
                'checks': [],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.method == 'POST' && p.contains('/verification/checks/') && p.endsWith('/documents')) {
            final checkType = req.url.pathSegments[req.url.pathSegments.length - 2];
            docUploadCounts[checkType] = (docUploadCounts[checkType] ?? 0) + 1;

            if (checkType == 'LICENSE' && failLicense) {
              return http.Response(
                jsonEncode({'message': 'Invalid request', 'code': 'BAD_REQUEST', 'statusCode': 400}),
                400,
                headers: {'content-type': 'application/json'},
              );
            }
            return http.Response(
              jsonEncode({
                'documentId': 'doc_$checkType',
                'checkType': checkType,
                'upload': {
                  'url': 'https://storage.example.com/upload/$checkType',
                  'method': 'PUT',
                  'expiresAt': '2026-12-02T00:00:00Z',
                  'maxBytes': 10485760,
                  'contentType': 'application/pdf',
                },
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 200, headers: {'content-type': 'application/json'});
        });

        final draftStorage = _MemDraftStorage({
          'aadhaarFilePath': aadhaarPdfFile.path,
          'aadhaarFileName': 'aadhaar.pdf',
          'addressProofPath': addressJpgFile.path,
          'addressProofFileName': 'address.jpg',
          'drivingLicencePath': dlPngFile.path,
          'drivingLicenceFileName': 'driving_licence.png',
          'criminalConsentAccepted': true,
          'isFirstTimeWorker': true,
        });

        await tester.pumpWidget(
          await _mountKycScreen(
            tester,
            draftStorage: draftStorage,
            httpClient: client,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Submit for Verification'));
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        // Must NOT navigate away or expose raw ValidationFailure(...)
        expect(find.text('KYC_SUCCESS_SCREEN'), findsNothing);
        expect(find.textContaining('ValidationFailure'), findsNothing);
        expect(find.textContaining('statusCode: 400'), findsNothing);

        // Clean error message + Upload Failed badge + Retry button shown
        expect(
          find.text('Document upload failed. Please check the file and try again.'),
          findsWidgets,
        );
        expect(find.text('Upload Failed'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        // IDENTITY and ADDRESS already succeeded and stayed Uploaded / Submitted
        expect(find.text('Uploaded / Submitted'), findsAtLeastNWidgets(2));
        expect(docUploadCounts['IDENTITY'], 1);
        expect(docUploadCounts['ADDRESS'], 1);

        // Retry with backend succeeding -> IDENTITY & ADDRESS are NOT re-uploaded
        failLicense = false;
        await tester.tap(find.text('Retry Failed Uploads'));
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(docUploadCounts['IDENTITY'], 1);
        expect(docUploadCounts['ADDRESS'], 1);
        expect(docUploadCounts['LICENSE'], 2);
        expect(find.text('KYC_SUCCESS_SCREEN'), findsOneWidget);
      },
    );

    testWidgets(
      '6 & 9. Network failure shows clean message + prevents duplicate concurrent uploads during in-flight request',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final completer = Completer<http.Response>();
        int identityDocRequests = 0;

        final client = _RecordedHttpClient((req) async {
          final p = req.url.path;
          if (req.method == 'GET' && p == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'w1', 'name': 'Raju', 'onboardingStatus': 'SUBMITTED'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.method == 'POST' && p.endsWith('/IDENTITY/documents')) {
            identityDocRequests++;
            return completer.future;
          }
          return http.Response('{}', 200, headers: {'content-type': 'application/json'});
        });

        final draftStorage = _MemDraftStorage({
          'aadhaarFilePath': aadhaarPdfFile.path,
          'aadhaarFileName': 'aadhaar.pdf',
          'addressProofPath': addressJpgFile.path,
          'addressProofFileName': 'address.jpg',
          'criminalConsentAccepted': true,
          'isFirstTimeWorker': true,
        });

        await tester.pumpWidget(
          await _mountKycScreen(
            tester,
            draftStorage: draftStorage,
            httpClient: client,
          ),
        );
        await tester.pumpAndSettle();

        // Tap Submit twice rapidly while first upload is in-flight
        final submitBtnFinder = find.byType(SnPrimaryButton);
        await tester.tap(submitBtnFinder);
        await _pumpWithRealIo(tester, steps: 6);
        await tester.tap(submitBtnFinder, warnIfMissed: false);
        await tester.pump();

        expect(find.text('Uploading'), findsOneWidget);
        expect(identityDocRequests, 1);

        // Complete with simulated network error (ClientException -> NetworkFailure)
        completer.completeError(http.ClientException('Connection reset'));
        await _pumpWithRealIo(tester);
        await tester.pumpAndSettle();

        expect(find.text('Upload Failed'), findsOneWidget);
        expect(
          find.textContaining('Network error while uploading'),
          findsWidgets,
        );
        expect(find.text('Retry'), findsOneWidget);
      },
    );

    testWidgets(
      '10 & 11 & 12. Distinguishes Verified/Rejected/Not Selected, restores local files on restart, and blocks submit when mandatory docs missing or backend unconfirmed',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final client = _RecordedHttpClient((req) async {
          final p = req.url.path;
          if (req.method == 'GET' && p == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({'id': 'w1', 'name': 'Raju', 'onboardingStatus': 'SUBMITTED'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (req.method == 'GET' && p == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({
                'applicationReference': 'SEVA001',
                'applicationStatus': 'ACTION_REQUIRED',
                'level': 'IN_PROGRESS',
                'requiredChecks': ['IDENTITY', 'ADDRESS'],
                'checks': [
                  {
                    'checkType': 'IDENTITY',
                    'status': 'APPROVED',
                    'required': true,
                    'rejectionCode': null,
                    'rejectionMessage': null,
                    'terminal': false,
                    'maskedDocumentNumber': null,
                    'documentExpiresOn': null,
                    'submittedAt': null,
                    'reviewedAt': null,
                    'remarks': null,
                    'recheckAt': null,
                    'documents': [
                      {
                        'id': 'doc_id_approved',
                        'status': 'UPLOADED',
                        'contentType': 'application/pdf',
                        'sizeBytes': 100,
                        'submitted': true,
                        'createdAt': '2026-12-01T00:00:00Z',
                      }
                    ],
                  },
                  {
                    'checkType': 'ADDRESS',
                    'status': 'REJECTED',
                    'required': true,
                    'rejectionCode': 'BLURRY_IMAGE',
                    'rejectionMessage': 'Address proof image is blurry.',
                    'terminal': false,
                    'maskedDocumentNumber': null,
                    'documentExpiresOn': null,
                    'submittedAt': null,
                    'reviewedAt': null,
                    'remarks': 'Please upload clearer scan',
                    'recheckAt': null,
                    'documents': [],
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{}', 200, headers: {'content-type': 'application/json'});
        });

        // Simulate restart with stale isAddressProofUploaded=true in draft (rejected by backend) and no DL
        final draftStorage = _MemDraftStorage({
          'aadhaarFilePath': aadhaarPdfFile.path,
          'aadhaarFileName': 'aadhaar.pdf',
          'isAadhaarUploaded': true,
          'isAddressProofUploaded': true, // stale flag, backend says REJECTED with 0 docs
          'criminalConsentAccepted': true,
          'isFirstTimeWorker': true,
        });

        await tester.pumpWidget(
          await _mountKycScreen(
            tester,
            draftStorage: draftStorage,
            httpClient: client,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Verified'), findsOneWidget);
        expect(find.text('Rejected'), findsOneWidget);
        expect(find.text('Address proof image is blurry.'), findsOneWidget);
        expect(find.text('Not Selected'), findsWidgets);
        expect(find.text('aadhaar.pdf'), findsOneWidget);

        // Attempt submit without re-selecting rejected Address Proof -> MUST block
        await tester.tap(find.text('Submit for Verification'));
        await tester.pumpAndSettle();

        expect(find.text('KYC_SUCCESS_SCREEN'), findsNothing);
        expect(
          find.text('Please upload residential address proof document'),
          findsOneWidget,
        );
      },
    );
  });
}
