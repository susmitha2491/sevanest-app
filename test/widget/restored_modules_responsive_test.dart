import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/my_work_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_model.dart';
import 'package:sevanest_worker_app/features/attendance/data/models/attendance_summary_model.dart';
import 'package:sevanest_worker_app/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/screens/attendance_status_screen.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/state/attendance_state.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/bank_account_entity.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_analytics_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_summary_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/wallet_transaction_item_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/withdrawal_models.dart';
import 'package:sevanest_worker_app/features/earnings/data/models/worker_earnings_view_model.dart';
import 'package:sevanest_worker_app/features/earnings/data/repositories/earnings_repository_impl.dart';
import 'package:sevanest_worker_app/features/earnings/domain/repositories/earnings_repository.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/screens/wallet_home_screen.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/worker_home_screen.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/domain/repositories/jobs_repository.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/availability_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_profile_screen.dart'
    as onboarding;
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/ratings/data/repositories/ratings_repository_impl.dart';
import 'package:sevanest_worker_app/features/ratings/domain/repositories/ratings_repository.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/screens/ratings_received_screen.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';

class _TestTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'access-1';

  @override
  Future<String?> getRefreshToken() async => 'refresh-1';

  @override
  Future<String?> getWorkerId() async => 'worker-1';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class _TestDraftStorage implements LocalDraftStorage {
  Map<String, dynamic> _data = {};

  @override
  Future<void> clearOnboardingDraft() async => _data.clear();

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async =>
      Map<String, dynamic>.from(_data);

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<bool> isFirstLaunchCompleted() async => true;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    _data = Map<String, dynamic>.from(draft);
  }

  @override
  Future<void> setFirstLaunchCompleted() async {}

  @override
  Future<void> setPreferredLanguage(String lang) async {}
}

class _StubApiClient extends ApiClient {
  _StubApiClient() : super(tokenStorage: _TestTokenStorage());

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async => <String, dynamic>{'data': <dynamic>[]};
}

class _TestOnboardingRepo implements OnboardingRepository {
  _TestOnboardingRepo(this.draftStorage);

  final LocalDraftStorage draftStorage;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<Map<String, dynamic>?> getDraft() => draftStorage.getOnboardingDraft();

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) =>
      draftStorage.saveOnboardingDraft(draft);

  @override
  Future<void> clearDraft() => draftStorage.clearOnboardingDraft();

  @override
  Future<WorkerProfileModel?> getProfile() async => const WorkerProfileModel(
    id: 'worker-1',
    name: 'Lakshmi Devi',
    mobile: '9876543210',
    onboardingStatus: 'SUBMITTED',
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
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [
    {'id': 'cat-1', 'name': 'Cook', 'description': 'Daily meals'},
    {'id': 'cat-2', 'name': 'Maid', 'description': 'Cleaning & chores'},
  ];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      const [
        {'id': 'area-1', 'name': 'Indiranagar'},
        {'id': 'area-2', 'name': 'Koramangala'},
      ];
}

class _TestJobsRepo implements JobsRepository {
  @override
  Future<List<JobOpportunityModel>> getOpportunities() async => const [];

  @override
  Future<JobOpportunityModel?> getJobDetails(String jobId) async => null;

  @override
  Future<JobOpportunityModel> acceptJob(String jobId) async =>
      throw UnimplementedError();

  @override
  Future<void> declineJob(String jobId, {String? reason}) async {}
}

class _TestWorkBookingRepo implements WorkBookingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<List<WorkBookingModel>> getBookings() async => const [];

  @override
  Future<WorkBookingModel?> getBookingById(String id) async => null;

  @override
  Future<bool> checkIn(String bookingId) async => true;

  @override
  Future<bool> checkOut(String bookingId) async => true;
}

class _TestSupportRepo implements SupportRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<List<SupportCategoryModel>> getCategories() async => const [
    SupportCategoryModel(
      id: 'cat-1',
      code: 'GENERAL',
      name: 'General Query',
      description: 'General support queries',
    ),
  ];

  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async =>
      const [];
}

class _TestNotificationsRepo implements NotificationsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  }) async => const [];

  @override
  Future<int> getUnreadCount() async => 2;
}

class _TestEarningsRepo implements EarningsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<WorkerEarningsViewModel> getEarnings({
    int page = 1,
    int limit = 20,
  }) async => const WorkerEarningsViewModel();

  @override
  Future<WalletSummaryModel> getWalletSummary() async =>
      const WalletSummaryModel(
        availableBalanceMinor: 250000,
        pendingEarningsMinor: 50000,
        totalEarningsMinor: 300000,
        totalPaidMinor: 100000,
        currency: 'INR',
        updatedAt: '2026-11-10T10:00:00Z',
      );

  @override
  Future<List<WorkerBankAccountModel>> listBankAccounts() async => const [];

  @override
  Future<WalletAnalyticsResponse> getWalletAnalytics({
    String period = 'THIS_MONTH',
    String? from,
    String? to,
  }) async => const WalletAnalyticsResponse(
    period: 'THIS_MONTH',
    from: '2026-11-01',
    to: '2026-11-30',
    totalEarningsMinor: 300000,
    completedShiftsCount: 4,
    dailyEarnings: [],
    categoryBreakdown: [],
  );

  @override
  Future<WalletTransactionPageResponse> getWalletTransactions({
    int page = 1,
    int limit = 20,
    String? type,
    String? status,
  }) async => const WalletTransactionPageResponse(data: []);

  @override
  Future<PayoutPageResponse> listPayouts({
    int page = 1,
    int limit = 20,
    String? status,
  }) async => const PayoutPageResponse(data: []);
}

