import 'package:flutter/material.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/app/verification_route_guard.dart';
import 'package:sevanest_worker_app/features/active_work/data/models/work_booking_model.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/confirmed_booking_screen.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/screens/my_work_screen.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/screens/attendance_status_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/register_screen.dart';
import 'package:sevanest_worker_app/features/auth/presentation/screens/splash_screen.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/screens/bank_account_screen.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/screens/payout_history_screen.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/screens/transaction_history_screen.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/screens/wallet_home_screen.dart';
import 'package:sevanest_worker_app/features/earnings/presentation/screens/withdrawal_flow_screen.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/profile_tab_screen.dart';
import 'package:sevanest_worker_app/features/home/presentation/screens/worker_home_screen.dart';
import 'package:sevanest_worker_app/features/interviews/data/models/interview_model.dart';
import 'package:sevanest_worker_app/features/interviews/presentation/screens/interview_details_screen.dart';
import 'package:sevanest_worker_app/features/interviews/presentation/screens/interview_requests_screen.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/booking_decision_result_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/interview_schedule_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/job_details_loader_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/job_requirement_summary_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/screens/notification_diagnostics_screen.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/availability_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_camera_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_success_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_upload_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/kyc_uploading_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/onboarding_wizard_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/personal_details_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_experience_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/work_profile_screen.dart'
    as onboarding;
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/screens/ratings_received_screen.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/screens/review_detail_screen.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/create_support_request_screen.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_screen.dart';
import 'package:sevanest_worker_app/features/support/presentation/screens/support_ticket_detail_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/verification_status_screen.dart';

