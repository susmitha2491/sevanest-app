import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/app/onboarding_flow.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';

void main() {
  group('OnboardingFlow.resumeRoute', () {
    test('starts at profile photo for an empty draft', () {
      expect(
        OnboardingFlow.resumeRoute(const <String, dynamic>{}, null),
        RouteNames.profilePhoto,
      );
    });

    test('resumes at personal details after a photo is saved', () {
      expect(
        OnboardingFlow.resumeRoute(const {
          'profilePhotoPath': '/tmp/photo.jpg',
          'profilePhotoConfirmed': true,
        }, null),
        RouteNames.personalDetails,
      );
    });

    test('resumes at address after personal details', () {
      expect(
        OnboardingFlow.resumeRoute(const {'dateOfBirth': '1996-04-12'}, null),
        RouteNames.address,
      );
    });

    test('resumes at work experience after services are saved', () {
      expect(
        OnboardingFlow.resumeRoute(const {
          'roleCategoryIds': ['cat_1'],
          'roles': ['Cook'],
        }, null),
        RouteNames.workExperience,
      );
    });

    test('resumes at work preferences after experience is saved', () {
      expect(
        OnboardingFlow.resumeRoute(const {
          'languages': ['en', 'hi'],
          'experienceYears': 3,
        }, null),
        RouteNames.workPreferences,
      );
    });

    test('resumes at availability after preferences are saved', () {
      expect(
        OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'FULL_TIME',
          'areaIds': ['area_1'],
          'salaryCadence': 'Per Month',
        }, null),
        RouteNames.availability,
      );
    });

    test('resumes at KYC upload once availability is saved', () {
      expect(
        OnboardingFlow.resumeRoute(const {
          'shifts': ['Morning'],
          'salaryCadence': 'Per Month',
          'timeWindows': [
            {'start': '06:00', 'end': '12:00'},
          ],
        }, null),
        RouteNames.kycUpload,
      );
    });

    test('resumes at availability for FULL_TIME after preferences saved', () {
      expect(
        OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'FULL_TIME',
          'areaIds': ['area_1', 'area_2'],
        }, null),
        RouteNames.availability,
      );
    });

    test('resumes at availability for LIVE_IN after preferences saved', () {
      expect(
        OnboardingFlow.resumeRoute(const {
          'engagementPreference': 'LIVE_IN',
          'areaIds': ['area_1'],
        }, null),
        RouteNames.availability,
      );
    });

    test(
      'resumes at availability for PART_TIME after preferences saved',
      () {
        expect(
          OnboardingFlow.resumeRoute(const {
            'engagementPreference': 'PART_TIME',
            'areaIds': ['area_1'],
          }, null),
          RouteNames.availability,
        );
      },
    );

    test('resumes at KYC success after upload completes', () {
      expect(
        OnboardingFlow.resumeRoute(const {'kycUploaded': true}, null),
        RouteNames.kycSuccess,
      );
    });

    test('falls back to backend profile data for saved addresses', () {
      const profile = WorkerProfileModel(
        name: 'Ananya Sharma',
        address: WorkerAddressModel(
          line: 'Flat 402',
          area: 'Indiranagar',
          city: 'Bengaluru',
          pincode: '560038',
        ),
      );
      expect(
        OnboardingFlow.resumeRoute(const <String, dynamic>{}, profile),
        RouteNames.workProfile,
      );
    });
  });
}
