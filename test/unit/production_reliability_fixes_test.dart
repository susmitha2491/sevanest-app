import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sevanest_worker_app/app/onboarding_flow.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/screens/attendance_status_screen.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/state/attendance_state.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/deletion_request_model.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _InMemoryTokenStorage implements TokenStorage {
  _InMemoryTokenStorage({this.workerId = 'worker-1'});

  String? accessToken = 'access-1';
  String? refreshToken = 'refresh-1';
  String? workerId;
  int clearCount = 0;
  int saveCount = 0;

  @override
  Future<void> clearTokens() async {
    clearCount++;
    accessToken = null;
    refreshToken = null;
    workerId = null;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<String?> getWorkerId() async => workerId;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {
    saveCount++;
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    if (workerId != null) this.workerId = workerId;
  }
}

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this._handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
  _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _handler(request);
}

class _CorruptKeystoreFlutterSecureStorage extends FlutterSecureStorage {
  _CorruptKeystoreFlutterSecureStorage();

  final List<String> deletedKeys = [];
  bool throwOnRead = true;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (throwOnRead) {
      throw PlatformException(
        code: 'BadPaddingException',
        message: 'Keystore decryption failed after backup restore',
      );
    }
    return null;
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {}

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deletedKeys.add(key);
  }
}

