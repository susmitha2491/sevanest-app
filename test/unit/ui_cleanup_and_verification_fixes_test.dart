import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/onboarding_flow.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/domain/entities/kyc_document_category.dart';

void main() {
  group('Requirement 1: Shift Selection for ALL Four Work Types', () {
    test(
      'OnboardingFlow routes FULL_TIME to availability for shift selection',
      () {
        final route = OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'FULL_TIME',
          'areaIds': ['area_1', 'area_2'],
        }, null);
        expect(route, RouteNames.availability);
      },
    );

    test(
      'OnboardingFlow routes LIVE_IN to availability for shift selection',
      () {
        final route = OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'LIVE_IN',
          'areaIds': ['area_3'],
        }, null);
        expect(route, RouteNames.availability);
      },
    );

    test(
      'OnboardingFlow routes PART_TIME to availability for shift selection',
      () {
        final route = OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'PART_TIME',
          'areaIds': ['area_4'],
        }, null);
        expect(route, RouteNames.availability);
      },
    );

    test(
      'OnboardingFlow routes HOURLY to availability for shift selection',
      () {
        final route = OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'HOURLY',
          'areaIds': ['area_5'],
        }, null);
        expect(route, RouteNames.availability);
      },
    );

    test(
      'OnboardingFlow advances to kycUpload only once timeWindows are configured',
      () {
        final route = OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'FULL_TIME',
          'areaIds': ['area_1'],
          'timeWindows': [
            {'day': 'MONDAY', 'start': '08:00', 'end': '16:00'},
          ],
        }, null);
        expect(route, RouteNames.kycUpload);
      },
    );
  });

  group('Requirement 2: Consolidate Skill Certificate / License', () {
    test('KycCategoryConfig has single canonical skill category', () {
      final skillConfigs = KycCategoryConfig.all
          .where((c) => c.type == KycCategoryType.skill)
          .toList();
      expect(skillConfigs.length, 1);
      expect(skillConfigs.first.title, 'Skill Certificate / License');
      expect(
        skillConfigs.first.aliases,
        containsAll(['SKILL_CERTIFICATE', 'SKILL', 'LICENSE']),
      );
    });
  });

  group('Requirement 3 & 4: Prior Employee Reference Title and Status Evaluation', () {
    test(
      'KycCategoryConfig reference title is strictly Prior Employee Reference',
      () {
        final refConfig = KycCategoryConfig.all.firstWhere(
          (c) => c.type == KycCategoryType.reference,
        );
        expect(refConfig.title, 'Prior Employee Reference');
        expect(refConfig.checkType, 'PREVIOUS_EMPLOYMENT');
        expect(
          refConfig.aliases,
          containsAll([
            'PREVIOUS_EMPLOYMENT',
            'EMPLOYMENT',
            'REFERENCE',
            'REFERENCES',
            'PRIOR_REFERENCE',
            'EXPERIENCE_LETTER',
          ]),
        );
      },
    );

    test(
      'evaluateStatus returns SUBMITTED when backend check has documents uploaded',
      () {
        final refConfig = KycCategoryConfig.all.firstWhere(
          (c) => c.type == KycCategoryType.reference,
        );

        const statusModel = VerificationStatusModel(
          level: 'IN_PROGRESS',
          checks: [
            CheckViewModel(
              checkType: 'PREVIOUS_EMPLOYMENT',
              status: 'NOT_SUBMITTED',
              required: false,
              documents: [DocumentViewModel(id: 'doc_123', status: 'UPLOADED')],
            ),
          ],
        );

        final status = refConfig.evaluateStatus(statusModel: statusModel);
        expect(status.isSubmitted, isTrue);
        expect(status.statusLabel, 'Submitted');
      },
    );

    test(
      'evaluateStatus returns SUBMITTED when profile has previousEmployer details',
      () {
        final refConfig = KycCategoryConfig.all.firstWhere(
          (c) => c.type == KycCategoryType.reference,
        );

        const profile = WorkerProfileModel(
          id: 'w_1',
          mobile: '9876543210',
          name: 'Anita',
          previousEmployer: PreviousEmployerModel(
            name: 'Verma Residence',
            mobile: '9876543211',
          ),
        );

        final status = refConfig.evaluateStatus(profile: profile);
        expect(status.isSubmitted, isTrue);
        expect(status.statusLabel, 'Submitted');
      },
    );

    test(
      'evaluateStatus returns SUBMITTED when draft has reference uploaded flag',
      () {
        final refConfig = KycCategoryConfig.all.firstWhere(
          (c) => c.type == KycCategoryType.reference,
        );

        final status = refConfig.evaluateStatus(
          draft: {'isReferenceUploaded': true},
        );
        expect(status.isSubmitted, isTrue);
        expect(status.statusLabel, 'Submitted');
      },
    );
  });

  group('Requirement 9: Standardize Booking IDs Across Application', () {
    test(
      'formatBookingReference formats UUID into clean #BK-xxxxxxxx reference',
      () {
        const rawUuid = '01a1af9a-1300-7696-bff5-6dadfff39d84';
        final formatted = DisplayFormatters.formatBookingReference(rawUuid);
        expect(formatted, '#BK-01A1AF9A');
      },
    );

    test(
      'formatBookingReference preserves existing BK-xxxx formatted references',
      () {
        expect(DisplayFormatters.formatBookingReference('BK-7821'), '#BK-7821');
        expect(
          DisplayFormatters.formatBookingReference('#BK-7821'),
          '#BK-7821',
        );
      },
    );

    test('formatBookingReference handles backendRef override', () {
      const rawUuid = '01a1af9a-1300-7696-bff5-6dadfff39d84';
      final formatted = DisplayFormatters.formatBookingReference(
        rawUuid,
        backendRef: 'BK-4521',
      );
      expect(formatted, '#BK-4521');
    });

    test(
      'WorkBookingModel and JobOpportunityModel use standardized booking reference',
      () {
        final booking = WorkBookingModel.fromJson({
          'id': '01a1af9a-1300-7696-bff5-6dadfff39d84',
          'title': 'Cooking Shift',
        });
        expect(booking.referenceId, '#BK-01A1AF9A');

        final job = JobOpportunityModel.fromJson({
          'id': '01a1af9a-1300-7696-bff5-6dadfff39d84',
          'title': 'Housekeeping Job',
        });
        expect(job.bookingNumber, '#BK-01A1AF9A');
      },
    );
  });
}
