import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/my_work_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/profile_tab_screen.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/worker_home_screen.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/domain/repositories/jobs_repository.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/ratings/data/repositories/ratings_repository_impl.dart';
import 'package:sevanest_worker_app/features/ratings/domain/repositories/ratings_repository.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';

class _MemTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}
  @override
  Future<String?> getAccessToken() async => 'jwt_1';
  @override
  Future<String?> getRefreshToken() async => 'ref_1';
  @override
  Future<String?> getWorkerId() async => 'w_1';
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

class _FakeHttp extends http.BaseClient {
  _FakeHttp(this.handler);
  final Future<http.Response> Function(http.BaseRequest req) handler;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final res = await handler(request);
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

class _TestAuthNotifier extends AuthNotifier {
  _TestAuthNotifier(this._initial);
  final AuthState _initial;
  @override
  AuthState build() => _initial;
}

class _StubWorkBookingRepo implements WorkBookingRepository {
  @override
  Future<List<WorkBookingModel>> getBookings() async => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(null);
}

class _StubJobsRepo implements JobsRepository {
  @override
  Future<List<JobOpportunityModel>> getOpportunities() async => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(null);
}

class _StubNotificationsRepo implements NotificationsRepository {
  @override
  Future<int> getUnreadCount() async => 0;
  @override
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  }) async =>
      const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(null);
}

class _StubSupportRepo implements SupportRepository {
  @override
  Future<List<SupportCategoryModel>> getCategories() async => const [];
  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async =>
      const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(null);
}

class _StubWorkProfileRepo implements WorkProfileRepository {
  @override
  Future<WorkProfileModel> getWorkProfile() async =>
      const WorkProfileModel(id: 'w_1', name: 'Asha');
  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [];
  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(null);
}

class _StubRatingsRepo implements RatingsRepository {
  @override
  Future<RatingSummaryModel> getRatingSummary() async =>
      const RatingSummaryModel();
  @override
  Future<List<RatingItemModel>> getRatingsList({
    int page = 1,
    int limit = 20,
  }) async =>
      const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(null);
}

class _StubOnboardingRepo implements OnboardingRepository {
  _StubOnboardingRepo();
  @override
  Future<WorkerProfileModel?> getProfile() async => const WorkerProfileModel(
        id: 'w_1',
        name: 'Asha',
        mobile: '9876543210',
        status: 'ACTIVE',
      );
  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'VERIFIED',
        applicationStatus: 'ACTIVE',
      );
  @override
  Future<String?> getPhotoUrl() async => null;
  @override
  Future<Map<String, dynamic>?> getDraft() async => {};
  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {}
  @override
  Future<void> clearDraft() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(null);
}

