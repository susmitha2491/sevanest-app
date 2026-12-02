import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/utils/age_validation_utils.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/personal_details_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class MockWidgetOnboardingRepo implements OnboardingRepository {
  WorkerProfileModel? profile;
  Map<String, dynamic>? draft;

  @override
  Future<WorkerProfileModel?> getProfile() async => profile;

  @override
  Future<void> createProfile({required String name, String? dateOfBirth, String? gender}) async {
    profile = WorkerProfileModel(
      name: name,
      dateOfBirth: dateOfBirth,
      gender: gender,
      onboardingStatus: 'DRAFT',
    );
  }

  @override
  Future<void> updateProfileStep(Map<String, dynamic> stepData, {String? defaultName}) async {
    profile = (profile ?? const WorkerProfileModel(name: 'Worker')).copyWith(
      name: stepData['name'] as String?,
      dateOfBirth: stepData['dateOfBirth'] as String?,
      gender: stepData['gender'] as String?,
    );
  }

  @override
  Future<Map<String, dynamic>?> getDraft() async => draft;

  @override
  Future<void> saveDraft(Map<String, dynamic> d) async {
    draft = d;
  }

  @override
  Future<void> clearDraft() async {
    draft = null;
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(level: 'BASIC', applicationStatus: 'DRAFT');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('PersonalDetailsScreen displays validation error when DOB is missing',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockRepo = MockWidgetOnboardingRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(
          home: PersonalDetailsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify screen title
    expect(find.text('Tell us about yourself'), findsOneWidget);

    // Enter name
    final nameField = find.byType(TextField).first;
    await tester.enterText(nameField, 'Ramesh Kumar');
    await tester.pump();

    // Tap "Continue" without selecting DOB
    final continueButton = find.text('Continue');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    // Expect "Please select your date of birth" error
    expect(find.text('Please select your date of birth'), findsOneWidget);
  });

  testWidgets(
      'DOB picker dynamically constrains CupertinoDatePicker maximumDate and maximumYear to 18-year cutoff',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockRepo = MockWidgetOnboardingRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(
          home: PersonalDetailsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap the Date of Birth field
    final dobField = find.text('Select your date of birth');
    expect(dobField, findsOneWidget);
    await tester.tap(dobField);
    await tester.pumpAndSettle();

    // Verify modal bottom sheet opened
    expect(find.byKey(const Key('dobCupertinoDatePicker')), findsOneWidget);
    final datePicker = tester.widget<CupertinoDatePicker>(
      find.byKey(const Key('dobCupertinoDatePicker')),
    );

    final expectedMaxDob = AgeValidationUtils.getMaximumSelectableDob();
    expect(datePicker.maximumDate?.year, equals(expectedMaxDob.year));
    expect(datePicker.maximumDate?.month, equals(expectedMaxDob.month));
    expect(datePicker.maximumDate?.day, equals(expectedMaxDob.day));
    expect(datePicker.maximumYear, equals(expectedMaxDob.year));

    final expectedMinDob = AgeValidationUtils.getMinimumSelectableDob();
    expect(datePicker.minimumYear, equals(expectedMinDob.year));

    // Tap Done to confirm initial date
    final doneButton = find.byKey(const Key('dobPickerDoneButton'));
    expect(doneButton, findsOneWidget);
    await tester.tap(doneButton);
    await tester.pumpAndSettle();

    // Date picker bottom sheet should be dismissed
    expect(find.byKey(const Key('dobCupertinoDatePicker')), findsNothing);

    // Initial valid date should be selected and formatted on the screen
    expect(find.text('Select your date of birth'), findsNothing);
    expect(find.text('Workers must be at least 18 years old to register.'), findsNothing);
  });

  testWidgets(
      'Attempting to select underage date in picker sheet shows validation error and blocks completion',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockRepo = MockWidgetOnboardingRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(
          home: PersonalDetailsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap the Date of Birth field
    await tester.tap(find.text('Select your date of birth'));
    await tester.pumpAndSettle();

    final datePickerFinder = find.byKey(const Key('dobCupertinoDatePicker'));
    expect(datePickerFinder, findsOneWidget);
    final datePicker = tester.widget<CupertinoDatePicker>(datePickerFinder);

    // Trigger onDateTimeChanged with an underage date (e.g., 16 years old)
    final underageDate = DateTime.now().subtract(const Duration(days: 365 * 16));
    datePicker.onDateTimeChanged(underageDate);
    await tester.pumpAndSettle();

    // Bottom sheet should display "Workers must be at least 18 years old to register."
    expect(find.byKey(const Key('dobPickerSheetError')), findsOneWidget);
    expect(
      find.text('Workers must be at least 18 years old to register.'),
      findsOneWidget,
    );

    // Tap Done button
    await tester.tap(find.byKey(const Key('dobPickerDoneButton')));
    await tester.pumpAndSettle();

    // Bottom sheet must NOT dismiss when date is underage
    expect(find.byKey(const Key('dobCupertinoDatePicker')), findsOneWidget);
    expect(
      find.text('Workers must be at least 18 years old to register.'),
      findsWidgets,
    );
  });
}