class _TestRatingsRepo implements RatingsRepository {
  @override
  Future<RatingSummaryModel> getRatingSummary() async =>
      const RatingSummaryModel();

  @override
  Future<List<RatingItemModel>> getRatingsList({
    int page = 1,
    int limit = 20,
  }) async => const [];

  @override
  Future<RatingItemModel?> getRatingForBooking(String bookingId) async => null;
}

class _TestAttendanceRepo implements AttendanceRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<List<AttendanceRecordModel>> getAttendanceHistory(
    String bookingId,
  ) async => const [];

  @override
  Future<AttendanceSummaryModel?> getAttendanceSummary(
    String bookingId, {
    String? month,
  }) async => null;
}

class _TestWorkProfileRepo implements WorkProfileRepository {
  @override
  Future<WorkProfileModel> getWorkProfile() async => const WorkProfileModel(
    name: 'Lakshmi Devi',
    categoryIds: ['cat-1'],
    categoryNames: ['Cook'],
    experienceYears: 4,
    languages: ['Hindi', 'Kannada'],
    areaIds: ['area-1'],
    areaNames: ['Indiranagar'],
    expectedSalary: 16000,
    timeWindows: [],
    engagementPreference: 'FULL_TIME',
  );

  @override
  Future<void> updateAvailability({
    required String engagementPreference,
    required List<String> areaIds,
    required List<Map<String, dynamic>> timeWindows,
  }) async {}

  @override
  Future<void> updateProfile({
    required int experienceYears,
    required List<String> languages,
    required int expectedSalary,
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => const [
    {'id': 'area-1', 'name': 'Indiranagar'},
    {'id': 'area-2', 'name': 'Koramangala'},
  ];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [
    {'id': 'cat-1', 'name': 'Cook'},
    {'id': 'cat-2', 'name': 'Maid'},
  ];
}

Future<void> _pumpAcrossDevice({
  required WidgetTester tester,
  required Widget child,
  required Size size,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final capturedErrors = <FlutterErrorDetails>[];
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    capturedErrors.add(details);
  };

  final tokenStorage = _TestTokenStorage();
  final draftStorage = _TestDraftStorage();

  try {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(tokenStorage),
          draftStorageProvider.overrideWithValue(draftStorage),
          apiClientProvider.overrideWithValue(_StubApiClient()),
          onboardingRepositoryProvider.overrideWithValue(
            _TestOnboardingRepo(draftStorage),
          ),
          jobsRepositoryProvider.overrideWithValue(_TestJobsRepo()),
          workBookingRepositoryProvider.overrideWithValue(
            _TestWorkBookingRepo(),
          ),
          supportRepositoryProvider.overrideWithValue(_TestSupportRepo()),
          notificationsRepositoryProvider.overrideWithValue(
            _TestNotificationsRepo(),
          ),
          earningsRepositoryProvider.overrideWithValue(_TestEarningsRepo()),
          ratingsRepositoryProvider.overrideWithValue(_TestRatingsRepo()),
          attendanceRepositoryProvider.overrideWithValue(
            _TestAttendanceRepo(),
          ),
          workProfileRepositoryProvider.overrideWithValue(
            _TestWorkProfileRepo(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: widget!,
          ),
          home: child,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  } finally {
    FlutterError.onError = originalOnError;
  }

  expect(tester.takeException(), isNull);
  expect(
    capturedErrors,
    isEmpty,
    reason:
        'Unexpected Flutter/layout error at ${size.width}x${size.height} '
        'scale=$textScale:\n'
        '${capturedErrors.map((e) => e.exceptionAsString()).join('\n')}',
  );
}

void main() {
  const deviceProfiles = <(String, Size, double)>[
    ('Compact 320dp 1.0x', Size(320, 568), 1.0),
    ('Compact 320dp 1.5x', Size(320, 568), 1.5),
    ('Compact 320dp 1.8x', Size(320, 568), 1.8),
    ('Narrow 340dp 1.3x', Size(340, 844), 1.3),
    ('Standard 360dp 1.0x', Size(360, 800), 1.0),
    ('Large 430dp 1.5x', Size(430, 932), 1.5),
    ('Tablet 800dp 1.0x', Size(800, 1024), 1.0),
  ];

  final screens = <(String, Widget Function())>[
    (
      'OnboardingWorkProfileScreen',
      () => const onboarding.OnboardingWorkProfileScreen(),
    ),
    ('WorkPreferencesScreen', () => const WorkPreferencesScreen()),
    ('AvailabilityScreen', () => const AvailabilityScreen()),
    ('KycUploadScreen', () => const KycUploadScreen()),
    ('MyWorkScreen', () => const MyWorkScreen()),
    ('SupportScreen', () => const SupportScreen()),
    ('WalletHomeScreen', () => const WalletHomeScreen()),
    ('RatingsReceivedScreen', () => const RatingsReceivedScreen()),
    ('NotificationInboxScreen', () => const NotificationInboxScreen()),
    ('AttendanceStatusScreen', () => const AttendanceStatusScreen()),
    ('WorkerHomeScreen', () => const WorkerHomeScreen()),
  ];

  group('Restored Feature Modules Responsive Zero-Overflow Audit', () {
    for (final (screenName, builder) in screens) {
      for (final (profileName, size, scale) in deviceProfiles) {
        testWidgets('$screenName has zero overflow on $profileName', (
          tester,
        ) async {
          await _pumpAcrossDevice(
            tester: tester,
            child: builder(),
            size: size,
            textScale: scale,
          );
        });
      }
    }
  });
}