File _createValidPng(String name) {
  final dir = Directory.systemTemp.createTempSync('open_bugs_test_');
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

  group('Mobile App Open & Reopen Bugs Verification', () {
    testWidgets('BUG-43: VerificationStatusScreen always displays Back button even at root stack', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(_StubOnboardingRepo()),
          ],
          child: MaterialApp(
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: const VerificationStatusScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Back'), findsOneWidget);
    });

    test('BUG-47: WorkProfileRepositoryImpl encodes languages to ISO codes and sends clean PATCH payload', () async {
      Map<String, dynamic>? capturedBody;
      final client = ApiClient(
        tokenStorage: _MemTokenStorage(),
        httpClient: _FakeHttp((req) async {
          if (req is http.Request) {
            capturedBody = jsonDecode(req.body) as Map<String, dynamic>;
          }
          return http.Response('{}', 200);
        }),
      );
      final repo = WorkProfileRepositoryImpl(apiClient: client);

      await repo.updateProfile(
        experienceYears: 3,
        languages: ['English', 'Hindi', 'Telugu'],
        expectedSalary: 18000,
      );

      expect(capturedBody, isNotNull);
      expect(capturedBody!['experienceMonths'], 36);
      expect(capturedBody!['expectedSalary'], 18000);
      expect(capturedBody!['languages'], ['en', 'hi', 'te']);
      expect(capturedBody!.containsKey('experience'), isFalse);
      expect(capturedBody!.containsKey('experienceYears'), isFalse);
    });

    testWidgets('BUG-47 & BUG-48: Editing language & salary enables Save Details, avoids Marathi/Malayalam collision, and shows Saved Successfully popup', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final client = ApiClient(
        tokenStorage: _MemTokenStorage(),
        httpClient: _FakeHttp((req) async {
          if (req.url.path == '/api/v1/workers/me' && req.method == 'GET') {
            return http.Response(
              jsonEncode({
                'id': 'w_1',
                'name': 'Priya',
                'languages': ['en', 'English', 'mr'],
                'expectedSalary': 12000,
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/workers/me' && req.method == 'PATCH') {
            return http.Response('{}', 200);
          }
          return http.Response(jsonEncode({'data': []}), 200);
        }),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(client)],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('edit_Languages_&_Fixing_Charge')));
      await tester.tap(find.byKey(const Key('edit_Languages_&_Fixing_Charge')));
      await tester.pumpAndSettle();

      // Malayalam must NOT be falsely selected just because Marathi ('mr') was selected
      expect(
        tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'Malayalam')).selected,
        isFalse,
      );

      final saveBtn = find.byKey(const Key('saveDetailsButton'));
      expect(tester.widget<ElevatedButton>(saveBtn).onPressed, isNull);

      // Edit ONLY language & salary -> Save Details enables
      await tester.tap(find.widgetWithText(FilterChip, 'Hindi'));
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(saveBtn).onPressed, isNotNull);

      await tester.enterText(find.byType(TextFormField), '16000');
      await tester.pumpAndSettle();
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Explicit confirmation popup is shown
      expect(find.text('Saved Successfully'), findsOneWidget);
      expect(find.text('Languages and fixing charge updated successfully.'), findsOneWidget);
    });

    testWidgets('BUG-50: Optional docs show Optional badge and Upload Optional Document button even when employer text was saved without a file', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final client = ApiClient(
        tokenStorage: _MemTokenStorage(),
        httpClient: _FakeHttp((req) async {
          if (req.url.path == '/api/v1/workers/me') {
            return http.Response(
              jsonEncode({
                'id': 'w_1',
                'name': 'Priya',
                'onboardingStatus': 'SUBMITTED',
                'previousEmployer': {'name': 'Sharma Family', 'mobile': '9988776655'},
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({
                'level': 'IN_PROGRESS',
                'checks': [
                  {'checkType': 'IDENTITY', 'status': 'APPROVED', 'required': true, 'documents': []},
                  {'checkType': 'PREVIOUS_EMPLOYMENT', 'status': 'NOT_SUBMITTED', 'required': false, 'documents': []},
                  {'checkType': 'SKILL_CERTIFICATE', 'status': 'NOT_SUBMITTED', 'required': false, 'documents': []},
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );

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

      expect(find.text('Optional'), findsNWidgets(2));
      expect(find.byKey(const Key('uploadDoc_PREVIOUS_EMPLOYMENT')), findsOneWidget);
      expect(find.byKey(const Key('uploadDoc_SKILL_CERTIFICATE')), findsOneWidget);
    });

    testWidgets('BUG-59 & BUG-60: WorkerHomeScreen pops tab history and requires double back to exit; SupportScreen shows Back when pushed', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workBookingRepositoryProvider.overrideWithValue(_StubWorkBookingRepo()),
            jobsRepositoryProvider.overrideWithValue(_StubJobsRepo()),
            notificationsRepositoryProvider.overrideWithValue(_StubNotificationsRepo()),
            onboardingRepositoryProvider.overrideWithValue(_StubOnboardingRepo()),
            supportRepositoryProvider.overrideWithValue(_StubSupportRepo()),
            workProfileRepositoryProvider.overrideWithValue(_StubWorkProfileRepo()),
            ratingsRepositoryProvider.overrideWithValue(_StubRatingsRepo()),
          ],
          child: MaterialApp(
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: const WorkerHomeScreen(initialTabIndex: 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate Jobs -> Profile -> My Work
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.calendar_today_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(MyWorkScreen), findsOneWidget);

      // 1st Back returns from My Work to previous tab (Profile), NOT closing the app
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ProfileTabScreen), findsOneWidget);

      // 2nd Back returns from Profile to Jobs
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(JobsOpportunityListScreen), findsOneWidget);

      // 3rd Back on Jobs prompts "Press back again to exit SevaNest." instead of closing
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Press back again to exit SevaNest.'), findsOneWidget);

      // Also verify SupportScreen pushed from Profile renders leading Back icon
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('support_push_scope'),
          overrides: [
            supportRepositoryProvider.overrideWithValue(_StubSupportRepo()),
            notificationsRepositoryProvider.overrideWithValue(_StubNotificationsRepo()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute(builder: (_) => const SupportScreen()),
                ),
                child: const Text('Push Support'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Push Support'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back'), findsOneWidget);
    });

    testWidgets('BUG-64: ProfileTabScreen allows editing Emergency Contact directly and blocks registered number', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      Map<String, dynamic>? savedPatch;
      final client = ApiClient(
        tokenStorage: _MemTokenStorage(),
        httpClient: _FakeHttp((req) async {
          if (req.url.path == '/api/v1/workers/me' && req.method == 'GET') {
            return http.Response(
              jsonEncode({
                'id': 'w_1',
                'name': 'Priya',
                'mobile': '9876543210',
                'status': 'ACTIVE',
                'emergencyContact': {'name': 'Sita', 'mobile': '9123456789'},
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/workers/me' && req.method == 'PATCH') {
            if (req is http.Request) {
              savedPatch = jsonDecode(req.body) as Map<String, dynamic>;
            }
            return http.Response('{}', 200);
          }
          if (req.url.path == '/api/v1/workers/me/verification') {
            return http.Response(
              jsonEncode({'level': 'VERIFIED', 'applicationStatus': 'ACTIVE', 'checks': []}),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(client),
            draftStorageProvider.overrideWithValue(_MemDraftStorage()),
            workProfileRepositoryProvider.overrideWithValue(_StubWorkProfileRepo()),
            ratingsRepositoryProvider.overrideWithValue(_StubRatingsRepo()),
            workBookingRepositoryProvider.overrideWithValue(_StubWorkBookingRepo()),
            notificationsRepositoryProvider.overrideWithValue(_StubNotificationsRepo()),
            authStateProvider.overrideWith(
              () => _TestAuthNotifier(
                const AuthState(
                  status: AuthStatus.authenticated,
                  session: AuthSession(
                    accessToken: 'jwt',
                    refreshToken: 'ref',
                    workerId: 'w_1',
                    mobile: '9876543210',
                  ),
                ),
              ),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: ProfileTabScreen())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Emergency Contact & Nominee'));
      await tester.tap(find.text('Emergency Contact & Nominee'));
      await tester.pumpAndSettle();

      // Same as registered mobile is blocked
      await tester.enterText(find.byKey(const Key('emergencyMobileEditField')), '9876543210');
      await tester.tap(find.byKey(const Key('saveEmergencyContactButton')));
      await tester.pumpAndSettle();
      expect(
        find.text('Emergency contact number cannot be the same as your registered mobile number.'),
        findsOneWidget,
      );

      // Valid distinct number saves directly via PATCH
      await tester.enterText(find.byKey(const Key('emergencyNameEditField')), 'Ramesh');
      await tester.enterText(find.byKey(const Key('emergencyMobileEditField')), '9012345678');
      await tester.tap(find.byKey(const Key('saveEmergencyContactButton')));
      await tester.pumpAndSettle();

      expect(savedPatch?['emergencyContact'], {'name': 'Ramesh', 'mobile': '9012345678'});
      expect(find.text('Emergency contact updated successfully.'), findsOneWidget);
    });

    testWidgets('BUG-65: Sanitizer extracts validation message cleanly and ResubmitDocumentScreen avoids raw field/bracket leakage', (tester) async {
      final sanitized = PhoneNumberUtils.sanitizeErrorMessage(
        'ValidationFailure(message: Request validation failed: [{field: check, messages: [The check cannot be submitted yet]}], code: VALIDATION_FAILED, statusCode: 400)',
      );
      expect(sanitized, 'The check cannot be submitted yet');
      expect(sanitized.contains('[{field:'), isFalse);

      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final origPicker = ImagePickerPlatform.instance;
      final mockPicker = _MockImagePicker();
      final tempImg = _createValidPng('doc.png');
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
        httpClient: _FakeHttp((req) async {
          if (req.url.path == '/api/v1/workers/me/verification/checks/SKILL_CERTIFICATE/documents') {
            return http.Response(
              jsonEncode({
                'documentId': 'doc_sk_1',
                'checkType': 'SKILL_CERTIFICATE',
                'upload': {
                  'url': 'https://storage.example.com/signed/doc_sk_1',
                  'method': 'PUT',
                  'contentType': 'image/png',
                  'maxBytes': 10485760,
                },
              }),
              201,
            );
          }
          if (req.url.host == 'storage.example.com') {
            return http.Response('', 200);
          }
          if (req.url.path == '/api/v1/workers/me/verification/documents/doc_sk_1/confirm') {
            return http.Response('{}', 200);
          }
          if (req.url.path == '/api/v1/workers/me/verification/checks/SKILL_CERTIFICATE/submit') {
            return http.Response(
              jsonEncode({
                'code': 'VALIDATION_FAILED',
                'message': 'Request validation failed: [{field: check, messages: [The check cannot be submitted yet]}]',
              }),
              400,
            );
          }
          return http.Response('{}', 200);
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
              checkType: 'SKILL_CERTIFICATE',
              checkTitle: 'Skill Certificate / License',
              isInitialUpload: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Or choose from photo gallery'));
      await tester.tap(find.text('Or choose from photo gallery'));
      await _pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Upload & Submit'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Upload & Submit'));
      await _pumpWithRealIo(tester);
      await tester.pumpAndSettle();

      expect(find.textContaining('[{field:'), findsNothing);
      expect(find.textContaining('The check cannot be submitted yet'), findsOneWidget);
    });
  });
}
