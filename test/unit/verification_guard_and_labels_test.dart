import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/verification_route_guard.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

void main() {
  group('DisplayFormatters & toDisplayLabel tests', () {
    test(
      'formats workflow and technical enums to clean title case without underscores',
      () {
        expect('IN_PROGRESS'.toDisplayLabel(), 'In Progress');
        expect('ACTION_REQUIRED'.toDisplayLabel(), 'Action Required');
        expect('UNDER_REVIEW'.toDisplayLabel(), 'Under Review');
        expect('IN_REVIEW'.toDisplayLabel(), 'Under Review');
        expect('NOT_STARTED'.toDisplayLabel(), 'Not Started');
        expect('FULL_TIME'.toDisplayLabel(), 'Full Time');
        expect('PART_TIME'.toDisplayLabel(), 'Part Time');
        expect('LIVE_IN'.toDisplayLabel(), 'Live In');
        expect('HALF_DAY'.toDisplayLabel(), 'Half Day');
        expect('ON_LEAVE'.toDisplayLabel(), 'On Leave');
        expect('work_profile'.toDisplayLabel(), 'Work Profile');
        expect('verification_pending'.toDisplayLabel(), 'Verification Pending');
        expect('INTERVIEW_SET'.toDisplayLabel(), 'Interview Set');
        expect('POLICE_CLEARANCE'.toDisplayLabel(), 'Police Clearance');
      },
    );

    test('formats arbitrary snake_case strings safely', () {
      expect('my_custom_status'.toDisplayLabel(), 'My Custom Status');
      expect(
        'document_rejection_reason'.toDisplayLabel(),
        'Document Rejection Reason',
      );
    });

    test('handles empty and null values gracefully', () {
      expect(null.toDisplayLabel(), '');
      expect(''.toDisplayLabel(), '');
      expect('   '.toDisplayLabel(), '');
      expect('Clean String'.toDisplayLabel(), 'Clean String');
    });

    test('formatApplicationReference produces 4 characters and 8 digits', () {
      // Null or empty fallback
      expect(
        DisplayFormatters.formatApplicationReference(null),
        'SEVA20268849',
      );
      expect(DisplayFormatters.formatApplicationReference(''), 'SEVA20268849');

      // UUID input formats to 4 characters + 8 digits
      final ref1 = DisplayFormatters.formatApplicationReference(
        '01a13e43-7984-73cb-a6e8-a23bbfe9287f',
      );
      expect(ref1, equals('SEVA50317599'));
      expect(ref1.length, equals(12));
      expect(RegExp(r'^[A-Z]{4}\d{8}$').hasMatch(ref1), isTrue);

      final ref2 = DisplayFormatters.formatApplicationReference(
        '019a1234-5678-7000-8000-000000000000',
      );
      expect(ref2.length, equals(12));
      expect(RegExp(r'^[A-Z]{4}\d{8}$').hasMatch(ref2), isTrue);

      // Existing 4 characters + 8 digits is preserved
      expect(
        DisplayFormatters.formatApplicationReference('SEVA12345678'),
        equals('SEVA12345678'),
      );
      expect(
        DisplayFormatters.formatApplicationReference('seva-87654321'),
        equals('SEVA87654321'),
      );
    });
  });

  group('VerificationRouteGuard tests', () {
    testWidgets(
      'blocks access to protected feature when worker is unverified',
      (tester) async {
        const unverifiedStatus = VerificationStatusModel(
          level: 'UNDER_REVIEW',
          requiredChecks: [],
          checks: [],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingStateProvider.overrideWith(
                () => _MockOnboardingNotifier(unverifiedStatus),
              ),
            ],
            child: const MaterialApp(
              home: VerificationRouteGuard(
                featureName: 'Job Opportunities',
                child: Text('PROTECTED_JOB_CONTENT'),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Protected content must NOT be displayed
        expect(find.text('PROTECTED_JOB_CONTENT'), findsNothing);

        // Access restriction UI must be displayed
        expect(find.text('Verification Required'), findsOneWidget);
        expect(find.text('Status: Under Review'), findsOneWidget);
        expect(
          find.textContaining('Access to Job Opportunities is restricted'),
          findsOneWidget,
        );
        expect(find.text('Check Verification Status'), findsOneWidget);
      },
    );

    testWidgets('shows Resubmit Documents button when action is required', (
      tester,
    ) async {
      const actionRequiredStatus = VerificationStatusModel(
        level: 'ACTION_REQUIRED',
        requiredChecks: [],
        checks: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingStateProvider.overrideWith(
              () => _MockOnboardingNotifier(actionRequiredStatus),
            ),
          ],
          child: const MaterialApp(
            home: VerificationRouteGuard(
              featureName: 'Job Opportunities',
              child: Text('PROTECTED_JOB_CONTENT'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('PROTECTED_JOB_CONTENT'), findsNothing);
      expect(find.text('Status: Action Required'), findsOneWidget);
      expect(find.text('Resubmit Documents'), findsOneWidget);
      expect(find.text('Check Verification Status'), findsOneWidget);
    });

    testWidgets('strictly blocks access when status is VERIFIED without commercial activation', (
      tester,
    ) async {
      const verifiedOnlyStatus = VerificationStatusModel(
        level: 'VERIFIED',
        applicationStatus: 'VERIFIED',
        requiredChecks: [],
        checks: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingStateProvider.overrideWith(
              () => _MockOnboardingNotifier(verifiedOnlyStatus),
            ),
          ],
          child: const MaterialApp(
            home: VerificationRouteGuard(
              featureName: 'Job Opportunities',
              child: Text('PROTECTED_JOB_CONTENT'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Protected content MUST NOT be displayed
      expect(find.text('PROTECTED_JOB_CONTENT'), findsNothing);
      expect(find.text('Awaiting Operations Activation'), findsOneWidget);
    });

    testWidgets('allows access to protected feature when worker is commercially ACTIVE', (
      tester,
    ) async {
      const activeStatus = VerificationStatusModel(
        level: 'VERIFIED',
        applicationStatus: 'ACTIVE',
        requiredChecks: [],
        checks: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingStateProvider.overrideWith(
              () => _MockOnboardingNotifier(activeStatus),
            ),
          ],
          child: const MaterialApp(
            home: VerificationRouteGuard(
              featureName: 'Job Opportunities',
              child: Text('PROTECTED_JOB_CONTENT'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Protected content MUST be displayed
      expect(find.text('PROTECTED_JOB_CONTENT'), findsOneWidget);
      expect(find.text('Verification Required'), findsNothing);
    });
  });

  group('Field-level validation tests', () {
    testWidgets(
      'LoginScreen shows inline field error below mobile input without bottom SnackBar',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const ProviderScope(child: MaterialApp(home: LoginScreen())),
        );

        await tester.pumpAndSettle();

        // Tap Continue without entering phone number
        final button = find.widgetWithText(ElevatedButton, 'Continue');
        expect(button, findsOneWidget);
        await tester.tap(button);
        await tester.pumpAndSettle();

        // Inline error must appear directly below field
        expect(find.text('Please enter your mobile number'), findsOneWidget);

        // No SnackBar should be present
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'OtpVerificationScreen shows inline field error below digit inputs without bottom SnackBar',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: OtpVerificationScreen(mobileNumber: '9876543210'),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Tap Verify and Continue without filling 6 digits
        final button = find.widgetWithText(
          ElevatedButton,
          'Verify and Continue',
        );
        expect(button, findsOneWidget);
        await tester.tap(button);
        await tester.pumpAndSettle();

        // Inline error message must appear
        expect(
          find.text('Please enter the complete 6-digit code.'),
          findsOneWidget,
        );

        // No SnackBar should be present
        expect(find.byType(SnackBar), findsNothing);
      },
    );
  });

  group('VerificationStatusModel & CheckViewModel domain logic tests', () {
    test('VerificationStatusModel correctly identifies verified state', () {
      const verified = VerificationStatusModel(
        level: 'VERIFIED',
        requiredChecks: ['IDENTITY', 'ADDRESS'],
        checks: [
          CheckViewModel(
            checkType: 'IDENTITY',
            status: 'APPROVED',
            required: true,
          ),
          CheckViewModel(
            checkType: 'ADDRESS',
            status: 'APPROVED',
            required: true,
          ),
        ],
      );

      expect(verified.isVerified, isTrue);
      expect(verified.isInProgress, isFalse);
      expect(verified.isNotStarted, isFalse);
      expect(verified.allRequiredApproved, isTrue);
    });

    test(
      'VerificationStatusModel detects unapproved required checks correctly',
      () {
        const inProgress = VerificationStatusModel(
          level: 'IN_PROGRESS',
          requiredChecks: ['IDENTITY', 'ADDRESS'],
          checks: [
            CheckViewModel(
              checkType: 'IDENTITY',
              status: 'APPROVED',
              required: true,
            ),
            CheckViewModel(
              checkType: 'ADDRESS',
              status: 'SUBMITTED',
              required: true,
            ),
          ],
        );

        expect(inProgress.isVerified, isFalse);
        expect(inProgress.isInProgress, isTrue);
        expect(inProgress.allRequiredApproved, isFalse);
      },
    );

    test('CheckViewModel status getters return correct boolean flags', () {
      const approved = CheckViewModel(
        checkType: 'IDENTITY',
        status: 'APPROVED',
        required: true,
      );
      expect(approved.isApproved, isTrue);
      expect(approved.isRejected, isFalse);
      expect(approved.isPendingReview, isFalse);
      expect(approved.isActionable, isFalse);
      expect(approved.displayStatus, 'Approved');

      const rejected = CheckViewModel(
        checkType: 'ADDRESS',
        status: 'REJECTED',
        required: true,
        remarks: 'Document blurry',
      );
      expect(rejected.isApproved, isFalse);
      expect(rejected.isRejected, isTrue);
      expect(rejected.isPendingReview, isFalse);
      expect(rejected.isActionable, isTrue);
      expect(rejected.displayStatus, 'Needs Correction');

      const submitted = CheckViewModel(
        checkType: 'POLICE_VERIFICATION',
        status: 'SUBMITTED',
        required: false,
      );
      expect(submitted.isApproved, isFalse);
      expect(submitted.isPendingReview, isTrue);
      expect(submitted.isActionable, isFalse);
      expect(submitted.displayStatus, 'Submitted');

      const recheck = CheckViewModel(
        checkType: 'SKILL_CERTIFICATE',
        status: 'RECHECK_DUE',
        required: false,
      );
      expect(recheck.isRecheckDue, isTrue);
      expect(recheck.isActionable, isTrue);
      expect(recheck.displayStatus, 'Re-check Due');
    });

    test('CheckViewModel displayCheckType formats supported check types', () {
      expect(
        const CheckViewModel(
          checkType: 'IDENTITY',
          status: 'NOT_SUBMITTED',
          required: true,
        ).displayCheckType,
        'Identity Proof (Aadhaar)',
      );
      expect(
        const CheckViewModel(
          checkType: 'ADDRESS',
          status: 'NOT_SUBMITTED',
          required: true,
        ).displayCheckType,
        'Residential Address Proof',
      );
      expect(
        const CheckViewModel(
          checkType: 'POLICE_VERIFICATION',
          status: 'NOT_SUBMITTED',
          required: false,
        ).displayCheckType,
        'Police Verification & Clearance',
      );
      expect(
        const CheckViewModel(
          checkType: 'SKILL_CERTIFICATE',
          status: 'NOT_SUBMITTED',
          required: false,
        ).displayCheckType,
        'Skill Certificate',
      );
      expect(
        const CheckViewModel(
          checkType: 'LICENSE',
          status: 'NOT_SUBMITTED',
          required: false,
        ).displayCheckType,
        'Trade / Driving License',
      );
    });
  });
}

class _MockOnboardingNotifier extends OnboardingNotifier {
  final VerificationStatusModel _status;
  _MockOnboardingNotifier(this._status);

  @override
  OnboardingWizardState build() {
    return OnboardingWizardState(verificationStatus: _status);
  }
}
