import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/services/fcm_service.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/state/notifications_state.dart';
import 'package:sevanest_worker_app/features/safety/data/models/safety_model.dart';
import 'package:sevanest_worker_app/features/safety/data/repositories/safety_repository_impl.dart';
import 'package:sevanest_worker_app/features/safety/domain/repositories/safety_repository.dart';
import 'package:sevanest_worker_app/features/safety/presentation/screens/safety_blocked_users_screen.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_message_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/create_support_request_screen.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_screen.dart';

class _DummyTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => 'token';

  @override
  Future<String?> getRefreshToken() async => 'refresh';

  @override
  Future<String?> getWorkerId() async => 'worker_1';

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    String? workerId,
  }) async {}
}

class _CapturingApiClient extends ApiClient {
  _CapturingApiClient() : super(tokenStorage: _DummyTokenStorage());

  String? lastMethod;
  String? lastPath;
  Map<String, dynamic>? lastBody;

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    bool requiresAuth = true,
  }) async {
    lastMethod = 'POST';
    lastPath = path;
    lastBody = body is Map<String, dynamic> ? Map<String, dynamic>.from(body) : null;
    return {
      'id': 'tkt-live-1',
      'category': lastBody?['category'] ?? 'SAFETY',
      'subject': lastBody?['subject'],
      'description': lastBody?['description'] ?? '',
      'status': 'OPEN',
      'createdAt': '2026-12-01T09:00:00Z',
    };
  }
}

class _FakeSupportRepo implements SupportRepository {
  bool shouldFail = false;
  String? lastCategory;
  String? lastSubject;
  String? lastDescription;
  String? lastBookingReference;
  int createCalls = 0;

  static const safetyUuid = '01a11ef1-53f3-716d-a2f9-86f9ec31c76b';
  static const generalUuid = '01a11ef1-5797-7741-ba6a-54b7e8b21270';

  @override
  Future<List<SupportCategoryModel>> getCategories() async => const [
        SupportCategoryModel(
          id: generalUuid,
          code: 'APP_PROBLEM',
          name: 'App Problem',
          description: 'App assistance',
        ),
        SupportCategoryModel(
          id: safetyUuid,
          code: 'SAFETY',
          name: 'Safety & Workplace Conduct',
          description: 'Safety desk',
        ),
      ];

  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async => [];

  @override
  Future<SupportTicketModel?> getTicketById(String id) async => SupportTicketModel(
        id: id,
        category: 'SAFETY',
        subject: lastSubject,
        description: lastDescription ?? 'Details',
        status: 'OPEN',
        createdAt: '2026-12-01T09:00:00Z',
      );

  @override
  Future<SupportTicketModel> createTicket({
    required String category,
    String? subject,
    required String description,
    String? bookingReference,
  }) async {
    createCalls++;
    lastCategory = category;
    lastSubject = subject;
    lastDescription = description;
    lastBookingReference = bookingReference;
    if (shouldFail) {
      throw const ValidationFailure(
        message: 'Backend rejected ticket request',
        statusCode: 400,
      );
    }
    return SupportTicketModel(
      id: 'tkt-created-$createCalls',
      category: category,
      subject: subject,
      description: description,
      status: 'OPEN',
      createdAt: '2026-12-01T09:00:00Z',
    );
  }

  @override
  Future<List<SupportTicketMessageModel>> getTicketMessages(String ticketId) async =>
      [];

  @override
  Future<SupportTicketMessageModel> postTicketMessage(
    String ticketId,
    String body,
  ) async =>
      throw UnimplementedError();
}

class _FakeWorkBookingRepo implements WorkBookingRepository {
  final List<WorkBookingModel> items;
  _FakeWorkBookingRepo(this.items);

  @override
  Future<List<WorkBookingModel>> getBookings() async => items;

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

class _FakeSafetyRepo implements SafetyRepository {
  bool shouldFail = false;
  int reportCalls = 0;
  String? lastBookingId;
  String? lastReasonCode;
  String? lastNote;
  bool? lastAlsoBlock;
  final List<SafetyBlockModel> blocks = [];

  @override
  Future<List<SafetyBlockModel>> listBlocks() async => List.unmodifiable(blocks);

