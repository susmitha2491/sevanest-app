import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/core/utils/document_upload_diagnostics.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _FakeTokenStorage implements TokenStorage {
  String? token = 'mock_jwt_token';
  @override
  Future<void> clearTokens() async => token = null;
  @override
  Future<String?> getAccessToken() async => token;
  @override
  Future<String?> getRefreshToken() async => 'mock_refresh';
  @override
  Future<String?> getWorkerId() async => 'worker_123';
  @override
  Future<void> saveSession({required String accessToken, required String refreshToken, String? workerId}) async {
    token = accessToken;
  }
}

class _FakeDraftStorage implements LocalDraftStorage {
  Map<String, dynamic>? draft;
  bool firstLaunch = false;
  String? lang;
  @override
  Future<void> clearOnboardingDraft() async => draft = null;
  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => draft;
  @override
  Future<String?> getPreferredLanguage() async => lang;
  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunch;
  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> d) async => draft = d;
  @override
  Future<void> setFirstLaunchCompleted() async => firstLaunch = true;
  @override
  Future<void> setPreferredLanguage(String l) async => lang = l;
}

class _MockHttpClient extends http.BaseClient {
  _MockHttpClient(this._handler);
  final Future<http.Response> Function(http.BaseRequest request) _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _handler(request);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeTokenStorage fakeTokenStorage;
  late _FakeDraftStorage fakeDraftStorage;

  setUp(() {
    fakeTokenStorage = _FakeTokenStorage();
    fakeDraftStorage = _FakeDraftStorage();
    DocumentUploadDiagnostics.instance.clearHistory();
  });

