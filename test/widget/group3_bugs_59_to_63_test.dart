import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/core/config/support_contact_config.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/confirmed_booking_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/my_work_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/worker_home_screen.dart';
import 'package:sevanest_worker_app/features/interviews/data/models/interview_model.dart';
import 'package:sevanest_worker_app/features/interviews/data/repositories/interviews_repository_impl.dart';
import 'package:sevanest_worker_app/features/interviews/domain/repositories/interviews_repository.dart';
import 'package:sevanest_worker_app/features/interviews/presentation/screens/interview_details_screen.dart';
import 'package:sevanest_worker_app/features/interviews/presentation/screens/interview_requests_screen.dart';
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
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/ratings/data/repositories/ratings_repository_impl.dart';
import 'package:sevanest_worker_app/features/ratings/domain/repositories/ratings_repository.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/screens/ratings_received_screen.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';

class _SlowWorkProfileRepo implements WorkProfileRepository {
  @override
  Future<WorkProfileModel> getWorkProfile() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return const WorkProfileModel(id: 'w1', name: 'Asha Devi');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(const []);
}

class _SlowRatingsRepo implements RatingsRepository {
  @override
  Future<RatingSummaryModel> getRatingSummary() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return const RatingSummaryModel(overallScore: 4.8, totalReviews: 3);
  }

  @override
  Future<List<RatingItemModel>> getRatingsList({
    int page = 1,
    int limit = 20,
  }) async =>
      [];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeOnboardingRepo implements OnboardingRepository {
  @override
  Future<WorkerProfileModel> getProfile() async => const WorkerProfileModel(
        id: 'w1',
        mobile: '9876543210',
        name: 'Asha Devi',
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
  Future<Map<String, dynamic>> getDraft() async => {};

  @override
  Future<void> saveDraft(Map<String, dynamic> data) async {}

  @override
  Future<void> clearDraft() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(const []);
}

class _FakeJobsRepo implements JobsRepository {
  final List<JobOpportunityModel> items;
  _FakeJobsRepo(this.items);

  @override
  Future<List<JobOpportunityModel>> getOpportunities() async => items;

  @override
  Future<JobOpportunityModel?> getJobDetails(String jobId) async {
    for (final item in items) {
      if (item.id == jobId) return item;
    }
    return null;
  }

  @override
  Future<JobOpportunityModel> acceptJob(String jobId) async => items.first;

  @override
  Future<void> declineJob(String jobId, {String? reason}) async {}
}

class _SlowWorkBookingRepo implements WorkBookingRepository {
  final List<WorkBookingModel> items;
  _SlowWorkBookingRepo(this.items);

  @override
  Future<List<WorkBookingModel>> getBookings() async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    return items;
  }

  @override
  Future<WorkBookingModel?> getBookingById(String id) async => null;

  @override
  Future<bool> checkIn(String bookingId) async => true;

  @override
  Future<bool> checkOut(String bookingId) async => true;

  @override
  Future<WorkBookingModel> proposeSlot(
    String bookingId, {
    required String proposedAt,
    String? note,
  }) async =>
      throw UnimplementedError();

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
  void clearCache() {}
}

class _FakeSupportRepo implements SupportRepository {
  @override
  Future<List<SupportCategoryModel>> getCategories() async => [];

  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async =>
      [];

  @override
  Future<SupportTicketModel?> getTicketById(String id) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(null);
}

class _FakeNotificationsRepo implements NotificationsRepository {
  @override
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  }) async =>
      [];

  @override
  Future<int> getUnreadCount() async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<dynamic>.value(null);
}

class _FakeSupportContactRepo implements SupportContactRepository {
  final SupportContactConfig contact;
  _FakeSupportContactRepo(this.contact);

  @override
  Future<SupportContactConfig> getSupportContact() async => contact;
}

class _FakeInterviewsRepo implements InterviewsRepository {
  final List<InterviewModel> interviews;
  bool shouldReturnConflictOnAccept;
  int acceptCalls = 0;

  _FakeInterviewsRepo({
    required this.interviews,
    this.shouldReturnConflictOnAccept = false,
  });

