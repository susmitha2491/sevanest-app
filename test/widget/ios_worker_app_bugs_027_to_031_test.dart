import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/constants/category_engagement_config.dart';
import 'package:sevanest_worker_app/core/storage/local_draft_storage.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/domain/repositories/work_booking_repository.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/availability_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/safety/data/models/safety_model.dart';
import 'package:sevanest_worker_app/features/safety/data/repositories/safety_repository_impl.dart';
import 'package:sevanest_worker_app/features/safety/domain/repositories/safety_repository.dart';
import 'package:sevanest_worker_app/features/safety/presentation/screens/safety_blocked_users_screen.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/data/repositories/work_profile_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/domain/repositories/work_profile_repository.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';

class _TestWorkBookingRepo implements WorkBookingRepository {
  final List<WorkBookingModel> items;
  _TestWorkBookingRepo(this.items);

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

class _TestSafetyRepo implements SafetyRepository {
  int reportCalls = 0;
  String? lastBookingId;
  String? lastReasonCode;
  String? lastNote;
  bool? lastAlsoBlock;

  @override
  Future<List<SafetyBlockModel>> listBlocks() async => const [];

  @override
  Future<SafetyBlockModel> blockCustomer({
    required String bookingId,
    String? reason,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> unblockCustomer(String blockId) async {}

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
    return SafetyReportModel(
      id: 'rep-$reportCalls',
      reasonCode: reasonCode,
      createdAt: '2026-12-01T10:00:00Z',
    );
  }
}

const _bookingUuid = '01a1ce19-53f3-716d-a2f9-86f9ec31c76b';
const _sampleBooking = WorkBookingModel(
  id: _bookingUuid,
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
  group('BUG-IOS-WA-027: Missing Close Button in Report Safety Incident', () {
    testWidgets('Displays visible (X) Close button and dismisses without submitting unsaved edits',
        (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final safetyRepo = _TestSafetyRepo();
      final bookingRepo = _TestWorkBookingRepo([_sampleBooking]);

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

      final closeBtn = find.byKey(const Key('closeSafetyReportButton'));
      expect(closeBtn, findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('reportBookingIdField')),
        'BK-01A1CE19',
      );
      await tester.enterText(
        find.byKey(const Key('reportDetailedNoteField')),
        'Unsaved note text that should be discarded on close',
      );
      await tester.pumpAndSettle();

      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      expect(find.text('Report Safety Incident'), findsNothing);
      expect(safetyRepo.reportCalls, 0);

      // Reopening opens clean without leaked unsaved draft
      await tester.tap(find.text('Report Incident / Block'));
      await tester.pumpAndSettle();
      final bookingField = tester.widget<TextField>(
        find.byKey(const Key('reportBookingIdField')),
      );
      final noteField = tester.widget<TextField>(
        find.byKey(const Key('reportDetailedNoteField')),
      );
      expect(bookingField.controller?.text, isEmpty);
      expect(noteField.controller?.text, isEmpty);
    });
  });

  group('BUG-IOS-WA-028: Incorrect Required/Optional Field Labels', () {
    testWidgets('Removes Optional from Detailed Note, marks required fields with *, and requires note on submit',
        (tester) async {
      final safetyRepo = _TestSafetyRepo();
      final bookingRepo = _TestWorkBookingRepo([_sampleBooking]);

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

      expect(find.textContaining('Optional'), findsNothing);
      expect(find.text('Detailed Note *', findRichText: true), findsOneWidget);
      expect(find.text('Booking Reference / ID *', findRichText: true), findsOneWidget);
      expect(find.text('Incident Category *', findRichText: true), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('reportBookingIdField')),
        'BK-01A1CE19',
      );
      await tester.tap(find.byKey(const Key('submitSafetyReportButton')));
      await tester.pumpAndSettle();

      expect(safetyRepo.reportCalls, 0);
      expect(
        find.text('Please enter a detailed note describing the incident.'),
        findsOneWidget,
      );
    });
  });

