import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/my_work_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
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
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _FakeOnboardingRepo implements OnboardingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<Map<String, dynamic>> getDraft() async => <String, dynamic>{};

  @override
  Future<void> saveDraft(Map<String, dynamic> data) async {}

  @override
  Future<void> clearDraft() async {}

  @override
  Future<WorkerProfileModel> getProfile() async => const WorkerProfileModel(
    id: 'w_test_1',
    mobile: '9876543210',
    name: 'Lakshmi Devi',
  );

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(level: 'VERIFIED');

  @override
  Future<String?> getPhotoUrl() async => null;
}

class _FakeJobsRepo implements JobsRepository {
  @override
  Future<List<JobOpportunityModel>> getOpportunities() async => [];

  @override
  Future<JobOpportunityModel?> getJobDetails(String jobId) async => null;

  @override
  Future<JobOpportunityModel> acceptJob(String jobId) async =>
      throw UnimplementedError();

  @override
  Future<void> declineJob(String jobId, {String? reason}) async {}
}

class _FakeWorkBookingRepo implements WorkBookingRepository {
  final List<WorkBookingModel> bookings;

  _FakeWorkBookingRepo({this.bookings = const []});

  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<List<WorkBookingModel>> getBookings() async => bookings;

  @override
  Future<WorkBookingModel?> getBookingById(String id) async => null;

  @override
  Future<bool> checkIn(String bookingId) async => true;

  @override
  Future<bool> checkOut(String bookingId) async => true;
}

class _FakeSupportRepo implements SupportRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<List<SupportCategoryModel>> getCategories() async => [
    const SupportCategoryModel(
      id: 'cat-1',
      code: 'GENERAL',
      name: 'General Query',
      description: 'General support queries',
    ),
  ];

  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async => [];
}

class _FakeNotificationsRepo implements NotificationsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  }) async => [];

  @override
  Future<int> getUnreadCount() async => 0;
}

void main() {
  group('1. JobsOpportunityListScreen Logo Sizing & Consistency', () {
    testWidgets(
      'JobsOpportunityListScreen renders enlarged 38x38 brand logo asset',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(
                _FakeOnboardingRepo(),
              ),
              jobsRepositoryProvider.overrideWithValue(_FakeJobsRepo()),
              notificationsRepositoryProvider.overrideWithValue(
                _FakeNotificationsRepo(),
              ),
            ],
            child: const MaterialApp(home: JobsOpportunityListScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Check for brand logo asset
        final imageFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/sevanest_icon.png',
        );
        expect(imageFinder, findsOneWidget);

        final Image imgWidget = tester.widget<Image>(imageFinder);
        expect(imgWidget.width, 38);
        expect(imgWidget.height, 38);
        expect(imgWidget.fit, BoxFit.contain);

        // Header brand title RichText
        final brandRichTextFinder = find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('SevaNest Partner'),
        );
        expect(brandRichTextFinder, findsOneWidget);
      },
    );
  });

  group('2. MyWorkScreen Logo and Past Booking Status / Ratings Button', () {
    testWidgets(
      'MyWorkScreen renders brand logo asset and removes standalone "S" container',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              workBookingRepositoryProvider.overrideWithValue(
                _FakeWorkBookingRepo(),
              ),
            ],
            child: const MaterialApp(home: MyWorkScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Brand logo asset must exist
        final imageFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/sevanest_icon.png',
        );
        expect(imageFinder, findsOneWidget);

        final Image imgWidget = tester.widget<Image>(imageFinder);
        expect(imgWidget.width, 28);
        expect(imgWidget.height, 28);
        expect(imgWidget.fit, BoxFit.contain);

        // Standalone "S" text must NOT exist in the header
        final sFinder = find.text('S');
        expect(sFinder, findsNothing);
      },
    );

    testWidgets(
      'Past bookings display "✓ Completed" status and "Ratings" button that navigates to ratings screen',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final completedBooking = const WorkBookingModel(
          id: 'booking_comp_001',
          referenceId: 'SVN-COMP-001',
          title: 'Full Day Housekeeping',
          customerName: 'Meera Rao',
          area: 'Jubilee Hills, Hyderabad',
          scheduleTime: '09:00 AM – 05:00 PM',
          dateDescription: 'Completed on 10 Oct 2026',
          monthlyRetainer: 18000,
          status: 'COMPLETED',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              workBookingRepositoryProvider.overrideWithValue(
                _FakeWorkBookingRepo(bookings: [completedBooking]),
              ),
            ],
            child: MaterialApp(
              initialRoute: '/',
              routes: {
                '/': (context) => const MyWorkScreen(),
                RouteNames.ratings: (context) => const Scaffold(
                  body: Text('Ratings Screen Target'),
                ),
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Status badge checks
        expect(find.text('✓ Completed'), findsOneWidget);
        expect(find.text('✓ Completed & Paid'), findsNothing);

        // 2. Button checks: "Ratings" button is present, "★ Rate Household" is absent
        expect(find.text('Ratings'), findsOneWidget);
        expect(find.text('★ Rate Household'), findsNothing);

        // 3. Navigation test: Tapping "Ratings" opens ratings route
        await tester.tap(find.text('Ratings'));
        await tester.pumpAndSettle();

        expect(find.text('Ratings Screen Target'), findsOneWidget);
      },
    );
  });

  group('3. SupportScreen Logo Consistency', () {
    testWidgets(
      'SupportScreen renders brand logo asset and removes standalone "S" container',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              supportRepositoryProvider.overrideWithValue(_FakeSupportRepo()),
              notificationsRepositoryProvider.overrideWithValue(
                _FakeNotificationsRepo(),
              ),
            ],
            child: const MaterialApp(home: SupportScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Brand logo asset must exist
        final imageFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/sevanest_icon.png',
        );
        expect(imageFinder, findsOneWidget);

        final Image imgWidget = tester.widget<Image>(imageFinder);
        expect(imgWidget.width, 28);
        expect(imgWidget.height, 28);
        expect(imgWidget.fit, BoxFit.contain);

        // Standalone "S" text must NOT exist in the header
        expect(find.text('S'), findsNothing);

        // Header title
        expect(find.text('Help & Support'), findsOneWidget);
      },
    );
  });
}
