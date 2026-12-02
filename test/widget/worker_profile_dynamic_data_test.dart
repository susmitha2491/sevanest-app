import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/models/user_session_model.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/profile_tab_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/ratings/data/repositories/ratings_repository_impl.dart';
import 'package:sevanest_worker_app/features/ratings/domain/repositories/ratings_repository.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/state/ratings_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/state/work_profile_state.dart';

class TestAuthNotifier extends AuthNotifier {
  final AuthState initialState;
  TestAuthNotifier(this.initialState);

  @override
  AuthState build() => initialState;
}

// Test Mock Repositories
class MockTestOnboardingRepo implements OnboardingRepository {
  WorkerProfileModel? profile;
  VerificationStatusModel? verificationStatus;

  MockTestOnboardingRepo({this.profile, this.verificationStatus});

  @override
  Future<WorkerProfileModel?> getProfile() async => profile;

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      verificationStatus ??
      const VerificationStatusModel(
        level: 'VERIFIED',
        applicationStatus: 'VERIFIED',
      );

  @override
  Future<Map<String, dynamic>?> getDraft() async => null;

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async {}

  @override
  Future<void> clearDraft() async {}

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {}

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {}

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {}

  @override
  Future<void> confirmDocumentUpload(String documentId) async {}

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {}

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async => [];

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(
    String categoryId,
  ) async => null;

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async => null;

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {}

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async =>
      profile ?? const WorkerProfileModel(name: 'Worker');
}

class MockTestWorkProfileRepo implements WorkProfileRepository {
  WorkProfileModel profile;

  MockTestWorkProfileRepo({this.profile = const WorkProfileModel()});

  @override
  Future<WorkProfileModel> getWorkProfile() async => profile;

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => [];

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => [];

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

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
}

class MockTestRatingsRepo implements RatingsRepository {
  RatingSummaryModel summary;

  MockTestRatingsRepo({this.summary = const RatingSummaryModel()});

  @override
  Future<RatingSummaryModel> getRatingSummary() async => summary;

  @override
  Future<List<RatingItemModel>> getRatingsList({
    int page = 1,
    int limit = 20,
  }) async => [];

  @override
  Future<RatingItemModel?> getRatingForBooking(String bookingId) async => null;
}

class MockTestWorkBookingRepo implements WorkBookingRepository {
  List<WorkBookingModel> bookings;

  MockTestWorkBookingRepo({this.bookings = const []});

  @override
  Future<List<WorkBookingModel>> getBookings() async => bookings;

  @override
  Future<WorkBookingModel?> getBookingById(String id) async => null;

  @override
  Future<bool> checkIn(String bookingId) async => true;

  @override
  Future<bool> checkOut(String bookingId) async => true;

  @override
  Future<WorkBookingModel> completeBooking(String bookingId) async =>
      throw UnimplementedError();

  @override
  Future<WorkBookingModel> cancelBooking(
    String bookingId, {
    required String reason,
  }) async =>
      throw UnimplementedError();

  @override
  Future<WorkBookingModel> proposeSlot(
    String bookingId, {
    required String proposedAt,
    String? note,
  }) async =>
      throw UnimplementedError();

  @override
  void clearCache() {
    bookings = [];
  }
}

class MockTestTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'test-token';

  @override
  Future<String?> getRefreshToken() async => 'test-refresh';

  @override
  Future<String?> getWorkerId() async => 'w-1';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class MockTestDraftStorage implements LocalDraftStorage {
  @override
  Future<void> clearOnboardingDraft() async {}

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => null;

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {}

  @override
  Future<void> setPreferredLanguage(String lang) async {}

  bool firstLaunchCompleted = false;

  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunchCompleted;

  @override
  Future<void> setFirstLaunchCompleted() async => firstLaunchCompleted = true;
}

class MockTestAuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<void> requestOtp({required String mobile}) async {}

  @override
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
  }) async =>
      const AuthSession(accessToken: 'a', refreshToken: 'r');

  @override
  Future<List<UserSessionModel>> listSessions() async => [];

  @override
  Future<void> revokeSession(String sessionId) async {}
}

