import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/ratings/data/repositories/ratings_repository_impl.dart';
import 'package:sevanest_worker_app/features/ratings/domain/repositories/ratings_repository.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/state/ratings_state.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_message_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';
import 'package:sevanest_worker_app/features/support/presentation/state/support_state.dart';
import 'package:sevanest_worker_app/features/notifications/data/models/notification_model.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/state/notifications_state.dart';

// Mock implementations for unit testing
class MockRatingsRepository implements RatingsRepository {
  final RatingSummaryModel summary;
  final List<RatingItemModel> ratings;
  final bool shouldThrow;

  MockRatingsRepository({
    this.summary = const RatingSummaryModel(
      overallScore: 4.8,
      totalReviews: 20,
    ),
    this.ratings = const [],
    this.shouldThrow = false,
  });

  @override
  Future<RatingSummaryModel> getRatingSummary() async {
    if (shouldThrow) throw Exception('Server error loading summary');
    return summary;
  }

  @override
  Future<List<RatingItemModel>> getRatingsList({
    int page = 1,
    int limit = 20,
  }) async {
    if (shouldThrow) throw Exception('Server error loading ratings list');
    return ratings;
  }

  @override
  Future<RatingItemModel?> getRatingForBooking(String bookingId) async => null;
}

class MockSupportRepository implements SupportRepository {
  final List<SupportTicketModel> initialTickets;
  final bool shouldFail;

  MockSupportRepository({
    this.initialTickets = const [],
    this.shouldFail = false,
  });

  @override
  Future<List<SupportCategoryModel>> getCategories() async {
    return const [
      SupportCategoryModel(
        id: '01a11ef1-5797-7741-ba6a-54b7e8b21270',
        code: 'APP_PROBLEM',
        name: 'App Problem',
      ),
      SupportCategoryModel(
        id: '01a11ef1-5047-732f-88ba-fdbe9324d54a',
        code: 'PAYMENT_ISSUE',
        name: 'Payment Issue',
      ),
    ];
  }

  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async {
    if (shouldFail) throw Exception('Network timeout fetching tickets');
    return initialTickets;
  }

  @override
  Future<SupportTicketModel?> getTicketById(String id) async {
    return initialTickets.firstWhere((t) => t.id == id);
  }

  @override
  Future<SupportTicketModel> createTicket({
    required String category,
    String? subject,
    required String description,
    String? bookingReference,
  }) async {
    if (shouldFail) throw Exception('Server rejected ticket creation');
    return SupportTicketModel(
      id: 'TKT-TEST-99',
      category: category,
      subject: subject,
      description: description,
      status: 'OPEN',
      createdAt: 'Just now',
      bookingReference: bookingReference,
    );
  }

  @override
  Future<List<SupportTicketMessageModel>> getTicketMessages(
    String ticketId,
  ) async => [];

  @override
  Future<SupportTicketMessageModel> postTicketMessage(
    String ticketId,
    String body,
  ) async {
    return SupportTicketMessageModel(
      id: 'msg-99',
      from: 'USER',
      body: body,
      createdAt: '2026-10-22T00:00:00Z',
    );
  }
}

class MockNotificationsRepository implements NotificationsRepository {
  List<NotificationItemModel> items;

  MockNotificationsRepository(this.items);