  @override
  Future<List<InterviewModel>> getInterviews({
    int page = 1,
    int limit = 20,
    String? status,
    String? type,
  }) async =>
      interviews;

  @override
  Future<InterviewModel?> getInterviewById(String interviewId) async {
    for (final i in interviews) {
      if (i.id == interviewId) return i;
    }
    return null;
  }

  @override
  Future<InterviewModel> acceptInterview(String interviewId) async {
    acceptCalls++;
    if (shouldReturnConflictOnAccept) {
      throw const ServerFailure(
        message: 'Selected interview time overlaps with an existing interview.',
        code: 'INTERVIEW_CONFLICT',
        statusCode: 409,
      );
    }
    final target = interviews.firstWhere((e) => e.id == interviewId);
    return InterviewModel(
      id: target.id,
      bookingId: target.bookingId,
      type: target.type,
      status: 'CONFIRMED',
      statusLabel: 'Confirmed',
      requestedBy: target.requestedBy,
      preferredAt: target.preferredAt,
      scheduledAt: target.preferredAt,
      createdAt: target.createdAt,
      updatedAt: target.updatedAt,
    );
  }

  @override
  Future<InterviewModel> declineInterview(
    String interviewId, {
    required String reason,
  }) async {
    final target = interviews.firstWhere((e) => e.id == interviewId);
    return target;
  }

  @override
  Future<InterviewModel> proposeInterviewSlot(
    String interviewId, {
    required String proposedAt,
    String? note,
  }) async {
    final target = interviews.firstWhere((e) => e.id == interviewId);
    return target;
  }

  @override
  Future<InterviewModel> cancelInterview(
    String interviewId, {
    required String reason,
  }) async =>
      throw UnimplementedError();

  @override
  Future<List<InterviewModel>> getBookingInterviews(String bookingId) async =>
      [];
}

