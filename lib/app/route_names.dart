abstract final class RouteNames {
  static const String initial = splash;

  // Authentication & Onboarding
  static const String splash = '/';
  static const String language = '/language';
  static const String login = '/login';
  static const String register = '/register';
  static const String otpVerification = '/otp-verification';
  static const String onboarding = '/onboarding';

  // Official SevaNest-Worker-App onboarding sequence
  static const String profilePhoto = '/profile-photo';
  static const String personalDetails = '/personal-details';
  static const String address = '/address';
  static const String workProfile = '/work-profile';
  static const String workExperience = '/work-experience';
  static const String workPreferences = '/work-preferences';
  static const String availability = '/availability';
  static const String kycUpload = '/kyc-upload';
  static const String kycCamera = '/kyc-camera';
  static const String kycUploading = '/kyc-uploading';
  static const String kycSuccess = '/kyc-success';

  static const String verificationStatus = '/verification-status';
  static const String resubmitDocument = '/verification/resubmit';

  // Authenticated Shell & Primary Modules
  static const String home = '/home';
  static const String jobs = '/jobs';
  static const String jobDetail = '/job-detail';
  static const String bookingDecisionResult = '/booking-decision-result';
  static const String activeWork = '/active-work';
  static const String confirmedBooking = '/confirmed-booking';
  static const String bookingSchedule = '/booking-schedule';
  static const String attendance = '/attendance';
  static const String earnings = '/earnings';
  static const String wallet = '/wallet';
  static const String walletTransactions = '/wallet/transactions';
  static const String walletBank = '/wallet/bank';
  static const String walletWithdraw = '/wallet/withdraw';
  static const String walletPayouts = '/wallet/payouts';
  static const String interviews = '/interviews';
  static const String interviewRequests = '/interview-requests';
  static const String interviewSchedule = '/interview-schedule';
  static const String interviewDetail = '/interviews/detail';
  static const String ratings = '/ratings';
  static const String ratingsPerformance = '/ratings-performance';
  static const String reviewDetail = '/ratings/review-detail';
  static const String notifications = '/notifications';
  static const String notificationDiagnostics = '/notification-diagnostics';
  static const String support = '/support';
  static const String createSupport = '/support/create';
  static const String supportTicketDetail = '/support/ticket-detail';
  static const String profile = '/profile';
  static const String documents = '/documents';
}