  @override
  Future<SafetyBlockModel> blockCustomer({
    required String bookingId,
    String? reason,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> unblockCustomer(String blockId) async {
    blocks.removeWhere((b) => b.id == blockId);
  }

  @override
  Future<SafetyReportModel> reportIncident({
    required String bookingId,
    required String reasonCode,
    String? note,
    bool alsoBlock = false,
  }) async {
    reportCalls++;
    lastBookingId = bookingId;
    lastReasonCode = reasonCode;
    lastNote = note;
    lastAlsoBlock = alsoBlock;
    if (shouldFail) {
      throw const ValidationFailure(
        message: 'Unable to submit safety report',
        statusCode: 400,
      );
    }
    if (alsoBlock) {
      blocks.add(
        SafetyBlockModel(
          id: 'blk-$reportCalls',
          createdAt: '2026-12-01T09:00:00Z',
        ),
      );
    }
    return SafetyReportModel(
      id: 'rep-$reportCalls',
      reasonCode: reasonCode,
      createdAt: '2026-12-01T09:00:00Z',
    );
  }
}

class _FakeNotificationsRepo implements NotificationsRepository {
  final List<String> markedReadIds = [];
  final List<String> ackIds = [];

  @override
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  }) async =>
      [];

  @override
  Future<int> getUnreadCount() async => 1;

  @override
  Future<void> markAsRead(String id) async => markedReadIds.add(id);

  @override
  Future<void> markAllAsRead() async {}

  @override
  Future<void> acknowledgeNotification(
    String id, {
    String eventType = 'RECEIVED',
  }) async =>
      ackIds.add('$id:$eventType');

  @override
  Future<void> registerDeviceToken(String token, {String? platform}) async {}

  @override
  Future<void> unbindDeviceToken() async {}

  @override
  Future<dynamic> sendTestPushNotification({
    required String token,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async =>
      null;
}

class _TestNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushedRoutes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedRoutes.add(route);
    super.didPush(route, previousRoute);
  }
}

const _sampleBookingUuid = '01a1ce19-53f3-716d-a2f9-86f9ec31c76b';
const _sampleBooking = WorkBookingModel(
  id: _sampleBookingUuid,
  referenceId: 'BK-01A1CE19',
  title: 'House Maid',
  customerName: 'Ananya Sharma',
  area: 'Madhapur',
  scheduleTime: '08:00 AM',
  dateDescription: 'Daily',
  monthlyRetainer: 12000,
  status: 'CONFIRMED',
);

void main() {
  group('BUG-51, BUG-52, BUG-53: Support & Safety Form Isolation and UUIDs', () {
    test('BUG-51: SupportRepositoryImpl only sends bookingId when valid UUID', () async {
      final api = _CapturingApiClient();
      final repo = SupportRepositoryImpl(apiClient: api);

      await repo.createTicket(
        category: _FakeSupportRepo.safetyUuid,
        subject: 'Safety issue',
        description: 'Detailed workplace safety description for booking',
        bookingReference: _sampleBookingUuid,
      );
      expect(api.lastPath, '/api/v1/support/tickets');
      expect(api.lastBody?['bookingId'], _sampleBookingUuid);

      await repo.createTicket(
        category: _FakeSupportRepo.safetyUuid,
        subject: 'Safety issue 2',
        description: 'Detailed workplace safety description for ref code',
        bookingReference: 'BK-01A1CE19',
      );
      expect(api.lastBody?.containsKey('bookingId'), isFalse);
    });

    testWidgets('BUG-51: Safety & Concerns sends booking UUID (not BK-...) when booking is selected',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final supportRepo = _FakeSupportRepo();
      final bookingRepo = _FakeWorkBookingRepo([_sampleBooking]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supportRepositoryProvider.overrideWithValue(supportRepo),
            workBookingRepositoryProvider.overrideWithValue(bookingRepo),
          ],
          child: const MaterialApp(
            home: CreateSupportRequestScreen(isSafetyConcern: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).at(0),
        'Safety concern on morning shift',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'Customer used hostile tone during shift handover today.',
      );

      final bookingDropdown = find.byType(DropdownButton<String?>);
      await tester.ensureVisible(bookingDropdown);
      await tester.tap(bookingDropdown);
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('BK-01A1CE19').last);
      await tester.pumpAndSettle();

      final submitBtn = find.text('Submit Request');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(supportRepo.createCalls, 1);
      expect(supportRepo.lastBookingReference, _sampleBookingUuid);
      expect(DisplayFormatters.isValidUuid(supportRepo.lastBookingReference), isTrue);
    });

    testWidgets('BUG-52: Failed submission + refresh clears stale data and error in Create Support Request',
        (tester) async {
      final supportRepo = _FakeSupportRepo()..shouldFail = true;
      final bookingRepo = _FakeWorkBookingRepo([_sampleBooking]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supportRepositoryProvider.overrideWithValue(supportRepo),
            workBookingRepositoryProvider.overrideWithValue(bookingRepo),
          ],
          child: const MaterialApp(home: CreateSupportRequestScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Stale subject text');
      await tester.enterText(
        find.byType(TextField).at(1),
        'Detailed stale issue description over twenty characters.',
      );

      final submitBtn = find.text('Submit Request');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(supportRepo.createCalls, 1);
      expect(find.text('Backend rejected ticket request'), findsOneWidget);

      // Pull to refresh clears failed draft & stale error banner
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 350),
      );
      await tester.pumpAndSettle();

      expect(find.text('Backend rejected ticket request'), findsNothing);
      final subjectField = tester.widget<TextField>(find.byType(TextField).at(0));
      final descField = tester.widget<TextField>(find.byType(TextField).at(1));
      expect(subjectField.controller?.text, isEmpty);
      expect(descField.controller?.text, isEmpty);
    });

