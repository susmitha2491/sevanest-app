import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/constants/category_engagement_config.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/profile_tab_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_profile_screen.dart'
    as onboarding;
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/ratings/data/repositories/ratings_repository_impl.dart';
import 'package:sevanest_worker_app/features/ratings/domain/repositories/ratings_repository.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_message_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/domain/entities/kyc_document_category.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';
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

class _TestAuthNotifier extends AuthNotifier {
  _TestAuthNotifier(this._initial);
  final AuthState _initial;
  @override
  AuthState build() => _initial;
}

class _FakeWorkProfileRepo implements WorkProfileRepository {
  _FakeWorkProfileRepo({
    required this.profile,
    this.categories = const [],
    this.areas = const [],
  });

  WorkProfileModel profile;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> areas;
  int updateProfileCalls = 0;
  int updateAvailabilityCalls = 0;
  List<String>? lastLanguages;
  int? lastSalary;

  @override
  Future<WorkProfileModel> getWorkProfile() async => profile;
  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => categories;
  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => areas;
  @override
  Future<void> updateRoles(List<String> categoryIds) async {
    profile = profile.copyWith(categoryIds: categoryIds);
  }
  @override
  Future<void> updateAvailability({
    required String engagementPreference,
    required List<String> areaIds,
    required List<Map<String, dynamic>> timeWindows,
  }) async {
    updateAvailabilityCalls++;
    profile = profile.copyWith(
      engagementPreference: engagementPreference,
      areaIds: areaIds,
      timeWindows: timeWindows,
    );
  }
  @override
  Future<void> updateProfile({
    required int experienceYears,
    required List<String> languages,
    required int expectedSalary,
  }) async {
    updateProfileCalls++;
    lastLanguages = languages;
    lastSalary = expectedSalary;
    profile = profile.copyWith(
      experienceYears: experienceYears,
      languages: languages,
      expectedSalary: expectedSalary,
    );
  }
}

class _FakeSupportRepo implements SupportRepository {
  int createTicketCalls = 0;
  String? lastSubject;
  String? lastDescription;

  @override
  Future<SupportTicketModel> createTicket({
    required String category,
    String? subject,
    required String description,
    String? bookingReference,
  }) async {
    createTicketCalls++;
    lastSubject = subject;
    lastDescription = description;
    return SupportTicketModel(
      id: 'TKT-1001',
      category: category,
      subject: subject ?? '',
      description: description,
      status: 'OPEN',
      createdAt: '2026-12-01T00:00:00Z',
    );
  }

  @override
  Future<List<SupportCategoryModel>> getCategories() async => const [];
  @override
  Future<SupportTicketModel?> getTicketById(String id) async => null;
  @override
  Future<List<SupportTicketMessageModel>> getTicketMessages(String ticketId) async => const [];
  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async => const [];
  @override
  Future<SupportTicketMessageModel> postTicketMessage(String ticketId, String body) async =>
      throw UnimplementedError();
}

class _FakeRatingsRepo implements RatingsRepository {
  @override
  Future<RatingItemModel?> getRatingForBooking(String bookingId) async => null;
  @override
  Future<RatingSummaryModel> getRatingSummary() async => const RatingSummaryModel();
  @override
  Future<List<RatingItemModel>> getRatingsList({int page = 1, int limit = 20}) async => const [];
}

class _FakeBookingRepo implements WorkBookingRepository {
  @override
  void clearCache() {}
  @override
  Future<WorkBookingModel> cancelBooking(String bookingId, {required String reason}) async =>
      throw UnimplementedError();
  @override
  Future<bool> checkIn(String bookingId) async => true;
  @override
  Future<bool> checkOut(String bookingId) async => true;
  @override
  Future<WorkBookingModel> completeBooking(String bookingId) async => throw UnimplementedError();
  @override
  Future<WorkBookingModel?> getBookingById(String id) async => null;
  @override
  Future<List<WorkBookingModel>> getBookings() async => const [];
  @override
  Future<WorkBookingModel> proposeSlot(String bookingId, {required String proposedAt, String? note}) async =>
      throw UnimplementedError();
}

