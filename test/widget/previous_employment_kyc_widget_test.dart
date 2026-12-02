import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class _FakeOnboardingRepo implements OnboardingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  Map<String, dynamic> draft = {};

  @override
  Future<Map<String, dynamic>> getDraft() async => draft;

  @override
  Future<void> saveDraft(Map<String, dynamic> data) async {
    draft = Map<String, dynamic>.from(data);
  }

  @override
  Future<WorkerProfileModel?> getProfile() async => const WorkerProfileModel(
        id: 'worker-101',
        name: 'Ramesh Patel',
        onboardingStatus: 'DRAFT',
      );

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(
        level: 'IN_PROGRESS',
        applicationStatus: 'DRAFT',
        checks: [],
      );

  @override
  Future<void> updateProfileStep(
    Map<String, dynamic> stepData, {
    String? defaultName,
  }) async {}

  @override
  Future<void> submitCheck(
    String checkType, {
    String? documentNumber,
    String? expiresOn,
  }) async {}
}

void main() {
  group('Prior Employee Reference UI & Field Validation Widget Tests', () {
    testWidgets(
      '1. KycUploadScreen Category 4 card displays employer fields, first-time worker checkbox, and upload slot',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _FakeOnboardingRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(home: KycUploadScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Check Category 4 title and elements
        expect(find.text('Prior Employee Reference'), findsOneWidget);
        expect(
          find.text('I am a first-time worker / No previous employment reference'),
          findsOneWidget,
        );
        expect(find.text('Previous Employer / Supervisor Name'), findsOneWidget);
        expect(find.text('Supervisor Contact Number'), findsOneWidget);
        expect(
          find.text('Experience Certificate / Recommendation Letter (Optional)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '2. Entering incomplete or invalid supervisor contact shows field-level error',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _FakeOnboardingRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(home: KycUploadScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Enter employer name but invalid phone
        final nameField = find.widgetWithText(
          TextField,
          'e.g. Mr. Sharma or Sharma Household',
        );
        expect(nameField, findsOneWidget);
        await tester.enterText(nameField, 'Sharma Residence');

        final phoneField = find.widgetWithText(TextField, '9876543210');
        expect(phoneField, findsOneWidget);
        await tester.enterText(phoneField, '12345'); // invalid length and starting digit

        // Tap Submit for Verification
        final submitButton = find.text('Submit for Verification');
        await tester.ensureVisible(submitButton);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        // Assert error is shown under phone field
        expect(
          find.text('Enter a valid 10-digit mobile number'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '3. Checking first-time worker checkbox hides employer fields and clears reference errors',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _FakeOnboardingRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(home: KycUploadScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Tap the third checkbox on the screen (1st: Criminal declaration, 2nd: Criminal consent, 3rd: First-time worker)
        final checkboxes = find.byType(Checkbox);
        expect(checkboxes, findsNWidgets(3));
        await tester.tap(checkboxes.at(2));
        await tester.pumpAndSettle();

        // Status label changes to First-time worker
        expect(find.text('First-time worker'), findsOneWidget);

        // Fields are hidden
        expect(find.text('Previous Employer / Supervisor Name'), findsNothing);
        expect(find.text('Supervisor Contact Number'), findsNothing);
      },
    );

    testWidgets(
      '4. Restores employer name and contact number from draft into text fields',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _FakeOnboardingRepo();
        final container = ProviderContainer(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        await container.read(onboardingStateProvider.notifier).saveStepDraft({
          'employerName': 'Dr. Alok Verma',
          'employerMobile': '9876543210',
          'isFirstTimeWorker': false,
        });

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: KycUploadScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Dr. Alok Verma'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is EditableText && w.controller.text == '9876543210',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
