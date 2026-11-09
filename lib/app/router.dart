import 'package:flutter/material.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/app/verification_route_guard.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/register_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/splash_screen.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/worker_home_screen.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/interview_schedule_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/onboarding_wizard_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/personal_details_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_experience_screen.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';

abstract final class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.splash:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SplashScreen(),
        );

      case RouteNames.login:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const LoginScreen(),
        );

      case RouteNames.register:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const RegisterScreen(),
        );

      case RouteNames.otpVerification:
        final mobile = settings.arguments as String?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => OtpVerificationScreen(mobileNumber: mobile),
        );

      case RouteNames.personalDetails:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const PersonalDetailsScreen(),
        );

      case RouteNames.address:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const AddressScreen(),
        );

      case RouteNames.workExperience:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const WorkExperienceScreen(),
        );

      case RouteNames.onboarding:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const OnboardingWizardScreen(),
        );

      case RouteNames.verificationStatus:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationStatusScreen(),
        );

      case RouteNames.home:
        final tabIndex = settings.arguments as int? ?? 0;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VerificationRouteGuard(
            featureName: 'the Worker Home Dashboard',
            child: WorkerHomeScreen(initialTabIndex: tabIndex),
          ),
        );

      case RouteNames.jobs:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Job Opportunities',
            child: JobsOpportunityListScreen(),
          ),
        );

      case RouteNames.interviewSchedule:
        final job =
            settings.arguments as JobOpportunityModel? ??
            const JobOpportunityModel(
              id: 'job_01',
              bookingNumber: 'BK-2026-0912',
              serviceTitle: 'Morning Household Cook & Kitchen Helper',
              serviceCategory: 'COOKING',
              customerName: 'Sunita R. (Villa 14)',
              areaName: 'Jubilee Hills',
              city: 'Hyderabad',
              monthlyRate: 9500,
              engagementType: 'PART_TIME',
              timings: '07:00 AM â€“ 10:30 AM',
              status: 'INTERVIEW_SET',
              startDate: 'Tomorrow',
            );
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VerificationRouteGuard(
            featureName: 'Interview Schedule',
            child: InterviewScheduleScreen(job: job),
          ),
        );

      case RouteNames.workProfile:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const WorkProfileScreen(),
        );

      case RouteNames.documents:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const DocumentsVerificationScreen(),
        );

      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }
}