  group('BUG-IOS-WA-029: Permanent Block Unselected by Default', () {
    testWidgets('Defaults to unchecked and sends alsoBlock=false unless explicitly selected',
        (tester) async {
      final safetyRepo = _TestSafetyRepo();
      final bookingRepo = _TestWorkBookingRepo([_sampleBooking]);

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

      // 1. Open dialog -> Block checkbox must be unselected by default
      await tester.tap(find.text('Report Incident / Block'));
      await tester.pumpAndSettle();

      final checkboxFinder = find.byKey(const Key('blockCustomerCheckbox'));
      expect(
        tester.widget<CheckboxListTile>(checkboxFinder).value,
        isFalse,
      );

      await tester.enterText(
        find.byKey(const Key('reportBookingIdField')),
        'BK-01A1CE19',
      );
      await tester.enterText(
        find.byKey(const Key('reportDetailedNoteField')),
        'Hostile behaviour during shift.',
      );
      await tester.tap(find.byKey(const Key('submitSafetyReportButton')));
      await tester.pumpAndSettle();

      expect(safetyRepo.reportCalls, 1);
      expect(safetyRepo.lastAlsoBlock, isFalse);

      // 2. Reopen and explicitly select permanent block -> sends alsoBlock=true
      await tester.tap(find.text('Report Incident / Block'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<CheckboxListTile>(checkboxFinder).value,
        isFalse,
      );
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CheckboxListTile>(checkboxFinder).value,
        isTrue,
      );

      await tester.enterText(
        find.byKey(const Key('reportBookingIdField')),
        'BK-01A1CE19',
      );
      await tester.enterText(
        find.byKey(const Key('reportDetailedNoteField')),
        'Repeated verbal harassment; permanent block requested.',
      );
      await tester.tap(find.byKey(const Key('submitSafetyReportButton')));
      await tester.pumpAndSettle();

      expect(safetyRepo.reportCalls, 2);
      expect(safetyRepo.lastAlsoBlock, isTrue);
    });
  });

