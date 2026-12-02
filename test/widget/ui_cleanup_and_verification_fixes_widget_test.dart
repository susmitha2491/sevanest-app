import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/profile_tab_screen.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/domain/repositories/jobs_repository.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';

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
    id: 'w_1',
    mobile: '9876543210',
    name: 'Anita Sharma',
  );

  @override
  Future<VerificationStatusModel> getVerificationStatus() async =>
      const VerificationStatusModel(level: 'NOT_STARTED');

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

void main() {
  group('Requirement 6: Police Clearance Checkbox Unchecked by Default', () {
    testWidgets('KycUploadScreen criminal consent checkbox starts false', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingRepositoryProvider.overrideWithValue(
              _FakeOnboardingRepo(),
            ),
          ],
          child: const MaterialApp(home: KycUploadScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Find the consent checkbox (second checkbox in the criminal declaration card)
      final checkboxes = tester.widgetList<Checkbox>(find.byType(Checkbox));
      expect(checkboxes.length, greaterThanOrEqualTo(2));

      final consentCheckbox = checkboxes.elementAt(1);
      expect(consentCheckbox.value, isFalse);
    });
  });

  group('Requirement 7 & 10: Jobs Screen Dashboard Simplification', () {
    testWidgets('Jobs screen has no static Online badge and no Earnings card', (
      tester,
    ) async {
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
          ],
          child: const MaterialApp(home: JobsOpportunityListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Static Online/Offline badge must be absent
      expect(find.text('Online'), findsNothing);
      expect(find.text('Offline'), findsNothing);

      // Figma Earnings & Target card must be absent
      expect(find.text("THIS WEEK'S EARNINGS"), findsNothing);
      expect(find.text("TARGET"), findsNothing);
    });
  });

  group('Requirement 7 & 8: Profile Screen Cleanup', () {
    testWidgets(
      'Profile tab screen removes App Language, Active Devices, and Wallet menu tiles',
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
            ],
            child: const MaterialApp(home: ProfileTabScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Removed tiles
        expect(find.text('App Language'), findsNothing);
        expect(find.text('Active Devices & Logins'), findsNothing);
        expect(find.text('Wallet & Earnings Dashboard'), findsNothing);
        expect(find.text('Payout Bank Account'), findsNothing);
        expect(find.text('May Payout'), findsNothing);

        // Retained essential tiles
        expect(find.text('Trust & Verification Center'), findsOneWidget);
        expect(find.text('Documents & Certificates'), findsOneWidget);
        expect(find.text('Ratings & Feedback'), findsOneWidget);
        expect(find.text('Emergency Contact & Nominee'), findsOneWidget);
        expect(find.text('Help & Support Desk'), findsOneWidget);
      },
    );
  });
}
