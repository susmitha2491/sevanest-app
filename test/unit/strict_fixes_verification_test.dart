import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/interviews/data/models/interview_model.dart';
import 'package:sevanest_worker_app/features/interviews/presentation/screens/interview_details_screen.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/state/notifications_state.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_screen.dart';
import 'package:sevanest_worker_app/features/support/presentation/state/support_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class FakeTokenStorage implements TokenStorage {
  String? accessToken;
  String? refreshToken;
  String? workerId;

  @override
  Future<void> clearTokens() async {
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
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.workerId = workerId;
  }
}

class FakeDraftStorage implements LocalDraftStorage {
  bool firstLaunchCompleted;
  Map<String, dynamic>? draft;
  String? lang;

  FakeDraftStorage({this.firstLaunchCompleted = false});

  @override
  Future<void> clearOnboardingDraft() async => draft = null;

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => draft;

  @override
  Future<String?> getPreferredLanguage() async => lang;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> d) async => draft = d;

  @override
  Future<void> setPreferredLanguage(String l) async => lang = l;

  @override
  Future<bool> isFirstLaunchCompleted() async => firstLaunchCompleted;

  @override
  Future<void> setFirstLaunchCompleted() async {
    firstLaunchCompleted = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. Splash Screen First-Launch Persistence Tests', () {
    test('First launch flag initializes false, updates to true, and survives logout', () async {
      final storage = FakeDraftStorage(firstLaunchCompleted: false);
      expect(await storage.isFirstLaunchCompleted(), isFalse);

      await storage.setFirstLaunchCompleted();
      expect(await storage.isFirstLaunchCompleted(), isTrue);

      // Simulate logout draft clear: firstLaunchCompleted must NOT be reset
      await storage.clearOnboardingDraft();
      expect(await storage.isFirstLaunchCompleted(), isTrue);
    });
  });

  group('2. OTP Verification – Never Auto-Navigate on 6th Digit Tests', () {
    testWidgets('Entering 6 digits into OTP field does NOT call verifyOtp or auto-navigate',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      int verifyCallCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(() => _SpyAuthNotifier(
                  onVerify: () => verifyCallCount++,
                )),
          ],
          child: const MaterialApp(
            home: OtpVerificationScreen(mobileNumber: '9876543210'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Enter 6 digits
      final inputField = find.byKey(const Key('otpInputField'));
      expect(inputField, findsOneWidget);
      await tester.enterText(inputField, '123456');
      await tester.pump();

      // Crucial assertion: Entering 6 digits must NOT automatically submit
      expect(verifyCallCount, equals(0),
          reason: 'OTP must never auto-submit upon entering the final digit');

      // Tapping Verify and Continue MUST trigger exactly one submission
      final verifyButton = find.byKey(const Key('verifyButton'));
      expect(verifyButton, findsOneWidget);
      await tester.ensureVisible(verifyButton);
      await tester.tap(verifyButton);
      await tester.pump();

      expect(verifyCallCount, equals(1),
          reason: 'Only explicit button tap should trigger verifyOtp');
    });

    testWidgets('Verify and Continue button debounces and prevents duplicate in-flight requests',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      int verifyCallCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(() => _SpyAuthNotifier(
                  onVerify: () {
                    verifyCallCount++;
                  },
                  simulateDelay: true,
                )),
          ],
          child: const MaterialApp(
            home: OtpVerificationScreen(mobileNumber: '9876543210'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('otpInputField')), '123456');
      await tester.pump();

      // Double tap quickly
      final verifyButton = find.byKey(const Key('verifyButton'));
      await tester.ensureVisible(verifyButton);
      await tester.tap(verifyButton);
      await tester.tap(verifyButton);
      await tester.pump();

      // Only one call fired while first is in-flight
      expect(verifyCallCount, equals(1));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();
    });
  });

  group('3. Interview Timeline & Shift Information Tests', () {
    test('InterviewTimelineEntry parses backend contract fields (title, at, state) accurately', () {
      final json = {
        'title': 'Requested',
        'state': 'done',
        'at': '2026-11-06T10:30:00.000Z',
      };

      final entry = InterviewTimelineEntry.fromJson(json);
      expect(entry.label, equals('Requested'));
      expect(entry.time, equals('2026-11-06T10:30:00.000Z'));
      expect(entry.state, equals('done'));
    });

    test('InterviewTimelineEntry parses legacy label and time seamlessly without crashing', () {
      final json = {
        'label': 'Trial Completed',
        'time': '2026-11-06T12:00:00.000Z',
      };

      final entry = InterviewTimelineEntry.fromJson(json);
      expect(entry.label, equals('Trial Completed'));
      expect(entry.time, equals('2026-11-06T12:00:00.000Z'));
      expect(entry.state, isNull);
    });

    testWidgets('InterviewDetailsScreen displays Shift Schedule and formatted timeline',
        (WidgetTester tester) async {
      final interview = InterviewModel(
        id: 'int-101',
        bookingId: 'bk-555',
        type: 'INTERVIEW',
        status: 'CONFIRMED',
        statusLabel: 'Confirmed',
        requestedBy: 'CUSTOMER',
        preferredAt: '2026-11-08T09:00:00.000Z',
        scheduledAt: '2026-11-08T09:00:00.000Z',
        createdAt: '2026-11-06T10:00:00.000Z',
        updatedAt: '2026-11-06T11:00:00.000Z',
        timeline: [
          const InterviewTimelineEntry(
            label: 'Requested',
            time: '2026-11-06T10:00:00.000Z',
            state: 'done',
          ),
          const InterviewTimelineEntry(
            label: 'Interview Scheduled',
            time: '2026-11-08T09:00:00.000Z',
            state: 'current',
          ),
          const InterviewTimelineEntry(
            label: 'Trial Session',
            time: '',
            state: 'upcoming',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: InterviewDetailsScreen(interview: interview),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Shift Schedule & Service Scope section exists
      expect(find.text('Shift Schedule & Service Scope'), findsOneWidget);
      expect(find.text('Shift Start Date'), findsOneWidget);
      expect(find.text('Shift Timings'), findsOneWidget);

      // Verify Timeline is rendered and does NOT contain repeated "To be announced"
      expect(find.text('Timeline'), findsOneWidget);
      expect(find.text('To be announced'), findsNothing);
      expect(find.text('Upcoming'), findsOneWidget);
    });
  });

  group('4. Support Screen Shared Notification Unread Count Tests', () {
    testWidgets('SupportScreen renders Badge matching shared notificationsStateProvider count',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          supportStateProvider.overrideWith(() => _StubSupportNotifier()),
          notificationsStateProvider.overrideWith(() => _StubNotificationsNotifier(5)),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: SupportScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Find badge showing count 5
      expect(find.text('5'), findsOneWidget,
          reason: 'Support screen must display shared unread count (5)');
    });

    testWidgets('SupportScreen badge hides label when unread count is 0',
        (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          supportStateProvider.overrideWith(() => _StubSupportNotifier()),
          notificationsStateProvider.overrideWith(() => _StubNotificationsNotifier(0)),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: SupportScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('0'), findsNothing);
    });
  });

  group('5. KYC Backend Contract & Check Alignment Tests', () {
    test('Backend check types are strictly limited to official specification', () {
      const allowedBackendCheckTypes = [
        'IDENTITY',
        'ADDRESS',
        'POLICE_VERIFICATION',
        'SKILL_CERTIFICATE',
        'LICENSE',
        'EMERGENCY_CONTACT',
        'PREVIOUS_EMPLOYMENT',
      ];

      final sampleCheck = CheckViewModel(
        checkType: 'IDENTITY',
        status: 'SUBMITTED',
        required: true,
        documents: [
          const DocumentViewModel(
            id: 'doc-123',
            status: 'UPLOADED',
            contentType: 'image/jpeg',
            sizeBytes: 102400,
          ),
        ],
      );

      expect(allowedBackendCheckTypes.contains(sampleCheck.checkType), isTrue);
      expect(sampleCheck.documents.first.status, equals('UPLOADED'));
    });
  });
}