OnboardingRepositoryImpl _onboardingRepoFor(
  _MemDraftStorage draft,
  Future<http.Response> Function(http.BaseRequest) handler,
) {
  final ts = _MemTokenStorage();
  final client = ApiClient(tokenStorage: ts, httpClient: _FakeHttp(handler));
  return OnboardingRepositoryImpl(apiClient: client, draftStorage: draft);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BUG-45: Worker Profile details (address, location, mobile) & mobile change workflow', () {
    testWidgets('Displays address, location, mobile on ProfileTabScreen and submits real support ticket for mobile change', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = _MemDraftStorage();
      final obRepo = _onboardingRepoFor(draft, (req) async {
        if (req.url.path == '/api/v1/workers/me') {
          return http.Response(
            jsonEncode({
              'id': 'w_1',
              'name': 'Lakshmi Devi',
              'mobile': '+919876543210',
              'onboardingStatus': 'SUBMITTED',
              'address': {
                'line': 'Flat 204, Sri Sai Residency',
                'area': 'Madhapur',
                'city': 'Hyderabad',
                'pincode': '500081',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path == '/api/v1/workers/me/verification') {
          return http.Response(
            jsonEncode({'level': 'VERIFIED', 'applicationStatus': 'VERIFIED', 'checks': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 200, headers: {'content-type': 'application/json'});
      });

      final supportRepo = _FakeSupportRepo();
      final wpRepo = _FakeWorkProfileRepo(
        profile: const WorkProfileModel(id: 'w_1', name: 'Lakshmi Devi', areaNames: ['Madhapur']),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            draftStorageProvider.overrideWithValue(draft),
            onboardingRepositoryProvider.overrideWithValue(obRepo),
            workProfileRepositoryProvider.overrideWithValue(wpRepo),
            supportRepositoryProvider.overrideWithValue(supportRepo),
            ratingsRepositoryProvider.overrideWithValue(_FakeRatingsRepo()),
            workBookingRepositoryProvider.overrideWithValue(_FakeBookingRepo()),
            authStateProvider.overrideWith(
              () => _TestAuthNotifier(
                const AuthState(
                  status: AuthStatus.authenticated,
                  session: AuthSession(
                    accessToken: 'a',
                    refreshToken: 'r',
                    workerId: 'w_1',
                    mobile: '+919876543210',
                  ),
                ),
              ),
            ),
          ],
          child: const MaterialApp(home: ProfileTabScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Mobile (no double +91), Location, and Full Address are visible
      expect(find.text('+91 9876543210'), findsOneWidget);
      expect(find.text('+91 +919876543210'), findsNothing);
      expect(find.text('Madhapur, Hyderabad'), findsOneWidget);
      expect(find.text('Flat 204, Sri Sai Residency, Madhapur, Hyderabad, 500081'), findsOneWidget);

      // Open Change Mobile dialog and submit a valid new mobile number
      await tester.tap(find.byKey(const Key('changeMobileButton')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('newMobileRequestField')), '9123456789');
      await tester.enterText(find.byKey(const Key('updateRequestReasonField')), 'Changed SIM card');
      await tester.tap(find.byKey(const Key('submitMobileUpdateRequestButton')));
      await tester.pumpAndSettle();

      expect(supportRepo.createTicketCalls, 1);
      expect(supportRepo.lastSubject, 'Mobile Number Change Request');
      expect(supportRepo.lastDescription, contains('9123456789'));
      expect(find.textContaining('TKT-1001'), findsOneWidget);
    });
  });

  group('BUG-46: Service Categories & Category-Specific PRD Engagement Options', () {
    test('CategoryEngagementConfig.resolveMany handles multiple roles and backend engagements', () {
      final combined = CategoryEngagementConfig.resolveMany(
        const ['Driver', 'Cook'],
      );
      expect(
        combined.allowedEngagements.map((e) => e.label).toList(),
        ['Hourly', 'Daily', 'Monthly', 'Part-time'],
      );

      final fromBackend = CategoryEngagementConfig.resolveMany(
        const ['cat-baby'],
        backendCategories: const [
          {
            'id': 'cat-baby',
            'name': 'Babysitter',
            'allowedEngagements': ['HOURLY', 'FULL_TIME'],
          }
        ],
      );
      expect(
        fromBackend.allowedEngagements.map((e) => e.label).toList(),
        ['Hourly', 'Full-time'],
      );
    });

    testWidgets('OnboardingWorkProfileScreen fallback shows exact 6 PRD categories', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = _MemDraftStorage();
      final obRepo = _onboardingRepoFor(draft, (req) async {
        return http.Response('{"data": []}', 200, headers: {'content-type': 'application/json'});
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            draftStorageProvider.overrideWithValue(draft),
            onboardingRepositoryProvider.overrideWithValue(obRepo),
          ],
          child: const MaterialApp(home: onboarding.OnboardingWorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('House Maid'), findsOneWidget);
      expect(find.text('Driver'), findsOneWidget);
      expect(find.text('Cook'), findsOneWidget);
      expect(find.text('Babysitter'), findsOneWidget);
      expect(find.text('Elderly Care Helper'), findsOneWidget);
      expect(find.text('Cleaning Helper'), findsOneWidget);
      expect(find.text('Gardener'), findsNothing);
    });

    testWidgets('WorkPreferencesScreen resolves Babysitter category ID via backend catalog to Hourly & Full-time', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = _MemDraftStorage({'roleCategoryIds': ['uuid-babysitter']});
      final obRepo = _onboardingRepoFor(draft, (req) async {
        if (req.url.path == '/api/v1/service-categories') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 'uuid-babysitter',
                  'name': 'Babysitter',
                  'allowedEngagements': ['HOURLY', 'FULL_TIME'],
                }
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({'data': [{'id': 'a1', 'name': 'Madhapur'}]}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final container = ProviderContainer(
        overrides: [
          draftStorageProvider.overrideWithValue(draft),
          onboardingRepositoryProvider.overrideWithValue(obRepo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(onboardingStateProvider.notifier).loadInitialProgress();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: WorkPreferencesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Engagement type — Babysitter'), findsOneWidget);
      expect(find.text('Hourly'), findsOneWidget);
      expect(find.text('Full-time'), findsOneWidget);
      expect(find.text('Live-in'), findsNothing);
    });
  });

  group('BUG-47, BUG-48, BUG-49: WorkProfileScreen dirty state and save confirmation', () {
    testWidgets('BUG-47 & BUG-48: Editing only language and salary (with null backend salaryPeriod) enables Save Details and shows confirmation', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeWorkProfileRepo(
        profile: const WorkProfileModel(
          id: 'w_1',
          name: 'Ravi Kumar',
          languages: ['English'],
          expectedSalary: 15000,
          salaryPeriod: null, // Backend GET /workers/me omits salaryPeriod
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workProfileRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final editBtn = find.byKey(const Key('edit_Languages_&_Fixing_Charge'));
      await tester.ensureVisible(editBtn);
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      final saveBtnFinder = find.byKey(const Key('saveDetailsButton'));
      expect(tester.widget<ElevatedButton>(saveBtnFinder).onPressed, isNull);

      // Edit ONLY language and salary without touching Charge Basis
      await tester.tap(find.text('Hindi'));
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(saveBtnFinder).onPressed, isNotNull);

      await tester.enterText(find.byType(TextFormField), '20000');
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(saveBtnFinder).onPressed, isNotNull);

      await tester.ensureVisible(saveBtnFinder);
      await tester.tap(saveBtnFinder);
      await tester.pumpAndSettle();

      expect(repo.updateProfileCalls, 1);
      expect(repo.lastLanguages, containsAll(['English', 'Hindi']));
      expect(repo.lastSalary, 20000);
      expect(find.text('Languages and fixing charge updated successfully.'), findsOneWidget);
    });

    testWidgets('BUG-49: Save Preferences is disabled initially and enables only on actual edit', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeWorkProfileRepo(
        profile: const WorkProfileModel(
          id: 'w_1',
          name: 'Ravi Kumar',
          categoryNames: ['House Maid'],
          areaIds: ['a1'],
          areaNames: ['Madhapur'],
          engagementPreference: 'FULL_TIME',
        ),
        areas: const [
          {'id': 'a1', 'name': 'Madhapur'},
          {'id': 'a2', 'name': 'Kondapur'},
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workProfileRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final editBtn = find.byKey(const Key('edit_Work_Areas_&_Schedule'));
      await tester.ensureVisible(editBtn);
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      final savePrefFinder = find.byKey(const Key('savePreferencesButton'));
      expect(tester.widget<ElevatedButton>(savePrefFinder).onPressed, isNull);

      // Tapping disabled button does not save or show confirmation
      await tester.tap(savePrefFinder, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(repo.updateAvailabilityCalls, 0);
      expect(find.textContaining('updated successfully'), findsNothing);

      // Selecting Kondapur enables Save Preferences; deselecting reverts to disabled
      await tester.tap(find.text('Kondapur'));
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(savePrefFinder).onPressed, isNotNull);

      await tester.tap(find.text('Kondapur'));
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(savePrefFinder).onPressed, isNull);

      // Changing Engagement Type enables Save Preferences and saves
      await tester.tap(find.text('Part-time'));
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(savePrefFinder).onPressed, isNotNull);

      await tester.tap(savePrefFinder);
      await tester.pumpAndSettle();
      expect(repo.updateAvailabilityCalls, 1);
      expect(find.text('Work preferences and areas updated successfully'), findsOneWidget);
    });
  });

  group('BUG-50: Optional document status label, backend truth & upload action', () {
    test('KycCategoryConfig marks unuploaded optional docs as Optional and ignores local file paths', () {
      const optionalSkill = KycCategoryConfig(
        type: KycCategoryType.skill,
        checkType: 'SKILL_CERTIFICATE',
        title: 'Skill Certificate / License',
        defaultSubtitle: 'Professional Qualification',
        icon: Icons.card_membership_rounded,
        isMandatory: false,
        isFileBased: true,
        aliases: ['SKILL_CERTIFICATE'],
      );

      // Even if a local file path is saved in draft, backend NOT_SUBMITTED => Optional (never Submitted)
      final status = optionalSkill.evaluateStatus(
        statusModel: const VerificationStatusModel(
          level: 'IN_PROGRESS',
          checks: [
            CheckViewModel(
              checkType: 'SKILL_CERTIFICATE',
              status: 'NOT_SUBMITTED',
              required: false,
            ),
          ],
        ),
        draft: {'skillCertPath': '/tmp/local_cert.pdf'},
      );
      expect(status.statusLabel, 'Optional');
      expect(status.isSubmitted, isFalse);
    });

    testWidgets('DocumentsVerificationScreen displays Optional badge and Upload Optional Document button', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = _MemDraftStorage({'skillCertPath': '/tmp/local_only.pdf'});
      final obRepo = _onboardingRepoFor(draft, (req) async {
        if (req.url.path == '/api/v1/workers/me') {
          return http.Response(
            jsonEncode({'id': 'w_1', 'name': 'Ravi', 'onboardingStatus': 'SUBMITTED'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path == '/api/v1/workers/me/verification') {
          return http.Response(
            jsonEncode({
              'level': 'IN_PROGRESS',
              'applicationStatus': 'IN_REVIEW',
              'checks': [
                {'checkType': 'IDENTITY', 'status': 'APPROVED', 'required': true, 'documents': []},
                {'checkType': 'ADDRESS', 'status': 'SUBMITTED', 'required': true, 'documents': []},
                {'checkType': 'PREVIOUS_EMPLOYMENT', 'status': 'NOT_SUBMITTED', 'required': false, 'documents': []},
                {'checkType': 'SKILL_CERTIFICATE', 'status': 'NOT_SUBMITTED', 'required': false, 'documents': []},
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 200, headers: {'content-type': 'application/json'});
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            draftStorageProvider.overrideWithValue(draft),
            onboardingRepositoryProvider.overrideWithValue(obRepo),
          ],
          child: const MaterialApp(home: DocumentsVerificationScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Optional'), findsNWidgets(2));
      expect(find.byKey(const Key('uploadDoc_SKILL_CERTIFICATE')), findsOneWidget);
      expect(find.byKey(const Key('uploadDoc_PREVIOUS_EMPLOYMENT')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('uploadDoc_SKILL_CERTIFICATE')));
      await tester.tap(find.byKey(const Key('uploadDoc_SKILL_CERTIFICATE')));
      await tester.pumpAndSettle();

      expect(find.byType(ResubmitDocumentScreen), findsOneWidget);
      expect(find.text('Upload Skill Certificate / License'), findsOneWidget);
      expect(find.byKey(const Key('pickOptionalPdfButton')), findsOneWidget);
    });
  });
}
