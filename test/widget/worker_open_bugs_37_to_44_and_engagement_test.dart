import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/constants/category_engagement_config.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step4_reference_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step6_preferences_screen.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_category_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_message_model.dart';
import 'package:sevanest_worker_app/features/support/data/models/support_ticket_model.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/domain/repositories/support_repository.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/create_support_request_screen.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_ticket_detail_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/state/work_profile_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Category-Specific Engagement Requirements', () {
    test('Verifies canonical engagement mapping and example requirements for all 6 categories', () {
      final maid = CategoryEngagementConfig.resolve('House Maid');
      expect(maid.categoryName, 'House Maid');
      expect(maid.exampleRequirement, 'Cleaning, utensils, basic household support');
      expect(maid.allowedEngagements.map((e) => e.label).toList(), [
        'Part-time',
        'Full-time',
        'Live-in',
      ]);

      final driver = CategoryEngagementConfig.resolve('Driver');
      expect(driver.categoryName, 'Driver');
      expect(driver.exampleRequirement, 'Personal/family driver, temporary driver');
      expect(driver.allowedEngagements.map((e) => e.label).toList(), [
        'Hourly',
        'Daily',
        'Monthly',
      ]);

      final cook = CategoryEngagementConfig.resolve('Cook');
      expect(cook.categoryName, 'Cook');
      expect(cook.exampleRequirement, 'Breakfast/lunch/dinner preparation');
      expect(cook.allowedEngagements.map((e) => e.label).toList(), [
        'Part-time',
        'Monthly',
      ]);

      final babysitter = CategoryEngagementConfig.resolve('Babysitter');
      expect(babysitter.categoryName, 'Babysitter');
      expect(babysitter.exampleRequirement, 'Child supervision and basic care');
      expect(babysitter.allowedEngagements.map((e) => e.label).toList(), [
        'Hourly',
        'Full-time',
      ]);

      final elderly = CategoryEngagementConfig.resolve('Elderly Care Helper');
      expect(elderly.categoryName, 'Elderly Care Helper');
      expect(elderly.exampleRequirement, 'Non-clinical assistance and companionship');
      expect(elderly.allowedEngagements.map((e) => e.label).toList(), [
        'Shift',
        'Full-time',
      ]);

      final cleaning = CategoryEngagementConfig.resolve('Cleaning Helper');
      expect(cleaning.categoryName, 'Cleaning Helper');
      expect(cleaning.exampleRequirement, 'Deep/basic cleaning assistance');
      expect(cleaning.allowedEngagements.map((e) => e.label).toList(), [
        'One-time',
        'Hourly',
      ]);
    });
  });

  group('BUG-38: Language Names Formatted on Work Profile Card', () {
    test('DisplayFormatters.formatLanguage translates ISO codes to full names', () {
      expect(DisplayFormatters.formatLanguage('en'), 'English');
      expect(DisplayFormatters.formatLanguage('hi'), 'Hindi');
      expect(DisplayFormatters.formatLanguage('te'), 'Telugu');
      expect(DisplayFormatters.formatLanguage('ta'), 'Tamil');
      expect(DisplayFormatters.formatLanguage('kn'), 'Kannada');
      expect(DisplayFormatters.formatLanguage('mr'), 'Marathi');
      expect(DisplayFormatters.formatLanguage('English'), 'English');
    });

    testWidgets('Work Profile Screen renders full language names instead of short codes', (tester) async {
      const mockProfile = WorkProfileModel(
        name: 'Ramesh Patel',
        languages: ['en', 'hi', 'te'],
        expectedSalary: 25000,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workProfileStateProvider.overrideWith(
              () => _MockWorkProfileNotifier(mockProfile),
            ),
          ],
          child: const MaterialApp(
            home: WorkProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('English, Hindi, Telugu'), findsOneWidget);
      expect(find.text('en, hi, te'), findsNothing);
    });
  });

  group('BUG-28: Persistent +91 prefix on contact number fields', () {
    testWidgets('Step 10 Previous Employer contact field has visible +91 prefix before focus', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: KycUploadScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the +91 text in the supervisor contact number field
      expect(find.text('+91'), findsWidgets);
    });
  });

  group('BUG-40: Ticket details header overflow protection', () {
    testWidgets('Ticket details AppBar renders title without overflow for long UUIDs', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supportRepositoryProvider.overrideWithValue(_FakeSupportRepository()),
          ],
          child: const MaterialApp(
            home: SupportTicketDetailScreen(
              ticketId: '01a21684-f6d9-73eb-8d94-c36199120e0a',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(AppBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('BUG-41: Support Request Custom Other Field', () {
    testWidgets('Selecting Other Assistance renders custom text field to specify issue', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supportRepositoryProvider.overrideWithValue(_FakeSupportRepository()),
          ],
          child: const MaterialApp(
            home: CreateSupportRequestScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the category dropdown
      final dropdownFinder = find.byType(DropdownButton<String>);
      expect(dropdownFinder, findsOneWidget);

      await tester.tap(dropdownFinder);
      await tester.pumpAndSettle();

      // Select 'Other Assistance'
      final otherOption = find.text('Other Assistance').last;
      await tester.tap(otherOption);
      await tester.pumpAndSettle();

      // Custom field appears
      expect(find.byKey(const Key('otherIssueCategoryField')), findsOneWidget);
      expect(find.text('Please specify your issue'), findsOneWidget);
    });
  });

  group('BUG-43: Review Status Back Navigation Button', () {
    testWidgets('VerificationStatusScreen AppBar displays back button when canPop is true', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).push(
                      MaterialPageRoute(
                        builder: (_) => const VerificationStatusScreen(),
                      ),
                    );
                  },
                  child: const Text('Open Status'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Status'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(VerificationStatusScreen), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Open Status'), findsOneWidget);
    });
  });

  group('BUG-007: Duplicate Registered Mobile Validation for Referee', () {
    test('PhoneNumberUtils.areSame detects duplicate phone numbers with or without prefixes', () {
      expect(PhoneNumberUtils.areSame('9876543210', '+91 98765 43210'), isTrue);
      expect(PhoneNumberUtils.areSame('+919876543210', '9876543210'), isTrue);
      expect(PhoneNumberUtils.areSame('9876543210', '9123456789'), isFalse);
    });
  });
}