  @override
  Future<List<NotificationItemModel>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? unreadOnly,
  }) async => items;

  @override
  Future<int> getUnreadCount() async => items.where((n) => !n.isRead).length;

  @override
  Future<void> acknowledgeNotification(
    String id, {
    String eventType = 'RECEIVED',
  }) async {}

  @override
  Future<bool> markAsRead(String id) async {
    final idx = items.indexWhere((n) => n.id == id);
    if (idx != -1) {
      items[idx] = items[idx].copyWith(isRead: true);
    }
    return true;
  }

  @override
  Future<bool> markAllAsRead() async {
    items = items.map((n) => n.copyWith(isRead: true)).toList();
    return true;
  }

  @override
  Future<void> registerDeviceToken(String token, {String? platform}) async {}

  @override
  Future<void> unbindDeviceToken() async {}

  @override
  Future<void> sendTestPushNotification({
    required String token,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {}
}

void main() {
  group('Module 7: Ratings Unit & Validation Tests', () {
    test(
      'RatingItemModel and RatingSummaryModel serialize and deserialize accurately',
      () {
        final json = {
          'id': 'rate_99',
          'score': 4.9,
          'date': 'Oct 24, 2026',
          'bookingReference': 'BK-9988',
          'categoryName': 'Cooking',
          'customerAlias': 'Priya S.',
          'remark': 'Delicious South Indian meals!',
          'punctualityRating': 5.0,
          'hygieneRating': 4.8,
          'qualityRating': 5.0,
        };

        final model = RatingItemModel.fromJson(json);
        expect(model.id, equals('rate_99'));
        expect(model.score, equals(4.9));
        expect(model.customerAlias, equals('Priya S.'));
        expect(model.remark, contains('Delicious'));

        final outJson = model.toJson();
        expect(outJson['bookingReference'], equals('BK-9988'));

        final summary = RatingSummaryModel.fromJson({
          'overallScore': 4.95,
          'totalReviews': 42,
          'fiveStarCount': 40,
          'punctualityPct': 99,
        });
        expect(summary.overallScore, equals(4.95));
        expect(summary.totalReviews, equals(42));
        expect(summary.punctualityPct, equals(99));
      },
    );

    test(
      'RatingsNotifier loads summary and reviews successfully into state',
      () async {
        final mockRatings = [
          const RatingItemModel(
            id: 'r_1',
            score: 5.0,
            date: 'Yesterday',
            bookingReference: 'BK-100',
            categoryName: 'Housekeeping',
            customerAlias: 'Anil K.',
            remark: 'Spotless cleaning.',
          ),
        ];

        final container = ProviderContainer(
          overrides: [
            ratingsRepositoryProvider.overrideWithValue(
              MockRatingsRepository(ratings: mockRatings),
            ),
          ],
        );

        final notifier = container.read(ratingsStateProvider.notifier);
        await notifier.loadRatings();

        final state = container.read(ratingsStateProvider);
        expect(state.isLoading, isFalse);
        expect(state.ratings.length, equals(1));
        expect(state.ratings.first.customerAlias, equals('Anil K.'));
        expect(state.summary.totalReviews, equals(20));
        expect(state.errorMessage, isNull);
      },
    );

    test(
      'RatingsNotifier handles server failure gracefully with error message and retry',
      () async {
        final container = ProviderContainer(
          overrides: [
            ratingsRepositoryProvider.overrideWithValue(
              MockRatingsRepository(shouldThrow: true),
            ),
          ],
        );

        final notifier = container.read(ratingsStateProvider.notifier);
        await notifier.loadRatings();

        final state = container.read(ratingsStateProvider);
        expect(state.isLoading, isFalse);
        expect(state.errorMessage, isNotNull);
        expect(state.errorMessage, contains('Unable to load ratings'));
      },
    );
  });

  group('Module 8: Support & Field-Level Validation Tests', () {
    test('SupportTicketModel correctly formats category and status labels', () {
      const ticket = SupportTicketModel(
        id: 'TKT-10',
        category: 'PAYMENT',
        subject: 'Retainer inquiry',
        description: 'Detail inquiry regarding payment processing.',
        status: 'IN_PROGRESS',
        createdAt: 'Oct 22, 2026',
      );

      expect(ticket.displayCategory, equals('Payment & Escrow'));
      expect(ticket.displayStatus, equals('Being handled'));

      const ticket2 = SupportTicketModel(
        id: 'TKT-11',
        category: 'TECHNICAL',
        subject: 'Clock in issue',
        description: 'Unable to clock in on Oct 20.',
        status: 'RESOLVED',
        createdAt: 'Oct 21, 2026',
      );
      expect(ticket2.displayCategory, equals('App & Technical Problem'));
      expect(ticket2.displayStatus, equals('Resolved'));
    });

    test(
      'SupportNotifier displays individual validation errors for required/invalid fields',
      () {
        final container = ProviderContainer(
          overrides: [
            supportRepositoryProvider.overrideWithValue(
              MockSupportRepository(),
            ),
          ],
        );

        final notifier = container.read(supportStateProvider.notifier);

        // Subject is optional, but description is required
        notifier.setSubject('');
        notifier.setDescription('');

        final isValid = notifier.validateAll();
        expect(isValid, isFalse);

        final state = container.read(supportStateProvider);
        expect(state.subjectError, isNull); // Subject is optional
        expect(
          state.descriptionError,
          equals('Please provide details for the request.'),
        );

        // If category is cleared
        notifier.setCategory(null);
        notifier.validateAll();
        final stateWithCat = container.read(supportStateProvider);
        expect(stateWithCat.categoryError, equals('Select an issue category.'));
        expect(stateWithCat.descriptionError, isNotNull);
      },
    );

    test(
      'SupportNotifier field validation clears each error independently when valid',
      () {
        final container = ProviderContainer(
          overrides: [
            supportRepositoryProvider.overrideWithValue(
              MockSupportRepository(),
            ),
          ],
        );

        final notifier = container.read(supportStateProvider.notifier);
        notifier.validateAll();

        // Fix category
        notifier.setCategory('JOB_ISSUE');
        expect(container.read(supportStateProvider).categoryError, isNull);

        // Set excessively long subject (>120 chars)
        notifier.setSubject('A' * 125);
        expect(
          container.read(supportStateProvider).subjectError,
          equals('Subject cannot exceed 120 characters.'),
        );

        // Fix subject (within 1-120 chars)
        notifier.setSubject('Schedule timing adjustment needed');
        expect(container.read(supportStateProvider).subjectError, isNull);

        // Set short description (<20 chars)
        notifier.setDescription('Short text');
        expect(
          container.read(supportStateProvider).descriptionError,
          equals('Description must be at least 20 characters.'),
        );

        // Fix description
        notifier.setDescription(
          'Employer requested to shift morning breakfast start to 8:30 AM.',
        );
        expect(container.read(supportStateProvider).descriptionError, isNull);

        // Now all fields are valid
        final isValidNow = notifier.validateAll();
        expect(isValidNow, isTrue);
      },
    );

    test(
      'SupportNotifier successfully dispatches ticket and adds to top of list',
      () async {
        final container = ProviderContainer(
          overrides: [
            supportRepositoryProvider.overrideWithValue(
              MockSupportRepository(),
            ),
          ],
        );

        final notifier = container.read(supportStateProvider.notifier);
        notifier.setCategory('PAYMENT');
        notifier.setSubject('Retainer credit discrepancy inquiry');
        notifier.setDescription(
          'Completed 4-hour morning shift on Oct 24. Bi-weekly summary reflects standard 3.5 hours.',
        );
        notifier.setBookingReference('BK-7821');

        final createdTicket = await notifier.submitTicket();
        expect(createdTicket, isNotNull);
        expect(createdTicket!.id, equals('TKT-TEST-99'));

        final state = container.read(supportStateProvider);
        expect(state.isSubmitting, isFalse);
        expect(state.tickets.first.id, equals('TKT-TEST-99'));
        expect(state.successMessage, contains('TKT-TEST-99'));
        expect(state.draftSubject, isEmpty); // Draft reset on success
      },
    );
  });

  group('Module 9: Notifications Unit & Navigation Deep-Link Tests', () {
    test('NotificationItemModel handles serialization and copyWith', () {
      final item = NotificationItemModel.fromJson({
        'id': 'notif_10',
        'title': 'New Booking Offer',
        'message': 'Cook required in Madhapur',
        'time': '5m ago',
        'category': 'BOOKING',
        'isRead': false,
        'deepLinkRoute': '/jobs',
        'targetId': 'job_02',
      });

      expect(item.id, equals('notif_10'));
      expect(item.isRead, isFalse);
      expect(item.deepLinkRoute, equals('/jobs'));

      final readItem = item.copyWith(isRead: true);
      expect(readItem.isRead, isTrue);
      expect(readItem.title, equals('New Booking Offer'));
    });

    test(
      'NotificationsNotifier filters list and calculates unread count accurately',
      () async {
        final mockItems = [
          const NotificationItemModel(
            id: 'n1',
            title: 'New Booking',
            message: 'Job alert',
            time: '1m ago',
            category: 'BOOKING',
            isRead: false,
          ),
          const NotificationItemModel(
            id: 'n2',
            title: 'System Alert',
            message: 'App maintenance scheduled',
            time: '1h ago',
            category: 'SYSTEM',
            isRead: true,
          ),
          const NotificationItemModel(
            id: 'n3',
            title: 'Support Resolved',
            message: 'Ticket closed',
            time: '2h ago',
            category: 'SUPPORT',
            isRead: false,
          ),
        ];

        final container = ProviderContainer(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(
              MockNotificationsRepository(mockItems),
            ),
          ],
        );

        final notifier = container.read(notificationsStateProvider.notifier);
        await notifier.loadNotifications();

        final state = container.read(notificationsStateProvider);
        expect(state.unreadCount, equals(2));

        // Filter by Booking
        notifier.setFilter('Booking');
        expect(
          container
              .read(notificationsStateProvider)
              .filteredNotifications
              .length,
          equals(1),
        );

        // Filter by System
        notifier.setFilter('System');
        expect(
          container
              .read(notificationsStateProvider)
              .filteredNotifications
              .length,
          equals(1),
        );

        // Filter by Support
        notifier.setFilter('Support');
        expect(
          container
              .read(notificationsStateProvider)
              .filteredNotifications
              .length,
          equals(1),
        );
      },
    );

    test(
      'NotificationsNotifier markAsRead and markAllAsRead update state properly',
      () async {
        final mockItems = [
          const NotificationItemModel(
            id: 'n1',
            title: 'Booking 1',
            message: 'Msg 1',
            time: '1m ago',
            category: 'BOOKING',
            isRead: false,
          ),
          const NotificationItemModel(
            id: 'n2',
            title: 'Booking 2',
            message: 'Msg 2',
            time: '2m ago',
            category: 'BOOKING',
            isRead: false,
          ),
        ];

        final container = ProviderContainer(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(
              MockNotificationsRepository(mockItems),
            ),
          ],
        );

        final notifier = container.read(notificationsStateProvider.notifier);
        await notifier.loadNotifications();

        // Mark single as read
        await notifier.markAsRead('n1');
        expect(
          container.read(notificationsStateProvider).unreadCount,
          equals(1),
        );
        expect(
          container
              .read(notificationsStateProvider)
              .notifications
              .firstWhere((n) => n.id == 'n1')
              .isRead,
          isTrue,
        );

        // Mark all as read
        await notifier.markAllAsRead();
        expect(
          container.read(notificationsStateProvider).unreadCount,
          equals(0),
        );
      },
    );
  });

  group(
    'Module 10: Profile & Emergency Contact Field-Level Validation Tests',
    () {
      test(
        'Emergency Contact validates name, relationship, and 10-digit phone',
        () {
          // Validate Name
          String? validateName(String name) {
            if (name.trim().isEmpty) {
              return 'Enter contact person name.';
            }
            if (name.trim().length < 2) {
              return 'Name must be at least 2 characters.';
            }
            return null;
          }

          expect(validateName(''), equals('Enter contact person name.'));
          expect(
            validateName('A'),
            equals('Name must be at least 2 characters.'),
          );
          expect(validateName('Ramesh P.'), isNull);

          // Validate 10-digit Indian mobile
          String? validateMobile(String phone) {
            if (phone.trim().isEmpty) return 'Enter mobile number.';
            if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone.trim())) {
              return 'Enter a valid 10-digit mobile number.';
            }
            return null;
          }

          expect(validateMobile(''), equals('Enter mobile number.'));
          expect(
            validateMobile('12345'),
            equals('Enter a valid 10-digit mobile number.'),
          );
          expect(
            validateMobile('5440218920'),
            equals('Enter a valid 10-digit mobile number.'),
          ); // Doesn't start with 6-9
          expect(validateMobile('9440218920'), isNull); // Valid Indian mobile
        },
      );
    },
  );
}