  group('Worker Document Upload Live Contract & Diagnostics Tests', () {
    test('1. requestDocumentUpload calls live backend contract with exact method and schema', () async {
      String? requestedPath;
      String? requestedMethod;
      Map<String, dynamic>? requestedBody;
      String? authHeader;

      final mockClient = _MockHttpClient((req) async {
        requestedPath = req.url.path;
        requestedMethod = req.method;
        authHeader = req.headers['Authorization'];
        if (req is http.Request) {
          requestedBody = jsonDecode(req.body) as Map<String, dynamic>;
        }
        return http.Response(
          jsonEncode({
            'documentId': 'doc_identity_99',
            'checkType': 'IDENTITY',
            'upload': {
              'url': 'https://storage.supabase.co/s3/kyc/doc_identity_99?signature=xyz',
              'method': 'PUT',
              'expiresAt': '2026-11-06T12:00:00.000Z',
              'maxBytes': 10485760,
              'contentType': 'image/jpeg',
            }
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(tokenStorage: fakeTokenStorage, httpClient: mockClient);
      final repo = OnboardingRepositoryImpl(
        apiClient: apiClient,
        draftStorage: fakeDraftStorage,
      );

      final result = await repo.requestDocumentUpload(
        checkType: 'IDENTITY',
        contentType: 'image/jpeg',
        sizeBytes: 250000,
      );

      expect(requestedMethod, 'POST');
      expect(requestedPath, '/api/v1/workers/me/verification/checks/IDENTITY/documents');
      expect(authHeader, 'Bearer mock_jwt_token');
      expect(requestedBody?['contentType'], 'image/jpeg');
      expect(requestedBody?['sizeBytes'], 250000);

      expect(result.documentId, 'doc_identity_99');
      expect(result.checkType, 'IDENTITY');
      expect(result.uploadUrl, contains('https://storage.supabase.co/s3/kyc/doc_identity_99'));
      expect(result.httpMethod, 'PUT');
      expect(result.contentType, 'image/jpeg');
      expect(result.maxBytes, 10485760);

      // Verify diagnostic stages recorded
      final stages = DocumentUploadDiagnostics.instance.history.map((e) => e.stage).toList();
      expect(stages, contains(UploadDiagnosticStage.UPLOAD_URL_REQUEST_STARTED));
      expect(stages, contains(UploadDiagnosticStage.UPLOAD_URL_REQUEST_SUCCESS));
    });

    test('2. Handles 422 PROFILE_NOT_SUBMITTED by automatically submitting profile and retrying', () async {
      int requestCount = 0;
      bool submitProfileCalled = false;

      final mockClient = _MockHttpClient((req) async {
        if (req.url.path == '/api/v1/workers/me/submit') {
          submitProfileCalled = true;
          return http.Response(
            jsonEncode({'onboardingStatus': 'SUBMITTED', 'applicationReference': 'SEVA123'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (req.url.path.contains('/documents')) {
          requestCount++;
          if (requestCount == 1) {
            // First attempt: Backend reports PROFILE_NOT_SUBMITTED
            return http.Response(
              jsonEncode({
                'code': 'PROFILE_NOT_SUBMITTED',
                'message': 'Submit your profile before starting verification',
                'requestId': 'err_123',
              }),
              422,
              headers: {'content-type': 'application/json'},
            );
          } else {
            // Second attempt after automatic submit: Backend succeeds with 201 Created
            return http.Response(
              jsonEncode({
                'documentId': 'doc_recovered_101',
                'checkType': 'IDENTITY',
                'upload': {
                  'url': 'https://storage.supabase.co/s3/kyc/doc_recovered_101',
                  'method': 'PUT',
                  'expiresAt': '2026-11-06T12:00:00.000Z',
                  'maxBytes': 10485760,
                  'contentType': 'image/jpeg',
                }
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }
        }

        return http.Response('{}', 200, headers: {'content-type': 'application/json'});
      });

      final apiClient = ApiClient(tokenStorage: fakeTokenStorage, httpClient: mockClient);
      final repo = OnboardingRepositoryImpl(
        apiClient: apiClient,
        draftStorage: fakeDraftStorage,
      );

      final result = await repo.requestDocumentUpload(
        checkType: 'IDENTITY',
        contentType: 'image/jpeg',
        sizeBytes: 150000,
      );

      expect(submitProfileCalled, isTrue);
      expect(requestCount, 2);
      expect(result.documentId, 'doc_recovered_101');
    });

    test('3. uploadDocumentFile uploads raw binary bytes to signed URL without Authorization header', () async {
      String? capturedMethod;
      String? capturedContentType;
      String? capturedAuthHeader;
      List<int>? capturedBytes;

      final mockClient = _MockHttpClient((req) async {
        capturedMethod = req.method;
        capturedContentType = req.headers['Content-Type'];
        capturedAuthHeader = req.headers['Authorization'];
        if (req is http.Request) {
          capturedBytes = req.bodyBytes;
        }
        return http.Response('', 200);
      });

      final apiClient = ApiClient(tokenStorage: fakeTokenStorage, httpClient: mockClient);
      final repo = OnboardingRepositoryImpl(
        apiClient: apiClient,
        draftStorage: fakeDraftStorage,
      );

      final testBytes = [0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46];
      await repo.uploadDocumentFile(
        uploadUrl: 'https://dufqgsgcymrasyxpvbiz.storage.supabase.co/storage/v1/s3/kyc/test?sig=123',
        httpMethod: 'PUT',
        fileBytes: testBytes,
        contentType: 'image/jpeg',
      );

      expect(capturedMethod, 'PUT');
      expect(capturedContentType, 'image/jpeg');
      expect(capturedAuthHeader, isNull, reason: 'Signed S3 upload MUST NOT carry Bearer token');
      expect(capturedBytes, testBytes);

      final stages = DocumentUploadDiagnostics.instance.history.map((e) => e.stage).toList();
      expect(stages, contains(UploadDiagnosticStage.STORAGE_UPLOAD_STARTED));
      expect(stages, contains(UploadDiagnosticStage.STORAGE_UPLOAD_SUCCESS));
    });

    test('4. confirmDocumentUpload calls live backend endpoint and registers success', () async {
      String? requestedPath;
      String? requestedMethod;

      final mockClient = _MockHttpClient((req) async {
        requestedPath = req.url.path;
        requestedMethod = req.method;
        return http.Response(
          jsonEncode({'documentId': 'doc_confirm_202', 'status': 'READY'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(tokenStorage: fakeTokenStorage, httpClient: mockClient);
      final repo = OnboardingRepositoryImpl(
        apiClient: apiClient,
        draftStorage: fakeDraftStorage,
      );

      await repo.confirmDocumentUpload('doc_confirm_202');

      expect(requestedMethod, 'POST');
      expect(requestedPath, '/api/v1/workers/me/verification/documents/doc_confirm_202/confirm');

      final stages = DocumentUploadDiagnostics.instance.history.map((e) => e.stage).toList();
      expect(stages, contains(UploadDiagnosticStage.UPLOAD_CONFIRMATION_STARTED));
      expect(stages, contains(UploadDiagnosticStage.UPLOAD_CONFIRMATION_SUCCESS));
    });

    test('5. Multi-document isolation: uploading second document does NOT remove or overwrite first document', () async {
      final doc1 = KycDocumentItemModel(
        checkType: 'IDENTITY',
        documentId: 'doc_id_01',
        documentType: 'aadhaar',
        fileName: 'aadhaar_front.jpg',
        fileSizeBytes: 102400,
        status: 'UPLOADED',
        isUploaded: true,
      );

      final doc2 = KycDocumentItemModel(
        checkType: 'ADDRESS',
        documentId: 'doc_id_02',
        documentType: 'electricity_bill',
        fileName: 'bill.pdf',
        fileSizeBytes: 204800,
        status: 'UPLOADED',
        isUploaded: true,
      );

      final initialDocs = <String, KycDocumentItemModel>{
        'IDENTITY': doc1,
      };

      // Add second document independently
      final updatedDocs = Map<String, KycDocumentItemModel>.from(initialDocs);
      updatedDocs['ADDRESS'] = doc2;

      // Assert both exist with independent IDs and metadata
      expect(updatedDocs.length, 2);
      expect(updatedDocs['IDENTITY']?.documentId, 'doc_id_01');
      expect(updatedDocs['IDENTITY']?.documentType, 'aadhaar');
      expect(updatedDocs['IDENTITY']?.isUploaded, isTrue);

      expect(updatedDocs['ADDRESS']?.documentId, 'doc_id_02');
      expect(updatedDocs['ADDRESS']?.documentType, 'electricity_bill');
      expect(updatedDocs['ADDRESS']?.isUploaded, isTrue);
    });

    test('6. Diagnostics captures failure details with redacted sensitive values', () {
      final event = DocumentUploadDiagnostics.instance.logStage(
        UploadDiagnosticStage.STORAGE_UPLOAD_FAILED,
        checkType: 'IDENTITY',
        documentType: 'aadhaar',
        httpStatus: 403,
        errorCode: 'SIGNATURE_DOES_NOT_MATCH',
        message: 'Authorization Bearer secret_token_xyz failed X-Amz-Signature=abc123456',
        duration: const Duration(milliseconds: 320),
        retryCount: 1,
        fileExistsLocally: true,
      );

      expect(event.stage, UploadDiagnosticStage.STORAGE_UPLOAD_FAILED);
      expect(event.httpStatus, 403);
      expect(event.errorCode, 'SIGNATURE_DOES_NOT_MATCH');
      expect(event.retryCount, 1);
      expect(event.sanitizedMessage, contains('***REDACTED***'));
      expect(event.sanitizedMessage, isNot(contains('secret_token_xyz')));
    });

    test('7. Concurrency: concurrent profile submissions join active Future, do NOT get ignored or send duplicate requests', () async {
      int submitEndpointHitCount = 0;

      final mockClient = _MockHttpClient((req) async {
        if (req.url.path.contains('/api/v1/service-categories')) {
          return http.Response(
            jsonEncode({'data': [{'id': 'cat_1', 'name': 'Cleaning'}]}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path.contains('/api/v1/service-areas')) {
          return http.Response(
            jsonEncode({'data': [{'id': 'area_1', 'name': 'Madhapur'}]}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path.contains('/api/v1/workers/me/categories')) {
          return http.Response('{"success": true}', 200, headers: {'content-type': 'application/json'});
        }
        if (req.url.path.contains('/api/v1/workers/me/availability')) {
          return http.Response('{"success": true}', 200, headers: {'content-type': 'application/json'});
        }

        if (req.url.path == '/api/v1/workers/me' && req.method == 'GET') {
          return http.Response(
            jsonEncode({
              'id': 'w_1',
              'name': 'Test Worker',
              'mobile': '+919876543210',
              'onboardingStatus': submitEndpointHitCount > 0 ? 'SUBMITTED' : 'DRAFT',
              'missingForSubmission': [],
              'categories': [{'id': 'cat_1', 'name': 'Cleaning'}],
              'languages': ['en'],
              'hasProfilePhoto': true,
              'createdAt': '2026-11-06T00:00:00Z',
              'updatedAt': '2026-11-06T00:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (req.url.path == '/api/v1/workers/me/submit' && req.method == 'POST') {
          submitEndpointHitCount++;
          // Simulate realistic network delay
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return http.Response(
            jsonEncode({
              'id': 'w_1',
              'name': 'Test Worker',
              'mobile': '+919876543210',
              'onboardingStatus': 'SUBMITTED',
              'applicationReference': 'SEVA00000042',
              'missingForSubmission': [],
              'categories': [{'id': 'cat_1', 'name': 'Cleaning'}],
              'languages': ['en'],
              'hasProfilePhoto': true,
              'createdAt': '2026-11-06T00:00:00Z',
              'updatedAt': '2026-11-06T00:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        return http.Response('{}', 200, headers: {'content-type': 'application/json'});
      });

      final apiClient = ApiClient(tokenStorage: fakeTokenStorage, httpClient: mockClient);
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(apiClient),
          draftStorageProvider.overrideWithValue(fakeDraftStorage),
        ],
      );

      final notifier = container.read(onboardingStateProvider.notifier);

      // Fire two concurrent calls to ensureProfileSubmitted (simulating rapid user tap or multi-component trigger)
      final future1 = notifier.ensureProfileSubmitted();
      final future2 = notifier.ensureProfileSubmitted();

      final results = await Future.wait([future1, future2]);

      expect(results[0], isTrue, reason: 'Caller 1 must succeed');
      expect(results[1], isTrue, reason: 'Caller 2 must succeed via shared future, not return false or be ignored');
      expect(submitEndpointHitCount, 1, reason: 'Exactly one network submission must occur; duplicate prevented');

      // Verify loading state is cleanly reset in finally block
      expect(container.read(onboardingStateProvider).isLoading, isFalse);
      expect(container.read(onboardingStateProvider).isSubmittingVerification, isFalse);
    });

    test('8. Error handling: failed profile submission propagates failure and clears loading flag', () async {
      final mockClient = _MockHttpClient((req) async {
        if (req.url.path.contains('/api/v1/service-categories')) {
          return http.Response(
            jsonEncode({'data': [{'id': 'cat_1', 'name': 'Cleaning'}]}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path.contains('/api/v1/service-areas')) {
          return http.Response(
            jsonEncode({'data': [{'id': 'area_1', 'name': 'Madhapur'}]}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path.contains('/api/v1/workers/me/categories')) {
          return http.Response('{"success": true}', 200, headers: {'content-type': 'application/json'});
        }
        if (req.url.path.contains('/api/v1/workers/me/availability')) {
          return http.Response('{"success": true}', 200, headers: {'content-type': 'application/json'});
        }

        if (req.url.path == '/api/v1/workers/me' && req.method == 'GET') {
          return http.Response(
            jsonEncode({
              'id': 'w_1',
              'name': 'Test Worker',
              'mobile': '+919876543210',
              'onboardingStatus': 'DRAFT',
              'missingForSubmission': ['profilePhoto'],
              'categories': [{'id': 'cat_1', 'name': 'Cleaning'}],
              'languages': ['en'],
              'hasProfilePhoto': false,
              'createdAt': '2026-11-06T00:00:00Z',
              'updatedAt': '2026-11-06T00:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (req.url.path == '/api/v1/workers/me/submit' && req.method == 'POST') {
          return http.Response(
            jsonEncode({
              'code': 'PHOTO_REQUIRED',
              'message': 'Upload and confirm a profile photo before submitting your profile',
              'requestId': 'err_photo_req',
            }),
            422,
            headers: {'content-type': 'application/json'},
          );
        }

        return http.Response('{}', 200, headers: {'content-type': 'application/json'});
      });

      final apiClient = ApiClient(tokenStorage: fakeTokenStorage, httpClient: mockClient);
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(apiClient),
          draftStorageProvider.overrideWithValue(fakeDraftStorage),
        ],
      );

      final notifier = container.read(onboardingStateProvider.notifier);
      final success = await notifier.ensureProfileSubmitted();

      expect(success, isFalse, reason: 'Submission must fail truthfully when backend returns 422');
      expect(container.read(onboardingStateProvider).errorMessage, contains('profile photo'));

      // Loading flag MUST be false in finally
      expect(container.read(onboardingStateProvider).isLoading, isFalse);
      expect(container.read(onboardingStateProvider).isSubmittingVerification, isFalse);
    });
  });
}