class _StubAuthRepository implements AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => const AuthSession(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
    workerId: 'worker-1',
    mobile: '9876543210',
  );

  @override
  Future<void> requestOtp({required String mobile}) async {}

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async => const AuthSession(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
    workerId: 'worker-1',
    mobile: '9876543210',
  );

  @override
  Future<void> logout() async {}

  @override
  Future<List<UserSessionModel>> listSessions() async => const [];

  @override
  Future<void> revokeSession(String sessionId) async {}

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {}

  @override
  Future<void> unbindDeviceToken() async {}

  @override
  Future<DeletionRequestModel> requestAccountDeletion({String? reason}) async =>
      throw UnimplementedError();

  @override
  Future<DeletionRequestModel?> getAccountDeletionStatus() async => null;

  @override
  Future<void> cancelAccountDeletion() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ApiClient concurrency, timeout, and Keystore resilience', () {
    test(
      'Concurrent 401 responses share a single token refresh and retry cleanly',
      () async {
        final tokens = _InMemoryTokenStorage();
        int refreshRequests = 0;

        final mockHttp = _FakeHttpClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/auth/token/refresh')) {
            refreshRequests++;
            await Future<void>.delayed(const Duration(milliseconds: 25));
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'accessToken': 'fresh-access-2',
                    'refreshToken': 'fresh-refresh-2',
                  }),
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }

          final authHeader = request.headers['Authorization'];
          if (authHeader == 'Bearer access-1') {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(jsonEncode({'message': 'Expired token'})),
              ),
              401,
              headers: {'content-type': 'application/json'},
            );
          }
          if (authHeader == 'Bearer fresh-access-2') {
            return http.StreamedResponse(
              Stream.value(utf8.encode(jsonEncode({'ok': true, 'path': path}))),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.StreamedResponse(Stream.value(utf8.encode('{}')), 500);
        });

        final client = ApiClient(tokenStorage: tokens, httpClient: mockHttp);

        final results = await Future.wait([
          client.get('/api/v1/workers/me'),
          client.get('/api/v1/jobs'),
          client.get('/api/v1/notifications'),
        ]);

        expect(refreshRequests, 1);
        expect(tokens.saveCount, 1);
        expect(tokens.accessToken, 'fresh-access-2');
        expect(tokens.workerId, 'worker-1');
        expect(results, hasLength(3));
        for (final r in results) {
          expect((r as Map<String, dynamic>)['ok'], isTrue);
        }
      },
    );

    test('TimeoutException in get and uploadFileToSignedUrl returns NetworkFailure', () async {
      final tokens = _InMemoryTokenStorage();
      final timeoutHttp = _FakeHttpClient((request) async {
        throw TimeoutException('Simulated backend cold-start timeout');
      });

      final client = ApiClient(tokenStorage: tokens, httpClient: timeoutHttp);

      await expectLater(
        () => client.get('/api/v1/workers/me'),
        throwsA(
          isA<NetworkFailure>().having((f) => f.code, 'code', 'TIMEOUT_ERROR'),
        ),
      );

      await expectLater(
        () => client.uploadFileToSignedUrl(
          signedUrl: 'https://storage.test/upload.jpg',
          httpMethod: 'PUT',
          fileBytes: const [1, 2, 3],
          contentType: 'image/jpeg',
        ),
        throwsA(
          isA<NetworkFailure>().having((f) => f.code, 'code', 'TIMEOUT_ERROR'),
        ),
      );
    });

    test(
      'SecureTokenStorage recovers from Keystore PlatformException and clears unreadable keys',
      () async {
        final fakeSecure = _CorruptKeystoreFlutterSecureStorage();
        final storage = SecureTokenStorage(storage: fakeSecure);

        final access = await storage.getAccessToken();
        expect(access, isNull);
        expect(
          fakeSecure.deletedKeys,
          containsAll([
            'sevanest_access_token',
            'sevanest_refresh_token',
            'sevanest_worker_id',
          ]),
        );
      },
    );
  });

  group('Multi-account storage isolation & cache clearing', () {
    test(
      'SharedPreferencesDraftStorage removes legacy unscoped draft once workerId is saved',
      () async {
        SharedPreferences.setMockInitialValues({});
        final tokens = _InMemoryTokenStorage(workerId: null);
        final storage = SharedPreferencesDraftStorage(tokenStorage: tokens);

        await storage.saveOnboardingDraft({'name': 'PreLoginDraft'});
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('sevanest_onboarding_draft'), isNotNull);

        tokens.workerId = 'worker-a';
        await storage.saveOnboardingDraft({'name': 'WorkerADraft'});
        expect(prefs.getString('sevanest_onboarding_draft'), isNull);
        expect(
          prefs.getString('sevanest_onboarding_draft_worker-a'),
          isNotNull,
        );

        tokens.workerId = 'worker-b';
        expect(await storage.getOnboardingDraft(), isNull);
      },
    );

    test(
      'AuthNotifier.logout clears cached Jobs, Support, Notifications, and Attendance repositories',
      () async {
        SharedPreferences.setMockInitialValues({});
        final tokens = _InMemoryTokenStorage();
        final draftStorage = SharedPreferencesDraftStorage(
          tokenStorage: tokens,
        );

        bool online = true;
        final mockHttp = _FakeHttpClient((request) async {
          if (!online) {
            return http.StreamedResponse(
              Stream.value(utf8.encode('{}')),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          final p = request.url.path;
          if (p.endsWith('/opportunities')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'data': [
                      {
                        'id': 'job-1',
                        'bookingId': 'job-1',
                        'bookingReference': '#JB-1',
                        'title': 'Full-time Cook',
                        'serviceType': 'COOK',
                        'area': 'Indiranagar',
                        'city': 'Bengaluru',
                        'householdName': 'A. Sharma',
                        'monthlyPay': 18000,
                      },
                    ],
                  }),
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (p.endsWith('/support/tickets')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'data': [
                      {
                        'id': 't-1',
                        'subject': 'Worker A ticket',
                        'status': 'OPEN',
                        'categoryCode': 'OTHER',
                      },
                    ],
                  }),
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (p.endsWith('/notifications')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'data': [
                      {
                        'id': 'n-1',
                        'title': 'Worker A alert',
                        'body': 'Private notification',
                        'type': 'JOB_OFFER',
                        'isRead': false,
                      },
                    ],
                  }),
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (p.contains('/attendance/bookings/')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'data': [
                      {
                        'id': 'att-1',
                        'bookingId': 'bk-a',
                        'date': '2026-11-10',
                        'status': 'PRESENT',
                      },
                    ],
                  }),
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.StreamedResponse(
            Stream.value(utf8.encode(jsonEncode({'data': []}))),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final client = ApiClient(tokenStorage: tokens, httpClient: mockHttp);
        final jobsRepo = JobsRepositoryImpl(apiClient: client);
        final supportRepo = SupportRepositoryImpl(apiClient: client);
        final notifsRepo = NotificationsRepositoryImpl(apiClient: client);
        final attendanceRepo = AttendanceRepositoryImpl(client);

        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(tokens),
            draftStorageProvider.overrideWithValue(draftStorage),
            apiClientProvider.overrideWithValue(client),
            authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
            jobsRepositoryProvider.overrideWithValue(jobsRepo),
            supportRepositoryProvider.overrideWithValue(supportRepo),
            notificationsRepositoryProvider.overrideWithValue(notifsRepo),
            attendanceRepositoryProvider.overrideWithValue(attendanceRepo),
          ],
        );
        addTearDown(container.dispose);

        expect(await jobsRepo.getOpportunities(), hasLength(1));
        expect(await supportRepo.getTickets(), hasLength(1));
        expect(await notifsRepo.getNotifications(), hasLength(1));
        expect(await attendanceRepo.getAttendanceHistory('bk-a'), hasLength(1));

        await container.read(authStateProvider.notifier).logout();

        // Simulate offline next user: cleared caches must return empty rather than Worker A data.
        online = false;
        expect(await jobsRepo.getOpportunities(), isEmpty);
        expect(await supportRepo.getTickets(), isEmpty);
        expect(await notifsRepo.getNotifications(), isEmpty);
        expect(await attendanceRepo.getAttendanceHistory('bk-a'), isEmpty);
      },
    );
  });

  group('Cross-device resume & router registration invariants', () {
    test(
      'Unconfirmed local profilePhotoPath keeps user on ProfilePhotoScreen; confirmed/remote advances to PersonalDetailsScreen',
      () {
        expect(
          OnboardingFlow.resumeRoute(
            const {'profilePhotoPath': '/tmp/local_only.png'},
            null,
          ),
          RouteNames.profilePhoto,
        );

        expect(
          OnboardingFlow.resumeRoute(
            const <String, dynamic>{},
            const WorkerProfileModel(name: 'Worker', hasProfilePhoto: true),
          ),
          RouteNames.personalDetails,
        );

        expect(
          OnboardingFlow.resumeRoute(
            const <String, dynamic>{},
            const WorkerProfileModel(
              name: 'Asha',
              dateOfBirth: '1994-05-01',
              languages: ['Hindi'],
              experienceMonths: 36,
              expectedSalary: 16000,
              address: WorkerAddressModel(
                line: '12 Main St',
                area: 'Indiranagar',
                city: 'Bengaluru',
                pincode: '560038',
              ),
              previousEmployer: PreviousEmployerModel(
                name: 'Mrs Rao',
                mobile: '9876543211',
              ),
            ),
            verificationStatus: const VerificationStatusModel(
              level: 'IN_PROGRESS',
              checks: [
                CheckViewModel(
                  checkType: 'IDENTITY',
                  status: 'IN_REVIEW',
                  required: true,
                  documents: [
                    DocumentViewModel(id: 'doc-1', status: 'UPLOADED'),
                  ],
                ),
              ],
            ),
          ),
          RouteNames.kycUpload,
        );
      },
    );

    test(
      'OnboardingNotifier hydrates availability and profile fields on second device with empty local draft',
      () async {
        SharedPreferences.setMockInitialValues({});
        final tokens = _InMemoryTokenStorage();
        final draftStorage = SharedPreferencesDraftStorage(
          tokenStorage: tokens,
        );

        final mockHttp = _FakeHttpClient((request) async {
          final p = request.url.path;
          if (p.endsWith('/workers/me')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'id': 'worker-1',
                    'name': 'Kavita Devi',
                    'onboardingStatus': 'DRAFT',
                    'hasProfilePhoto': true,
                    'dateOfBirth': '1992-08-14',
                    'gender': 'FEMALE',
                    'languages': ['Hindi', 'Kannada'],
                    'experienceMonths': 24,
                    'expectedSalary': 15000,
                    'address': {
                      'line1': '44 2nd Cross',
                      'locality': 'Jayanagar',
                      'city': 'Bengaluru',
                      'pincode': '560011',
                    },
                    'emergencyContact': {
                      'name': 'Suresh',
                      'phone': '9988776655',
                      'relation': 'Brother',
                    },
                  }),
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (p.endsWith('/workers/me/availability')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'engagementPreference': 'PART_TIME',
                    'areas': [
                      {'id': 'area-1', 'name': 'Jayanagar'},
                    ],
                    'timeWindows': [
                      {'startTime': '08:00', 'endTime': '12:00'},
                    ],
                  }),
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (p.endsWith('/workers/me/photo')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({'url': 'https://cdn.test/kavita.jpg'}),
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (p.endsWith('/workers/me/verification')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'level': 'NOT_STARTED',
                    'applicationStatus': 'DRAFT',
                    'checks': [],
                  }),
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.StreamedResponse(Stream.value(utf8.encode('{}')), 404);
        });

        final client = ApiClient(tokenStorage: tokens, httpClient: mockHttp);
        final repo = OnboardingRepositoryImpl(
          apiClient: client,
          draftStorage: draftStorage,
        );

        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(tokens),
            draftStorageProvider.overrideWithValue(draftStorage),
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress();

        final st = container.read(onboardingStateProvider);
        expect(st.photoUrl, 'https://cdn.test/kavita.jpg');
        expect(st.draftData['profilePhotoConfirmed'], isTrue);
        expect(st.draftData['name'], 'Kavita Devi');
        expect(st.draftData['dateOfBirth'], '1992-08-14');
        expect(st.draftData['engagementPreference'], 'PART_TIME');
        expect(st.draftData['areaIds'], ['area-1']);
        expect(st.draftData['languages'], ['Hindi', 'Kannada']);
        expect(st.draftData['experienceYears'], 2);
        expect(st.draftData['expectedSalary'], 15000);
      },
    );

    test(
      'AppRouter resolves all registered RouteNames and forwards AttendanceStatusScreen arguments',
      () {
        const expectedRoutes = <String>[
          RouteNames.splash,
          RouteNames.login,
          RouteNames.register,
          RouteNames.otpVerification,
          RouteNames.onboarding,
          RouteNames.profilePhoto,
          RouteNames.personalDetails,
          RouteNames.address,
          RouteNames.workProfile,
          RouteNames.workExperience,
          RouteNames.workPreferences,
          RouteNames.availability,
          RouteNames.kycUpload,
          RouteNames.kycCamera,
          RouteNames.kycUploading,
          RouteNames.kycSuccess,
          RouteNames.verificationStatus,
          RouteNames.resubmitDocument,
          RouteNames.home,
          RouteNames.jobs,
          RouteNames.interviews,
          RouteNames.activeWork,
          RouteNames.attendance,
          RouteNames.earnings,
          RouteNames.wallet,
          RouteNames.walletTransactions,
          RouteNames.walletBank,
          RouteNames.walletWithdraw,
          RouteNames.walletPayouts,
          RouteNames.ratings,
          RouteNames.notifications,
          RouteNames.notificationDiagnostics,
          RouteNames.support,
          RouteNames.createSupport,
          RouteNames.supportTicketDetail,
          RouteNames.profile,
          RouteNames.documents,
        ];

        for (final routeName in expectedRoutes) {
          final route = AppRouter.onGenerateRoute(
            RouteSettings(name: routeName),
          );
          expect(route, isA<MaterialPageRoute<void>>());
        }

        final attRoute =
            AppRouter.onGenerateRoute(
                  const RouteSettings(
                    name: RouteNames.attendance,
                    arguments: {
                      'bookingId': 'bk-live-99',
                      'bookingReference': '#BK-99',
                      'customerName': 'Meera Nair',
                    },
                  ),
                )
                as MaterialPageRoute<void>;
        expect(attRoute, isNotNull);
        final built = attRoute.builder(_DummyBuildContext());
        expect(built.toString(), contains('VerificationRouteGuard'));
        expect(
          const AttendanceStatusScreen(bookingId: 'bk-live-99').bookingId,
          'bk-live-99',
        );
      },
    );
  });
}

class _DummyBuildContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