void main() {
  group('BUG-59 & BUG-60: Safe Back Navigation From Profile Modules & My Work', () {
    testWidgets('BUG-59: Rapidly navigating back from Profile modules does not crash',
        (tester) async {
      final profileModules = <Widget>[
        const WorkProfileScreen(),
        const RatingsReceivedScreen(),
        const InterviewRequestsScreen(),
        const VerificationStatusScreen(),
      ];

      for (final module in profileModules) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              workProfileRepositoryProvider.overrideWithValue(_SlowWorkProfileRepo()),
              ratingsRepositoryProvider.overrideWithValue(_SlowRatingsRepo()),
              onboardingRepositoryProvider.overrideWithValue(_FakeOnboardingRepo()),
              interviewsRepositoryProvider.overrideWithValue(
                _FakeInterviewsRepo(interviews: const []),
              ),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).push(
                      MaterialPageRoute(builder: (_) => module),
                    ),
                    child: const Text('Open Module'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Module'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 10));
        // Pop immediately before async/post-frame callbacks settle
        Navigator.of(tester.element(find.byWidget(module))).maybePop();
        await tester.pumpAndSettle();

        expect(find.text('Open Module'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('BUG-59: WorkProfileScreen & InterviewRequestsScreen handle maybePop cleanly at root stack',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('myWorkPushScope'),
          overrides: [
            workProfileRepositoryProvider.overrideWithValue(_SlowWorkProfileRepo()),
          ],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      // Should stay mounted safely instead of asserting !_history.isEmpty
      expect(find.byType(WorkProfileScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BUG-60: Navigating back from My Work & ConfirmedBookingScreen does not crash',
        (tester) async {
      const booking = WorkBookingModel(
        id: '01a1ce19-53f3-716d-a2f9-86f9ec31c76b',
        referenceId: 'BK-01A1CE19',
        title: 'Cook',
        customerName: 'Ananya',
        area: 'Madhapur',
        scheduleTime: '08:00 AM',
        dateDescription: 'Daily',
        monthlyRetainer: 12000,
        status: 'CONFIRMED',
      );

      // Test immediate pop from pushed MyWorkScreen route
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('myWorkPushScope'),
          overrides: [
            workBookingRepositoryProvider.overrideWithValue(
              _SlowWorkBookingRepo([booking]),
            ),
            jobsRepositoryProvider.overrideWithValue(_FakeJobsRepo(const [])),
            notificationsRepositoryProvider.overrideWithValue(_FakeNotificationsRepo()),
            onboardingRepositoryProvider.overrideWithValue(_FakeOnboardingRepo()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute(builder: (_) => const MyWorkScreen()),
                  ),
                  child: const Text('Open My Work'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open My Work'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      Navigator.of(tester.element(find.byType(MyWorkScreen))).maybePop();
      await tester.pumpAndSettle();

      expect(find.text('Open My Work'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Test system back from My Work tab inside WorkerHomeScreen returns cleanly to Jobs tab
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('workerHomeTabScope'),
          overrides: [
            workBookingRepositoryProvider.overrideWithValue(
              _SlowWorkBookingRepo([booking]),
            ),
            jobsRepositoryProvider.overrideWithValue(_FakeJobsRepo(const [])),
            notificationsRepositoryProvider.overrideWithValue(_FakeNotificationsRepo()),
            onboardingRepositoryProvider.overrideWithValue(_FakeOnboardingRepo()),
            supportRepositoryProvider.overrideWithValue(_FakeSupportRepo()),
            workProfileRepositoryProvider.overrideWithValue(_SlowWorkProfileRepo()),
            ratingsRepositoryProvider.overrideWithValue(_SlowRatingsRepo()),
          ],
          child: const MaterialApp(
            home: WorkerHomeScreen(initialTabIndex: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Root back safely switches to Jobs tab
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(JobsOpportunityListScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      // ConfirmedBookingScreen back button does not crash even when at root
      await tester.pumpWidget(
        const ProviderScope(
          key: ValueKey('confirmedRootScope'),
          child: MaterialApp(home: ConfirmedBookingScreen(booking: booking)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('BUG-61: Booking Status Consistency Between My Work and Main Dashboard', () {
    testWidgets('Both MyWorkScreen and JobsOpportunityListScreen render identical backend statuses',
        (tester) async {
      tester.view.physicalSize = const Size(360, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const statuses = [
        'CONFIRMED',
        'ACTIVE',
        'PENDING_PAYMENT',
        'INTERVIEW_TRIAL_SCHEDULED',
        'CANCELLED',
        'COMPLETED',
      ];

      final workBookings = [
        for (int i = 0; i < statuses.length; i++)
          WorkBookingModel(
            id: '00000000-0000-4000-8000-00000000000$i',
            referenceId: 'BK-0000000$i',
            title: 'Service $i',
            customerName: 'Client $i',
            area: 'Madhapur',
            scheduleTime: '08:00 AM',
            dateDescription: 'Daily',
            monthlyRetainer: 10000,
            status: statuses[i],
          ),
      ];

      final jobOpportunities = [
        for (int i = 0; i < statuses.length; i++)
          JobOpportunityModel(
            id: '00000000-0000-4000-8000-00000000000$i',
            bookingNumber: '#BK-0000000$i',
            serviceTitle: 'Service $i',
            serviceCategory: 'House Maid',
            customerName: 'Client $i',
            areaName: 'Madhapur',
            city: 'Hyderabad',
            monthlyRate: 10000,
            engagementType: 'FULL_TIME',
            timings: '08:00 AM',
            status: statuses[i],
          ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('myWorkPushScope'),
          overrides: [
            workBookingRepositoryProvider.overrideWithValue(
              _SlowWorkBookingRepo(workBookings),
            ),
            jobsRepositoryProvider.overrideWithValue(
              _FakeJobsRepo(jobOpportunities),
            ),
            onboardingRepositoryProvider.overrideWithValue(_FakeOnboardingRepo()),
            notificationsRepositoryProvider.overrideWithValue(_FakeNotificationsRepo()),
          ],
          child: const MaterialApp(
            home: Column(
              children: [
                Expanded(child: JobsOpportunityListScreen()),
                Expanded(child: MyWorkScreen()),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Cancelled must NOT show Completed; Pending Payment must NOT show Confirmed by Household
      expect(find.text('✓ Confirmed by Household'), findsNothing);
      for (final raw in statuses) {
        final expected = DisplayFormatters.formatBookingStatus(raw);
        expect(find.text(expected), findsAtLeastNWidgets(2));
      }
    });
  });

  group('BUG-62: Booking Assistance Call Action', () {
    testWidgets('Launches tel: phone call when configured support phone exists (does not go to Support chat)',
        (tester) async {
      Uri? launchedUri;
      bool navigatedToSupport = false;

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('myWorkPushScope'),
          overrides: [
            jobsRepositoryProvider.overrideWithValue(_FakeJobsRepo(const [])),
            onboardingRepositoryProvider.overrideWithValue(_FakeOnboardingRepo()),
            notificationsRepositoryProvider.overrideWithValue(_FakeNotificationsRepo()),
            supportContactRepositoryProvider.overrideWithValue(
              _FakeSupportContactRepo(
                const SupportContactConfig(phone: '+91 90000 12345'),
              ),
            ),
            phoneCallLauncherProvider.overrideWithValue((uri) async {
              launchedUri = uri;
              return true;
            }),
          ],
          child: MaterialApp(
            routes: {
              '/support': (_) {
                navigatedToSupport = true;
                return const Scaffold(body: Text('Support Chat'));
              },
            },
            home: const JobsOpportunityListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final callBtn = find.byKey(const Key('bookingAssistanceCallButton'));
      await tester.ensureVisible(callBtn);
      await tester.tap(callBtn);
      await tester.pumpAndSettle();

      expect(navigatedToSupport, isFalse);
      expect(launchedUri, Uri(scheme: 'tel', path: '+919000012345'));
    });

    testWidgets('Handles missing support phone gracefully without inventing a number',
        (tester) async {
      bool dialerAttempted = false;

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('myWorkPushScope'),
          overrides: [
            jobsRepositoryProvider.overrideWithValue(_FakeJobsRepo(const [])),
            onboardingRepositoryProvider.overrideWithValue(_FakeOnboardingRepo()),
            notificationsRepositoryProvider.overrideWithValue(_FakeNotificationsRepo()),
            supportContactRepositoryProvider.overrideWithValue(
              _FakeSupportContactRepo(
                const SupportContactConfig(phone: null, email: 'care@sevanest.in'),
              ),
            ),
            phoneCallLauncherProvider.overrideWithValue((uri) async {
              dialerAttempted = true;
              return true;
            }),
          ],
          child: const MaterialApp(home: JobsOpportunityListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final callBtn = find.byKey(const Key('bookingAssistanceCallButton'));
      await tester.ensureVisible(callBtn);
      await tester.tap(callBtn);
      await tester.pumpAndSettle();

      expect(dialerAttempted, isFalse);
      expect(find.text('Support Phone Unavailable'), findsOneWidget);
      expect(
        find.textContaining('helpline phone number is not configured'),
        findsOneWidget,
      );
    });
  });

  group('BUG-63: Prevent Overlapping Interview Timings', () {
    test('InterviewModel overlap checker detects overlapping and allows back-to-back interviews', () {
      const confirmed10To11 = InterviewModel(
        id: 'int-confirmed',
        bookingId: 'bk-1',
        type: 'INTERVIEW',
        status: 'CONFIRMED',
        statusLabel: 'Confirmed',
        requestedBy: 'CUSTOMER',
        preferredAt: '2026-12-10T10:00:00Z',
        scheduledAt: '2026-12-10T10:00:00Z',
        durationMinutes: 60,
        createdAt: '2026-12-01T08:00:00Z',
        updatedAt: '2026-12-01T08:00:00Z',
      );

      const overlapping1030 = InterviewModel(
        id: 'int-overlap',
        bookingId: 'bk-2',
        type: 'TRIAL',
        status: 'REQUESTED',
        statusLabel: 'Requested',
        requestedBy: 'CUSTOMER',
        preferredAt: '2026-12-10T10:30:00Z',
        createdAt: '2026-12-01T08:00:00Z',
        updatedAt: '2026-12-01T08:00:00Z',
        allowedActions: ['accept', 'decline'],
      );

      const nonOverlapping11 = InterviewModel(
        id: 'int-free',
        bookingId: 'bk-3',
        type: 'INTERVIEW',
        status: 'REQUESTED',
        statusLabel: 'Requested',
        requestedBy: 'CUSTOMER',
        preferredAt: '2026-12-10T11:00:00Z',
        createdAt: '2026-12-01T08:00:00Z',
        updatedAt: '2026-12-01T08:00:00Z',
        allowedActions: ['accept', 'decline'],
      );

      expect(
        overlapping1030.findOverlapWith([confirmed10To11]),
        isNotNull,
      );
      expect(
        nonOverlapping11.findOverlapWith([confirmed10To11]),
        isNull,
      );
    });

    testWidgets('Blocks accepting overlapping interview in UI and warns on requests list',
        (tester) async {
      const confirmed = InterviewModel(
        id: 'int-1',
        bookingId: 'bk-1',
        type: 'INTERVIEW',
        status: 'CONFIRMED',
        statusLabel: 'Confirmed',
        requestedBy: 'CUSTOMER',
        preferredAt: '2026-12-15T09:00:00Z',
        scheduledAt: '2026-12-15T09:00:00Z',
        createdAt: '2026-12-01T08:00:00Z',
        updatedAt: '2026-12-01T08:00:00Z',
      );
      const pendingOverlap = InterviewModel(
        id: 'int-2',
        bookingId: 'bk-2',
        type: 'TRIAL',
        status: 'REQUESTED',
        statusLabel: 'Requested',
        requestedBy: 'CUSTOMER',
        preferredAt: '2026-12-15T09:30:00Z',
        createdAt: '2026-12-01T08:00:00Z',
        updatedAt: '2026-12-01T08:00:00Z',
        allowedActions: ['accept', 'decline', 'propose'],
      );

      final repo = _FakeInterviewsRepo(interviews: [confirmed, pendingOverlap]);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('myWorkPushScope'),
          overrides: [
            interviewsRepositoryProvider.overrideWithValue(repo),
            jobsRepositoryProvider.overrideWithValue(_FakeJobsRepo(const [])),
            onboardingRepositoryProvider.overrideWithValue(_FakeOnboardingRepo()),
          ],
          child: const MaterialApp(
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: InterviewRequestsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hydrate ACTIVE status so VerificationRouteGuard opens InterviewDetailsScreen
      await ProviderScope.containerOf(
        tester.element(find.byType(InterviewRequestsScreen)),
      ).read(onboardingStateProvider.notifier).loadInitialProgress();

      expect(
        find.text('Time conflict with another confirmed interview'),
        findsOneWidget,
      );

      // Navigate into the overlapping pending interview details via router
      await tester.tap(find.text('Review & Accept'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('interviewConflictBanner')), findsOneWidget);
      final acceptBtn = tester.widget<ElevatedButton>(
        find.byKey(const Key('acceptInterviewButton')),
      );
      expect(acceptBtn.onPressed, isNull);
      expect(repo.acceptCalls, 0);
    });

    testWidgets('Surfaces backend 409 conflict cleanly when server rejects overlapping interview',
        (tester) async {
      const candidate = InterviewModel(
        id: 'int-3',
        bookingId: 'bk-3',
        type: 'INTERVIEW',
        status: 'REQUESTED',
        statusLabel: 'Requested',
        requestedBy: 'CUSTOMER',
        preferredAt: '2026-12-20T14:00:00Z',
        createdAt: '2026-12-01T08:00:00Z',
        updatedAt: '2026-12-01T08:00:00Z',
        allowedActions: ['accept', 'decline'],
      );

      final repo = _FakeInterviewsRepo(
        interviews: [candidate],
        shouldReturnConflictOnAccept: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('myWorkPushScope'),
          overrides: [
            interviewsRepositoryProvider.overrideWithValue(repo),
            jobsRepositoryProvider.overrideWithValue(_FakeJobsRepo(const [])),
          ],
          child: const MaterialApp(
            home: InterviewDetailsScreen(interview: candidate),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final acceptBtn = find.byKey(const Key('acceptInterviewButton'));
      await tester.ensureVisible(acceptBtn);
      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm Accept'));
      await tester.pumpAndSettle();

      expect(repo.acceptCalls, 1);
      expect(
        find.textContaining('overlaps with an existing interview'),
        findsOneWidget,
      );
    });
  });
}