    testWidgets('BUG-53: Safety & Concerns and Create Support Request maintain isolated form state',
        (tester) async {
      final supportRepo = _FakeSupportRepo()..shouldFail = true;
      final bookingRepo = _FakeWorkBookingRepo([_sampleBooking]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supportRepositoryProvider.overrideWithValue(supportRepo),
            workBookingRepositoryProvider.overrideWithValue(bookingRepo),
          ],
          child: const MaterialApp(home: SupportScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Open Safety & Concerns and enter data
      await tester.tap(find.byKey(const Key('safetyConcernActionCard')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Unique safety secret');
      await tester.enterText(
        find.byType(TextField).at(1),
        'Secret safety concern text that must never leak to support request.',
      );
      final submitBtn = find.text('Submit Request');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Go back to SupportScreen
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // Open Create Support Request -> must start completely clean with no leaked text or error
      await tester.tap(find.text('Create request'));
      await tester.pumpAndSettle();

      expect(find.text('Unique safety secret'), findsNothing);
      expect(find.textContaining('Secret safety concern text'), findsNothing);
      expect(find.text('Backend rejected ticket request'), findsNothing);
    });
  });

  group('BUG-54 & BUG-55: Foreground Notification Popup View Action', () {
    testWidgets('BUG-54 & BUG-55: Tapping View dismisses popup, marks read, updates unread count, and navigates',
        (tester) async {
      final notifRepo = _FakeNotificationsRepo();
      final navObserver = _TestNavigatorObserver();
      const targetTicketUuid = 'tkt-msg-42';

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(notifRepo),
            supportRepositoryProvider.overrideWithValue(_FakeSupportRepo()),
          ],
          child: MaterialApp(
            navigatorKey: AppRouter.navigatorKey,
            navigatorObservers: [navObserver],
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: Consumer(
              builder: (context, ref, _) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        ref
                            .read(fcmServiceProvider)
                            .handleForegroundMessageFromPush(
                              const RemoteMessage(
                                messageId: 'fcm_raw_1',
                                data: {
                                  'notificationId': 'notif-backend-99',
                                  'title': 'New coordinator message',
                                  'body': 'Reply received on your support ticket',
                                  'routeType': 'SUPPORT_MESSAGE',
                                  'ticketId': targetTicketUuid,
                                },
                              ),
                            );
                      },
                      child: const Text('Trigger Push'),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.text('Trigger Push')),
      );

      await tester.tap(find.text('Trigger Push'));
      await tester.pumpAndSettle();

      // Popup SnackBar is displayed and unread count incremented
      expect(find.text('New coordinator message'), findsOneWidget);
      expect(find.text('View'), findsOneWidget);
      expect(container.read(notificationsStateProvider).unreadCount, 1);

      // Tap View -> dismisses popup, marks read, navigates to ticket destination
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      expect(find.text('View'), findsNothing);
      expect(notifRepo.markedReadIds, contains('notif-backend-99'));
      expect(
        notifRepo.ackIds,
        contains('notif-backend-99:TAPPED'),
      );
      expect(container.read(notificationsStateProvider).unreadCount, 0);
      expect(
        container.read(notificationsStateProvider).notifications.first.isRead,
        isTrue,
      );
      expect(
        navObserver.pushedRoutes.last.settings.name,
        RouteNames.supportTicketDetail,
      );
      expect(
        navObserver.pushedRoutes.last.settings.arguments,
        targetTicketUuid,
      );
    });
  });

  group('BUG-56, BUG-57, BUG-58: Safety & Blocked Customers Incident Report', () {
    testWidgets('BUG-56: BK-01A1CE19 resolves to worker booking UUID and submits with valid reasonCode',
        (tester) async {
      final safetyRepo = _FakeSafetyRepo();
      final bookingRepo = _FakeWorkBookingRepo([_sampleBooking]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            safetyRepositoryProvider.overrideWithValue(safetyRepo),
            workBookingRepositoryProvider.overrideWithValue(bookingRepo),
          ],
          child: const MaterialApp(home: SafetyBlockedUsersScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Report Incident / Block'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('reportBookingIdField')),
        'BK-01A1CE19',
      );
      // Select Unsafe Household Conditions -> must send SAFETY_CONCERN (not UNSAFE_ENVIRONMENT)
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unsafe Household Conditions').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('reportDetailedNoteField')),
        'Unsafe wiring in kitchen area.',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('submitSafetyReportButton')));
      await tester.pumpAndSettle();

      expect(safetyRepo.reportCalls, 1);
      expect(safetyRepo.lastBookingId, _sampleBookingUuid);
      expect(safetyRepo.lastReasonCode, 'SAFETY_CONCERN');
      expect(safetyRepo.lastNote, 'Unsafe wiring in kitchen area.');
    });

    testWidgets('BUG-57: Rejects invalid formats XYZ12345 / 111111 and unknown booking IDs',
        (tester) async {
      final safetyRepo = _FakeSafetyRepo();
      final bookingRepo = _FakeWorkBookingRepo([_sampleBooking]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            safetyRepositoryProvider.overrideWithValue(safetyRepo),
            workBookingRepositoryProvider.overrideWithValue(bookingRepo),
          ],
          child: const MaterialApp(home: SafetyBlockedUsersScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Report Incident / Block'));
      await tester.pumpAndSettle();

      for (final invalidInput in ['XYZ12345', '111111']) {
        await tester.enterText(
          find.byKey(const Key('reportBookingIdField')),
          invalidInput,
        );
        await tester.tap(find.byKey(const Key('submitSafetyReportButton')));
        await tester.pumpAndSettle();

        expect(safetyRepo.reportCalls, 0);
        expect(
          find.textContaining('Enter a valid Booking Reference'),
          findsOneWidget,
        );
      }

      // Valid format but not owned by this worker
      await tester.enterText(
        find.byKey(const Key('reportBookingIdField')),
        'BK-99999999',
      );
      await tester.tap(find.byKey(const Key('submitSafetyReportButton')));
      await tester.pumpAndSettle();

      expect(safetyRepo.reportCalls, 0);
      expect(
        find.text('Booking Reference ID was not found in your bookings.'),
        findsOneWidget,
      );
    });

    testWidgets('BUG-58: Detailed Note shows live counter and blocks > 500 characters',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final safetyRepo = _FakeSafetyRepo();
      final bookingRepo = _FakeWorkBookingRepo([_sampleBooking]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            safetyRepositoryProvider.overrideWithValue(safetyRepo),
            workBookingRepositoryProvider.overrideWithValue(bookingRepo),
          ],
          child: const MaterialApp(home: SafetyBlockedUsersScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Report Incident / Block'));
      await tester.pumpAndSettle();

      expect(find.text('0 / 500'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('reportBookingIdField')),
        'BK-01A1CE19',
      );
      await tester.enterText(
        find.byKey(const Key('reportDetailedNoteField')),
        'A' * 505,
      );
      await tester.pumpAndSettle();

      expect(find.text('505 / 500'), findsOneWidget);
      expect(
        find.text('Detailed note cannot exceed 500 characters.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('submitSafetyReportButton')));
      await tester.pumpAndSettle();
      expect(safetyRepo.reportCalls, 0);
    });
  });
}