void main() {
  group('DisplayFormatters Character and Currency Encoding Tests', () {
    test('formatCurrency formats Indian Rupee correctly without mojibake', () {
      expect(DisplayFormatters.formatCurrency(28400), '₹28,400');
      expect(DisplayFormatters.formatCurrency(12000), '₹12,000');
      expect(DisplayFormatters.formatCurrency(125000), '₹1,25,000');
      expect(DisplayFormatters.formatCurrency(0), '₹0');
      expect(DisplayFormatters.formatCurrency(null), '₹0');

      // Verify no corrupted characters
      expect(DisplayFormatters.formatCurrency(28400).contains('â'), isFalse);
      expect(DisplayFormatters.formatCurrency(28400).startsWith('₹'), isTrue);
    });

    test('formatCurrencyCompact formats compact Indian notation correctly', () {
      expect(DisplayFormatters.formatCurrencyCompact(28400), '₹28.4K');
      expect(DisplayFormatters.formatCurrencyCompact(12000), '₹12K');
      expect(DisplayFormatters.formatCurrencyCompact(9500), '₹9.5K');
      expect(DisplayFormatters.formatCurrencyCompact(150000), '₹1.5L');
      expect(DisplayFormatters.formatCurrencyCompact(0), '₹0');
      expect(DisplayFormatters.formatCurrencyCompact(null), '₹0');

      // Verify no corrupted characters
      expect(
        DisplayFormatters.formatCurrencyCompact(28400).contains('â'),
        isFalse,
      );
      expect(
        DisplayFormatters.formatCurrencyCompact(28400).startsWith('₹'),
        isTrue,
      );
    });

    test('formatRating formats ratings with clean star symbol', () {
      expect(DisplayFormatters.formatRating(4.9), '4.9 ★');
      expect(DisplayFormatters.formatRating(4.2), '4.2 ★');
      expect(DisplayFormatters.formatRating(5.0), '5.0 ★');
      expect(DisplayFormatters.formatRating(0.0), '0.0 ★');
      expect(DisplayFormatters.formatRating(null), '0.0 ★');

      // Verify no corrupted characters
      expect(DisplayFormatters.formatRating(4.9).contains('â'), isFalse);
      expect(DisplayFormatters.formatRating(4.9).contains('★'), isTrue);
    });
  });

  group('Worker Profile Dynamic Data & Account Isolation Tests', () {
    testWidgets(
      'Account A (Ananya Sharma) renders Account A details and no mojibake',
      (tester) async {
        final mockOb = MockTestOnboardingRepo(
          profile: const WorkerProfileModel(
            id: 'worker-001',
            name: 'Ananya Sharma',
            applicationReference: 'SEVA11223344',
            createdAt: '2024-03-15T10:00:00Z',
            status: 'VERIFIED',
            emergencyContact: EmergencyContactModel(
              name: 'Sunil Sharma',
              mobile: '9876543210',
            ),
          ),
          verificationStatus: const VerificationStatusModel(
            level: 'VERIFIED',
            applicationStatus: 'VERIFIED',
          ),
        );

        final mockWorkProfile = MockTestWorkProfileRepo(
          profile: const WorkProfileModel(
            id: 'worker-001',
            name: 'Ananya Sharma',
            categoryNames: ['Elder Care Companion'],
            areaNames: ['Banjara Hills'],
            expectedSalary: 18000,
            engagementPreference: 'FULL_TIME',
            createdAt: '2024-03-15T10:00:00Z',
          ),
        );

        final mockRatings = MockTestRatingsRepo(
          summary: const RatingSummaryModel(
            overallScore: 4.9,
            totalReviews: 24,
            punctualityPct: 99,
          ),
        );

        final mockBookings = MockTestWorkBookingRepo(
          bookings: List.generate(
            12,
            (i) => WorkBookingModel(
              id: 'bk-$i',
              referenceId: '#BK-$i',
              title: 'Elder Care',
              customerName: 'Client $i',
              area: 'Banjara Hills',
              scheduleTime: '08:00 AM - 04:00 PM',
              dateDescription: 'Past',
              monthlyRetainer: 1500,
              status: 'COMPLETED',
            ),
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(mockOb),
              workProfileRepositoryProvider.overrideWithValue(mockWorkProfile),
              ratingsRepositoryProvider.overrideWithValue(mockRatings),
              workBookingRepositoryProvider.overrideWithValue(mockBookings),
              authStateProvider.overrideWith(
                () => TestAuthNotifier(
                  const AuthState(
                    status: AuthStatus.authenticated,
                    session: AuthSession(
                      accessToken: 'token-a',
                      refreshToken: 'refresh-a',
                      workerId: 'worker-001',
                      mobile: '9888877777',
                    ),
                  ),
                ),
              ),
            ],
            child: const MaterialApp(home: ProfileTabScreen()),
          ),
        );

        // Wait for post-frame async data load
        await tester.pumpAndSettle();

        // 1. Verify Account A's name is rendered dynamically
        expect(find.text('Ananya Sharma'), findsOneWidget);
        // Verify hardcoded "Lakshmi Parvathi" is NOT shown
        expect(find.text('Lakshmi Parvathi'), findsNothing);

        // 2. Verify Account A's ID & joined date
        expect(find.text('SEVA11223344 • Joined Mar 2024'), findsOneWidget);
        expect(find.textContaining('SN-W-8492'), findsNothing);

        // 3. Verify Account A's category pill
        expect(find.text('Elder Care Companion'), findsWidgets);
        expect(find.text('Cook & Kitchen Helper'), findsNothing);

        // 4. Verify Account A's metrics
        // Shifts Done: 12 completed bookings
        expect(find.text('12'), findsOneWidget);
        expect(find.text('142'), findsNothing);

        // Rating: 4.9 ★
        expect(find.text('4.9 ★'), findsWidgets);

        // On-Time: 99%
        expect(find.text('99%'), findsOneWidget);

        // Payout metric temporarily removed per requirement
        expect(find.text('May Payout'), findsNothing);
        expect(find.textContaining('28.4k'), findsNothing);

        // 5. Verify emergency contact
        expect(
          find.text('Sunil Sharma • +91 9876543210'),
          findsOneWidget,
        );
        expect(find.textContaining('Ramesh P.'), findsNothing);

        // 6. Verify NO corrupted characters anywhere on screen
        final allTextWidgets = tester.widgetList<Text>(find.byType(Text));
        for (final textWidget in allTextWidgets) {
          final data = textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
          expect(
            data.contains('â'),
            isFalse,
            reason: 'Text widget contains mojibake: "$data"',
          );
        }
      },
    );

    testWidgets(
      'Account B (Rajesh Kumar) renders its own details without data from Account A',
      (tester) async {
        final mockObB = MockTestOnboardingRepo(
          profile: const WorkerProfileModel(
            id: 'worker-002',
            name: 'Rajesh Kumar',
            applicationReference: 'SEVA99887766',
            createdAt: '2025-01-10T10:00:00Z',
            status: 'VERIFIED',
            emergencyContact: EmergencyContactModel(
              name: 'Kavita Kumar',
              mobile: '9123456780',
            ),
          ),
          verificationStatus: const VerificationStatusModel(
            level: 'VERIFIED',
            applicationStatus: 'VERIFIED',
          ),
        );

        final mockWorkProfileB = MockTestWorkProfileRepo(
          profile: const WorkProfileModel(
            id: 'worker-002',
            name: 'Rajesh Kumar',
            categoryNames: ['Housekeeping', 'Cook'],
            areaNames: ['Madhapur'],
            expectedSalary: 14000,
            engagementPreference: 'PART_TIME',
            createdAt: '2025-01-10T10:00:00Z',
          ),
        );

        final mockRatingsB = MockTestRatingsRepo(
          summary: const RatingSummaryModel(
            overallScore: 4.2,
            totalReviews: 8,
            punctualityPct: 94,
          ),
        );

        final mockBookingsB = MockTestWorkBookingRepo(
          bookings: List.generate(
            5,
            (i) => WorkBookingModel(
              id: 'bk-b-$i',
              referenceId: '#BK-B-$i',
              title: 'Housekeeping',
              customerName: 'Client $i',
              area: 'Madhapur',
              scheduleTime: '09:00 AM - 01:00 PM',
              dateDescription: 'Past',
              monthlyRetainer: 1900,
              status: 'COMPLETED',
            ),
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(mockObB),
              workProfileRepositoryProvider.overrideWithValue(mockWorkProfileB),
              ratingsRepositoryProvider.overrideWithValue(mockRatingsB),
              workBookingRepositoryProvider.overrideWithValue(mockBookingsB),
              authStateProvider.overrideWith(
                () => TestAuthNotifier(
                  const AuthState(
                    status: AuthStatus.authenticated,
                    session: AuthSession(
                      accessToken: 'token-b',
                      refreshToken: 'refresh-b',
                      workerId: 'worker-002',
                      mobile: '9777766666',
                    ),
                  ),
                ),
              ),
            ],
            child: const MaterialApp(home: ProfileTabScreen()),
          ),
        );

        await tester.pumpAndSettle();

        // 1. Verify Account B's name is rendered dynamically
        expect(find.text('Rajesh Kumar'), findsOneWidget);
        expect(find.text('Lakshmi Parvathi'), findsNothing);
        expect(find.text('Ananya Sharma'), findsNothing);

        // 2. Verify Account B's ID & joined date
        expect(find.text('SEVA99887766 • Joined Jan 2025'), findsOneWidget);

        // 3. Verify Account B's category pills
        expect(find.text('Housekeeping'), findsWidgets);
        expect(find.text('Cook'), findsWidgets);

        // 4. Verify Account B's metrics
        // Shifts Done: 5 completed bookings
        expect(find.text('5'), findsOneWidget);

        // Rating: 4.2 ★
        expect(find.text('4.2 ★'), findsWidgets);

        // On-Time: 94%
        expect(find.text('94%'), findsOneWidget);

        // Payout metric temporarily removed per requirement
        expect(find.text('May Payout'), findsNothing);

        // 5. Verify emergency contact
        expect(
          find.text('Kavita Kumar • +91 9123456780'),
          findsOneWidget,
        );

        // 6. Verify NO corrupted characters anywhere on screen
        final allTextWidgets = tester.widgetList<Text>(find.byType(Text));
        for (final textWidget in allTextWidgets) {
          final data = textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
          expect(
            data.contains('â'),
            isFalse,
            reason: 'Text widget contains mojibake: "$data"',
          );
        }
      },
    );

    testWidgets(
      'Newly registered worker with 0 reviews renders clean empty state without fake numbers',
      (tester) async {
        final mockObNew = MockTestOnboardingRepo(
          profile: const WorkerProfileModel(
            id: 'worker-new',
            name: 'Pooja Reddy',
            applicationReference: 'SEVA55443322',
            createdAt: '2026-10-01T10:00:00Z',
            status: 'IN_REVIEW',
          ),
          verificationStatus: const VerificationStatusModel(
            level: 'IN_PROGRESS',
            applicationStatus: 'UNDER_REVIEW',
          ),
        );

        final mockWorkProfileNew = MockTestWorkProfileRepo(
          profile: const WorkProfileModel(
            id: 'worker-new',
            name: 'Pooja Reddy',
            categoryNames: [],
            areaNames: [],
            expectedSalary: 0,
            createdAt: '2026-10-01T10:00:00Z',
          ),
        );

        final mockRatingsNew = MockTestRatingsRepo(
          summary: const RatingSummaryModel(
            overallScore: 0.0,
            totalReviews: 0,
            punctualityPct: 0,
          ),
        );

        final mockBookingsNew = MockTestWorkBookingRepo(bookings: []);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(mockObNew),
              workProfileRepositoryProvider.overrideWithValue(mockWorkProfileNew),
              ratingsRepositoryProvider.overrideWithValue(mockRatingsNew),
              workBookingRepositoryProvider.overrideWithValue(mockBookingsNew),
              authStateProvider.overrideWith(
                () => TestAuthNotifier(
                  const AuthState(
                    status: AuthStatus.authenticated,
                    session: AuthSession(
                      accessToken: 'token-new',
                      refreshToken: 'refresh-new',
                      workerId: 'worker-new',
                      mobile: '9555544444',
                    ),
                  ),
                ),
              ),
            ],
            child: const MaterialApp(home: ProfileTabScreen()),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Pooja Reddy'), findsOneWidget);
        // Shifts Done: 0
        expect(find.text('0'), findsOneWidget);
        // Rating: New ★
        expect(find.text('New ★'), findsOneWidget);
        // Payout metric temporarily removed per requirement
        expect(find.text('May Payout'), findsNothing);
        // Categories placeholder
        expect(find.text('Services Pending Setup'), findsOneWidget);
        // Ratings subtitle
        expect(find.text('No client reviews yet'), findsOneWidget);

        // Verification pill
        expect(find.text('Under Review'), findsOneWidget);

        // Retainer: Not specified
        expect(find.text('Not specified'), findsWidgets);
      },
    );

    test(
      'Logging out clears worker-scoped data so state does not leak to next user',
      () async {
        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(MockTestTokenStorage()),
            draftStorageProvider.overrideWithValue(MockTestDraftStorage()),
            authRepositoryProvider.overrideWithValue(MockTestAuthRepo()),
            onboardingRepositoryProvider.overrideWithValue(
              MockTestOnboardingRepo(
                profile: const WorkerProfileModel(
                  id: 'w-1',
                  name: 'Worker 1',
                  applicationReference: 'SEVA11111111',
                ),
              ),
            ),
            workProfileRepositoryProvider.overrideWithValue(
              MockTestWorkProfileRepo(
                profile: const WorkProfileModel(
                  id: 'w-1',
                  name: 'Worker 1',
                  expectedSalary: 25000,
                ),
              ),
            ),
            ratingsRepositoryProvider.overrideWithValue(
              MockTestRatingsRepo(
                summary: const RatingSummaryModel(
                  overallScore: 4.8,
                  totalReviews: 10,
                ),
              ),
            ),
            workBookingRepositoryProvider.overrideWithValue(
              MockTestWorkBookingRepo(
                bookings: [
                  const WorkBookingModel(
                    id: 'bk-1',
                    referenceId: 'REF-1',
                    title: 'Care',
                    customerName: 'Cust',
                    area: 'Area',
                    scheduleTime: 'Time',
                    dateDescription: 'Date',
                    monthlyRetainer: 5000,
                    status: 'COMPLETED',
                  ),
                ],
              ),
            ),
          ],
        );

        // Load data for Worker 1
        await container.read(workProfileStateProvider.notifier).loadData();
        await container.read(onboardingStateProvider.notifier).loadInitialProgress();
        await container.read(ratingsStateProvider.notifier).loadRatings();
        await container.read(workBookingStateProvider.notifier).loadBookings();

        expect(container.read(workProfileStateProvider).profile.name, 'Worker 1');
        expect(container.read(ratingsStateProvider).summary.totalReviews, 10);
        expect(container.read(workBookingStateProvider).bookings.length, 1);

        // Perform logout
        await container.read(authStateProvider.notifier).logout();

        // Verify all states are reset
        expect(container.read(workProfileStateProvider).profile.name, isEmpty);
        expect(container.read(ratingsStateProvider).summary.totalReviews, 0);
        expect(container.read(workBookingStateProvider).bookings, isEmpty);
        expect(container.read(onboardingStateProvider).profile, isNull);
      },
    );
  });
}