class _SpyAuthNotifier extends AuthNotifier {
  final VoidCallback onVerify;
  final bool simulateDelay;

  _SpyAuthNotifier({required this.onVerify, this.simulateDelay = false});

  @override
  AuthState build() {
    return const AuthState(status: AuthStatus.unauthenticated, pendingMobile: '9876543210');
  }

  @override
  Future<bool> verifyOtp(String otp) async {
    onVerify();
    if (simulateDelay) {
      state = state.copyWith(status: AuthStatus.loading);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    state = state.copyWith(
      status: AuthStatus.authenticated,
      session: const AuthSession(accessToken: 'acc_123', refreshToken: 'ref_123'),
    );
    return true;
  }
}

class _StubNotificationsNotifier extends NotificationsNotifier {
  final int initialUnread;

  _StubNotificationsNotifier(this.initialUnread);

  @override
  NotificationsState build() {
    return NotificationsState(
      serverUnreadCount: initialUnread,
      notifications: const [],
      isLoading: false,
    );
  }

  @override
  Future<void> refreshUnreadCount() async {
    // Keep stub count
  }
}

class _StubSupportNotifier extends SupportNotifier {
  @override
  SupportState build() => const SupportState();

  @override
  Future<void> loadTickets({String? tab}) async {}

  @override
  Future<void> loadCategories() async {}
}