  group('BUG-IOS-WA-030: Cancel Button Alignment and Visibility', () {
    for (final viewport in [const Size(320, 568), const Size(390, 844)]) {
      testWidgets(
          'Cancel & Submit Report are visibly aligned side-by-side and Cancel does not submit (${viewport.width.toInt()}x${viewport.height.toInt()})',
          (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final safetyRepo = _TestSafetyRepo();
        final bookingRepo = _TestWorkBookingRepo([_sampleBooking]);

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

        final cancelFinder = find.byKey(const Key('cancelSafetyReportButton'));
        final submitFinder = find.byKey(const Key('submitSafetyReportButton'));
        expect(cancelFinder, findsOneWidget);
        expect(submitFinder, findsOneWidget);

        final cancelRect = tester.getRect(cancelFinder);
        final submitRect = tester.getRect(submitFinder);
        expect(cancelRect.height, greaterThanOrEqualTo(44));
        expect(cancelRect.center.dy, closeTo(submitRect.center.dy, 2.0));
        expect(cancelRect.right, lessThanOrEqualTo(submitRect.left));
        expect(submitRect.right, lessThanOrEqualTo(viewport.width));

        await tester.enterText(
          find.byKey(const Key('reportBookingIdField')),
          'BK-01A1CE19',
        );
        await tester.enterText(
          find.byKey(const Key('reportDetailedNoteField')),
          'Valid note that should be cancelled without submit',
        );
        await tester.tap(cancelFinder);
        await tester.pumpAndSettle();

        expect(find.text('Report Safety Incident'), findsNothing);
        expect(safetyRepo.reportCalls, 0);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('BUG-IOS-WA-031: Working Role-Based Availability Customization', () {
    test('role-specific time slots adapt to selected roles and validate ranges',
        () {
      final cookSlots = CategoryEngagementConfig.recommendedTimeSlotsForRoles(
        const ['Cook'],
      );
      expect(
        cookSlots.map((s) => s.label),
        containsAll([
          'Morning (Breakfast)',
          'Midday (Lunch)',
          'Evening (Dinner)',
        ]),
      );

      final driverSlots = CategoryEngagementConfig.recommendedTimeSlotsForRoles(
        const ['Driver'],
      );
      expect(
        driverSlots.map((s) => s.label),
        containsAll(['Morning Commute', 'Daytime Duty', 'Evening / Late']),
      );

      final elderlySlots =
          CategoryEngagementConfig.recommendedTimeSlotsForRoles(
        const ['cat-elder'],
        roleCategoryIds: const ['cat-elder'],
        categories: const [
          {'id': 'cat-elder', 'name': 'Elderly Care Helper'},
        ],
      );
      expect(
        elderlySlots.map((s) => s.label),
        containsAll(['Morning Care', 'Evening Care', 'Late Night Care']),
      );

      expect(
        CategoryEngagementConfig.validateTimeRange('14:00', '10:00'),
        isNotNull,
      );
      expect(
        CategoryEngagementConfig.validateTimeRange('10:00', '10:00'),
        isNotNull,
      );
      expect(
        CategoryEngagementConfig.validateTimeRange('18:00', '24:00'),
        isNull,
      );
    });

    testWidgets(
        'WorkProfileScreen shows Cook-specific slots, validates custom window, and submits updated timeWindows',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final workProfileRepo = _TestWorkProfileRepo(
        WorkProfileModel(
          id: 'worker-1',
          name: 'Meera Devi',
          categoryIds: const ['cat-cook'],
          categoryNames: const ['Cook'],
          areaIds: const ['area-1'],
          areaNames: const ['Madhapur'],
          engagementPreference: 'PART_TIME',
          timeWindows: const [
            {'start': '08:00', 'end': '18:00'},
          ],
          expectedSalary: 12000,
          salaryPeriod: 'MONTH',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workProfileRepositoryProvider.overrideWithValue(workProfileRepo),
          ],
          child: const MaterialApp(home: WorkProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Edit on "Work Areas & Schedule" card
      final editButtons = find.text('Edit');
      expect(editButtons, findsWidgets);
      await tester.ensureVisible(editButtons.at(2));
      await tester.tap(editButtons.at(2));
      await tester.pumpAndSettle();

      // Cook role-specific availability options appear
      expect(find.text('For: Cook'), findsOneWidget);
      expect(
        find.byKey(const Key('roleTimeSlotChip_06:00_10:00')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('roleTimeSlotChip_10:30_14:30')),
        findsOneWidget,
      );

      // Save initially disabled (no changes yet)
      final saveFinder = find.byKey(const Key('savePreferencesButton'));
      expect(tester.widget<ElevatedButton>(saveFinder).onPressed, isNull);

      // Select Cook Breakfast slot -> Save becomes enabled
      await tester.ensureVisible(
        find.byKey(const Key('roleTimeSlotChip_06:00_10:00')),
      );
      await tester.tap(find.byKey(const Key('roleTimeSlotChip_06:00_10:00')));
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(saveFinder).onPressed, isNotNull);

      // Open custom time picker, test invalid range (18:00 -> 12:00)
      await tester.ensureVisible(
        find.byKey(const Key('addCustomTimeWindowButton')),
      );
      await tester.tap(find.byKey(const Key('addCustomTimeWindowButton')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('customStartDropdown')));
      await tester.tap(find.byKey(const Key('customStartDropdown')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('18:00'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('18:00').last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('confirmCustomTimeWindowButton')),
      );
      await tester.pumpAndSettle();
      expect(find.text('End time must be after start time.'), findsOneWidget);

      // Pick valid end time (21:00) and add slot
      await tester.tap(find.byKey(const Key('customEndDropdown')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('21:00'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('21:00').last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('confirmCustomTimeWindowButton')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('customTimeSlotChip_18:00_21:00')),
        findsOneWidget,
      );

      // Save changes and verify backend payload preserves contract
      await tester.ensureVisible(saveFinder);
      await tester.tap(saveFinder);
      await tester.pumpAndSettle();

      expect(workProfileRepo.availabilityUpdateCalls, 1);
      expect(workProfileRepo.lastAreaIds, ['area-1']);
      expect(workProfileRepo.lastEngagementPreference, 'PART_TIME');
      expect(
        workProfileRepo.lastTimeWindows,
        containsAll([
          {'start': '08:00', 'end': '18:00'},
          {'start': '06:00', 'end': '10:00'},
          {'start': '18:00', 'end': '21:00'},
        ]),
      );
      expect(find.textContaining('06:00 - 10:00'), findsOneWidget);
    });

    testWidgets(
        'AvailabilityScreen displays Driver-specific timings from selected roles and submits custom slots',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draftStorage = _TestDraftStorage()
        ..draft = {
          'roles': ['Driver'],
          'roleCategoryIds': ['cat-driver'],
        };
      final onboardingRepo = _TestOnboardingRepo(draftStorage: draftStorage);

      final container = ProviderContainer(
        overrides: [
          draftStorageProvider.overrideWithValue(draftStorage),
          onboardingRepositoryProvider.overrideWithValue(onboardingRepo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(onboardingStateProvider.notifier).loadInitialProgress();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            routes: {
              '/': (_) => const AvailabilityScreen(),
              RouteNames.kycUpload: (_) =>
                  const Scaffold(body: Text('KYC Upload Target')),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('For: Driver'), findsOneWidget);
      expect(find.text('Morning Commute'), findsOneWidget);
      expect(find.text('Daytime Duty'), findsOneWidget);
      expect(find.text('Evening / Late'), findsOneWidget);

      await tester.tap(find.text('Morning Commute'));
      await tester.pumpAndSettle();

      // Add custom hours 19:00 - 21:30
      await tester.ensureVisible(
        find.byKey(const Key('onboardingAddCustomTimeButton')),
      );
      await tester.tap(find.byKey(const Key('onboardingAddCustomTimeButton')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboardingCustomStart')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('19:00'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('19:00').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboardingCustomEnd')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('21:30'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('21:30').last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('onboardingConfirmCustomTimeButton')),
      );
      await tester.pumpAndSettle();

      // Choose Daily basis & amount
      await tester.ensureVisible(find.text('Daily'));
      await tester.tap(find.text('Daily'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '750');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(onboardingRepo.lastTimeWindows, isNotNull);
      expect(
        onboardingRepo.lastTimeWindows!.map((w) => '${w['start']}-${w['end']}'),
        containsAll(['07:00-12:00', '19:00-21:30']),
      );
      expect(find.text('KYC Upload Target'), findsOneWidget);
    });
  });
}

class _TestWorkProfileRepo implements WorkProfileRepository {
  WorkProfileModel profile;
  int availabilityUpdateCalls = 0;
  String? lastEngagementPreference;
  List<String>? lastAreaIds;
  List<Map<String, dynamic>>? lastTimeWindows;

  _TestWorkProfileRepo(this.profile);

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas() async => const [
        {'id': 'area-1', 'name': 'Madhapur'},
        {'id': 'area-2', 'name': 'Kukatpally'},
      ];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [
        {'id': 'cat-cook', 'name': 'Cook'},
        {'id': 'cat-driver', 'name': 'Driver'},
      ];

  @override
  Future<WorkProfileModel> getWorkProfile() async => profile;

  @override
  Future<void> updateAvailability({
    required String engagementPreference,
    required List<String> areaIds,
    required List<Map<String, dynamic>> timeWindows,
  }) async {
    availabilityUpdateCalls++;
    lastEngagementPreference = engagementPreference;
    lastAreaIds = List<String>.from(areaIds);
    lastTimeWindows = timeWindows
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
    profile = profile.copyWith(
      engagementPreference: engagementPreference,
      areaIds: areaIds,
      timeWindows: lastTimeWindows,
    );
  }

  @override
  Future<void> updateProfile({
    required int experienceYears,
    required List<String> languages,
    required int expectedSalary,
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}
}

class _TestDraftStorage implements LocalDraftStorage {
  Map<String, dynamic>? draft;

  @override
  Future<void> clearOnboardingDraft() async => draft = null;

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async => draft;

  @override
  Future<String?> getPreferredLanguage() async => 'en';

  @override
  Future<bool> isFirstLaunchCompleted() async => true;

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> value) async {
    draft = Map<String, dynamic>.from(value);
  }

  @override
  Future<void> setFirstLaunchCompleted() async {}

  @override
  Future<void> setPreferredLanguage(String lang) async {}
}

class _TestOnboardingRepo implements OnboardingRepository {
  _TestOnboardingRepo({this.draftStorage});

  final _TestDraftStorage? draftStorage;
  List<Map<String, dynamic>>? lastTimeWindows;

  @override
  Future<void> clearDraft() async => draftStorage?.clearOnboardingDraft();

  @override
  Future<void> confirmDocumentUpload(String documentId) async {}

  @override
  Future<void> confirmPhotoUpload(String photoId) async {}

  @override
  Future<void> createProfile({
    required String name,
    String? dateOfBirth,
    String? gender,
  }) async {}

  @override
  Future<Map<String, dynamic>?> getDraft() async =>
      draftStorage?.getOnboardingDraft();

  @override
  Future<String?> getPhotoUrl() async => null;

  @override
  Future<Map<String, dynamic>?> getPricingGuidance({
    required String category,
    String? areaId,
    String? engagement,
  }) async =>
      null;

  @override
  Future<WorkerProfileModel?> getProfile() async => null;

  @override
  Future<List<Map<String, dynamic>>> getReferences() async => const [];

  @override
  Future<Map<String, dynamic>?> getServiceAreaById(String areaId) async =>
      null;

  @override
  Future<List<Map<String, dynamic>>> getServiceAreas({String? city}) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> getServiceCategories() async => const [
        {'id': 'cat-driver', 'name': 'Driver'},
      ];

  @override
  Future<Map<String, dynamic>?> getServiceCategoryById(
    String categoryId,
  ) async =>
      null;

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'NOT_STARTED',
        applicationStatus: 'DRAFT',
      );

  @override
  Future<DocumentUploadInstructionModel> requestDocumentUpload({
    required String checkType,
    required String contentType,
    required int sizeBytes,
  }) async =>
      throw UnimplementedError();

  @override
  Future<DocumentUploadInstructionModel> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>?> resolveServiceArea({
    required double latitude,
    required double longitude,
  }) async =>
      null;

  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async =>
      draftStorage?.saveOnboardingDraft(draft);

  @override
  Future<WorkerProfileModel> setCriminalDeclaration({
    required bool hasCriminalRecord,
    String? details,
    required bool accepted,
  }) async =>
      const WorkerProfileModel(name: 'Driver');

  @override
  Future<void> setReferences(List<Map<String, dynamic>> references) async {}

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {}

  @override
  Future<void> submitProfileForVerification([Map<String, dynamic>? data]) async {}

  @override
  Future<void> updateAvailability({
    String? engagementPreference,
    List<String>? areaIds,
    List<Map<String, dynamic>>? timeWindows,
  }) async {
    lastTimeWindows = timeWindows
        ?.map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
  }

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {}

  @override
  Future<void> updateRoles(List<String> categoryIds) async {}

  @override
  Future<void> uploadDocumentFile({
    required String uploadUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {}
}