class _MockWorkProfileNotifier extends WorkProfileNotifier {
  final WorkProfileModel _profile;
  _MockWorkProfileNotifier(this._profile);

  @override
  WorkProfileState build() {
    return WorkProfileState(
      profile: _profile,
      isLoading: false,
    );
  }

  @override
  Future<void> loadData() async {}
}

class _FakeSupportRepository implements SupportRepository {
  @override
  Future<SupportTicketModel?> getTicketById(String id) async {
    return SupportTicketModel(
      id: id,
      category: 'APP_PROBLEM',
      subject: '01a21684-f6d9-73eb-8d94-c36199120e0a',
      description: 'Support ticket description',
      status: 'OPEN',
      createdAt: '2026-11-27T10:00:00Z',
    );
  }

  @override
  Future<List<SupportTicketMessageModel>> getTicketMessages(String ticketId) async => [];

  @override
  Future<List<SupportCategoryModel>> getCategories() async => [
        const SupportCategoryModel(
          id: '1',
          code: 'APP_PROBLEM',
          name: 'App Problem',
          description: 'Help with app',
        ),
        const SupportCategoryModel(
          id: '2',
          code: 'OTHER',
          name: 'Other Assistance',
          description: 'Other issues',
        ),
      ];

  @override
  Future<List<SupportTicketModel>> getTickets({String? statusFilter}) async => [];

  @override
  Future<SupportTicketModel> createTicket({
    required String category,
    String? subject,
    required String description,
    String? bookingReference,
  }) async =>
      throw UnimplementedError();

  @override
  Future<SupportTicketMessageModel> postTicketMessage(String ticketId, String body) async =>
      throw UnimplementedError();
}