abstract final class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const Set<String> _registeredOnboardingRoutes = <String>{
    RouteNames.profilePhoto,
    RouteNames.personalDetails,
    RouteNames.address,
    RouteNames.workProfile,
    RouteNames.workExperience,
    RouteNames.workPreferences,
    RouteNames.availability,
    RouteNames.kycUpload,
    RouteNames.kycCamera,
    RouteNames.kycUploading,
    RouteNames.kycSuccess,
    RouteNames.onboarding,
  };

  /// Ensures resume redirects stay on onboarding routes registered in [onGenerateRoute].
  static String resolveSupportedOnboardingRoute(String candidateRoute) {
    if (_registeredOnboardingRoutes.contains(candidateRoute)) {
      return candidateRoute;
    }
    return RouteNames.profilePhoto;
  }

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
        final initialMobile = settings.arguments as String?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => RegisterScreen(initialMobile: initialMobile),
        );

      case RouteNames.otpVerification:
        String? mobile;
        bool isRegistration = false;
        if (settings.arguments is String) {
          mobile = settings.arguments as String?;
        } else if (settings.arguments is Map<String, dynamic>) {
          final map = settings.arguments as Map<String, dynamic>;
          mobile = map['mobile'] as String?;
          isRegistration = map['isRegistration'] as bool? ?? false;
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => OtpVerificationScreen(
            mobileNumber: mobile,
            isRegistration: isRegistration,
          ),
        );

      case RouteNames.onboarding:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const OnboardingWizardScreen(),
        );

      case RouteNames.profilePhoto:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ProfilePhotoScreen(),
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

      case RouteNames.workProfile:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const onboarding.OnboardingWorkProfileScreen(),
        );

      case RouteNames.workExperience:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const WorkExperienceScreen(),
        );

      case RouteNames.workPreferences:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const WorkPreferencesScreen(),
        );

      case RouteNames.availability:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const AvailabilityScreen(),
        );

      case RouteNames.kycUpload:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const KycUploadScreen(),
        );

      case RouteNames.kycCamera:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => KycCameraScreen(
            sideLabel: settings.arguments as String? ?? 'front',
          ),
        );

      case RouteNames.kycUploading:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => KycUploadingScreen(
            arguments: settings.arguments as Map<String, dynamic>?,
          ),
        );

      case RouteNames.kycSuccess:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const KycSuccessScreen(),
        );

      case RouteNames.verificationStatus:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationStatusScreen(),
        );

      case RouteNames.resubmitDocument:
        final args = settings.arguments;
        if (args is Map<String, dynamic>) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => ResubmitDocumentScreen(
              checkType: args['checkType'] as String? ?? 'IDENTITY',
              checkTitle:
                  args['checkTitle'] as String? ?? 'Document Verification',
              reviewerRemarks: args['reviewerRemarks'] as String?,
              rejectionCode: args['rejectionCode'] as String?,
              isTerminal: args['isTerminal'] as bool? ?? false,
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ResubmitDocumentScreen(
            checkType: 'IDENTITY',
            checkTitle: 'Document Verification',
          ),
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

      case RouteNames.jobDetail:
        final jobArgs = settings.arguments;
        final Widget jobContent;
        if (jobArgs is JobOpportunityModel) {
          jobContent = JobRequirementSummaryScreen(job: jobArgs);
        } else if (jobArgs is String && jobArgs.trim().isNotEmpty) {
          jobContent = JobDetailsLoaderScreen(bookingId: jobArgs);
        } else {
          jobContent = const _InvalidRouteArguments(
            message: 'No booking was selected.',
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VerificationRouteGuard(
            featureName: 'Job Requirement Details',
            child: jobContent,
          ),
        );

      case RouteNames.interviews:
      case RouteNames.interviewRequests:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Interview Requests',
            child: InterviewRequestsScreen(),
          ),
        );

      case RouteNames.interviewSchedule:
        final scheduleArgs = settings.arguments;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VerificationRouteGuard(
            featureName: 'Interview Schedule',
            child: scheduleArgs is JobOpportunityModel
                ? InterviewScheduleScreen(job: scheduleArgs)
                : const InterviewRequestsScreen(),
          ),
        );

      case RouteNames.interviewDetail:
        final interviewArgs = settings.arguments;
        final InterviewDetailsScreen details;
        if (interviewArgs is InterviewModel) {
          details = InterviewDetailsScreen(interview: interviewArgs);
        } else if (interviewArgs is String && interviewArgs.trim().isNotEmpty) {
          details = InterviewDetailsScreen(interviewId: interviewArgs);
        } else {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const VerificationRouteGuard(
              featureName: 'Interview Details',
              child: _InvalidRouteArguments(
                message: 'No interview was selected.',
              ),
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VerificationRouteGuard(
            featureName: 'Interview Details',
            child: details,
          ),
        );

      case RouteNames.activeWork:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Active Work Bookings',
            child: MyWorkScreen(),
          ),
        );

      case RouteNames.confirmedBooking:
      case RouteNames.bookingSchedule:
        final bookingArgs = settings.arguments;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VerificationRouteGuard(
            featureName: 'Confirmed Booking Schedule',
            child: bookingArgs is WorkBookingModel
                ? ConfirmedBookingScreen(booking: bookingArgs)
                : const MyWorkScreen(),
          ),
        );

      case RouteNames.attendance:
        final attendanceArgs = settings.arguments;
        if (attendanceArgs is Map<String, dynamic>) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => VerificationRouteGuard(
              featureName: 'Attendance Tracking',
              child: AttendanceStatusScreen(
                bookingId: attendanceArgs['bookingId'] as String? ?? 'bk-7821',
                bookingReference:
                    attendanceArgs['bookingReference'] as String? ?? '#BK-7821',
                customerName:
                    attendanceArgs['customerName'] as String? ?? 'Ananya Sharma',
                categoryTitle:
                    attendanceArgs['categoryTitle'] as String? ??
                    'Full-Time Cook',
                locality:
                    attendanceArgs['locality'] as String? ??
                    'Indiranagar, Bengaluru',
                shiftTiming:
                    attendanceArgs['shiftTiming'] as String? ??
                    '07:00 AM - 02:00 PM',
                customerAddress: attendanceArgs['customerAddress'] as String?,
                latitude: (attendanceArgs['latitude'] as num?)?.toDouble(),
                longitude: (attendanceArgs['longitude'] as num?)?.toDouble(),
              ),
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Attendance Tracking',
            child: AttendanceStatusScreen(),
          ),
        );

      case RouteNames.earnings:
      case RouteNames.wallet:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Wallet & Earnings',
            child: WalletHomeScreen(),
          ),
        );

      case RouteNames.walletTransactions:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Transaction History',
            child: TransactionHistoryScreen(),
          ),
        );

      case RouteNames.walletBank:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Payout Bank Account',
            child: BankAccountScreen(),
          ),
        );

      case RouteNames.walletWithdraw:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Withdrawal Flow',
            child: WithdrawalFlowScreen(),
          ),
        );

      case RouteNames.walletPayouts:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Payout History',
            child: PayoutHistoryScreen(),
          ),
        );

      case RouteNames.ratings:
      case RouteNames.ratingsPerformance:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const RatingsReceivedScreen(),
        );

      case RouteNames.reviewDetail:
        final review = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ReviewDetailScreen(reviewData: review),
        );

      case RouteNames.notifications:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const NotificationInboxScreen(),
        );

      case RouteNames.notificationDiagnostics:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const NotificationDiagnosticsScreen(),
        );

      case RouteNames.support:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SupportScreen(),
        );

      case RouteNames.createSupport:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const CreateSupportRequestScreen(),
        );

      case RouteNames.supportTicketDetail:
        final ticketId = settings.arguments as String? ?? 'TICK-101';
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => SupportTicketDetailScreen(ticketId: ticketId),
        );

      case RouteNames.profile:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const VerificationRouteGuard(
            featureName: 'Worker Profile',
            child: ProfileTabScreen(),
          ),
        );

      case RouteNames.documents:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const DocumentsVerificationScreen(),
        );

      case RouteNames.bookingDecisionResult:
        final args = settings.arguments;
        if (args is Map<String, dynamic>) {
          final job = args['job'] as JobOpportunityModel;
          final resultType = args['resultType'] as DecisionResultType;
          final reason = args['reason'] as String?;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => BookingDecisionResultScreen(
              job: job,
              resultType: resultType,
              reason: reason,
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const Scaffold(
            body: Center(child: Text('Invalid arguments for decision result')),
          ),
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

class _InvalidRouteArguments extends StatelessWidget {
  const _InvalidRouteArguments({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Unavailable')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
