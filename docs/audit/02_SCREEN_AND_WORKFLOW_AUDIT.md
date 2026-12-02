# Screen and User Workflow Technical Audit

**Document ID**: `DOC-AUDIT-02`  
**Application**: SevaNest Worker Mobile App  
**Total Screens Inspected**: 54 Screen Files across 14 Feature Modules  
**Total Core Workflows Audited**: 12 End-to-End User Journeys  

---

## 1. Master Screen Inventory

Below is the complete inventory of all 54 screen files discoverable in `lib/`:

| # | Screen Name | File Path | Registered Route | Status |
|---|---|---|---|---|
| 1 | `SplashScreen` | `lib/features/auth/presentation/screens/splash_screen.dart` | `/` | Complete |
| 2 | `LoginScreen` | `lib/features/auth/presentation/screens/login_screen.dart` | `/login` | Complete |
| 3 | `RegisterScreen` | `lib/features/auth/presentation/screens/register_screen.dart` | `/register` | Complete |
| 4 | `OtpVerificationScreen` | `lib/features/auth/presentation/screens/otp_verification_screen.dart` | `/otp-verification` | Complete |
| 5 | `OnboardingWizardScreen` | `lib/features/onboarding/presentation/screens/onboarding_wizard_screen.dart` | `/onboarding` | Complete (Container) |
| 6 | `OnboardingStep1ProfilePhotoScreen` | `lib/features/onboarding/presentation/screens/step1_profile_photo_screen.dart` | Embedded (Step 1) | Complete |
| 7 | `OnboardingStep2KycScreen` | `lib/features/onboarding/presentation/screens/step2_kyc_screen.dart` | Embedded (Step 2) | Complete |
| 8 | `OnboardingStep3AddressScreen` | `lib/features/onboarding/presentation/screens/step3_address_screen.dart` | Embedded (Step 3) | Complete |
| 9 | `OnboardingStep4ReferenceScreen` | `lib/features/onboarding/presentation/screens/step4_reference_screen.dart` | Embedded (Step 4) | Broken Layout (Overflow) |
| 10 | `OnboardingStep5RolesLanguagesScreen`| `lib/features/onboarding/presentation/screens/step5_roles_languages_screen.dart` | Embedded (Step 5) | Buggy ("Other" logic) |
| 11 | `OnboardingStep6PreferencesScreen` | `lib/features/onboarding/presentation/screens/step6_preferences_screen.dart` | Embedded (Step 6) | Partial (Hardcodes en) |
| 12 | `ProfilePhotoScreen` | `lib/features/onboarding/presentation/screens/profile_photo_screen.dart` | `/profile-photo` | Complete |
| 13 | `PersonalDetailsScreen` | `lib/features/onboarding/presentation/screens/personal_details_screen.dart` | `/personal-details` | Complete |
| 14 | `AddressScreen` | `lib/features/onboarding/presentation/screens/address_screen.dart` | `/address` | Complete |
| 15 | `OnboardingWorkProfileScreen` | `lib/features/onboarding/presentation/screens/work_profile_screen.dart` | `/work-profile` | Complete (Collision) |
| 16 | `WorkExperienceScreen` | `lib/features/onboarding/presentation/screens/work_experience_screen.dart` | `/work-experience` | Complete |
| 17 | `WorkPreferencesScreen` | `lib/features/onboarding/presentation/screens/work_preferences_screen.dart` | `/work-preferences` | Complete |
| 18 | `AvailabilityScreen` | `lib/features/onboarding/presentation/screens/availability_screen.dart` | `/availability` | Complete |
| 19 | `KycUploadScreen` | `lib/features/onboarding/presentation/screens/kyc_upload_screen.dart` | `/kyc-upload` | Complete |
| 20 | `KycCameraScreen` | `lib/features/onboarding/presentation/screens/kyc_camera_screen.dart` | `/kyc-camera` | Complete |
| 21 | `KycUploadingScreen` | `lib/features/onboarding/presentation/screens/kyc_uploading_screen.dart` | `/kyc-uploading` | Complete |
| 22 | `KycSuccessScreen` | `lib/features/onboarding/presentation/screens/kyc_success_screen.dart` | `/kyc-success` | Complete |
| 23 | `VerificationStatusScreen` | `lib/features/verification/presentation/screens/verification_status_screen.dart` | `/verification-status`| Complete |
| 24 | `ResubmitDocumentScreen` | `lib/features/verification/presentation/screens/resubmit_document_screen.dart` | `/verification/resubmit`| Complete |
| 25 | `WorkerHomeScreen` | `lib/features/home/presentation/screens/worker_home_screen.dart` | `/home` | Complete |
| 26 | `ProfileTabScreen` | `lib/features/home/presentation/screens/profile_tab_screen.dart` | `/profile` (Dock Tab 3)| Buggy (SOS button) |
| 27 | `JobsOpportunityListScreen` | `lib/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart` | `/jobs` (Dock Tab 0) | Complete |
| 28 | `JobRequirementSummaryScreen` | `lib/features/jobs/presentation/screens/job_requirement_summary_screen.dart` | `/job-detail` | Complete |
| 29 | `JobDetailsLoaderScreen` | `lib/features/jobs/presentation/screens/job_details_loader_screen.dart` | `/job-detail` (by ID) | Complete |
| 30 | `BookingDecisionResultScreen`| `lib/features/jobs/presentation/screens/booking_decision_result_screen.dart` | `/booking-decision-result`| Complete |
| 31 | `InterviewScheduleScreen` | `lib/features/jobs/presentation/screens/interview_schedule_screen.dart` | `/interview-schedule` | Complete |
| 32 | `MyWorkScreen` | `lib/features/active_work/presentation/screens/my_work_screen.dart` | `/active-work` (Dock Tab 1)| Complete |
| 33 | `ConfirmedBookingScreen` | `lib/features/active_work/presentation/screens/confirmed_booking_screen.dart` | `/confirmed-booking` | Complete |
| 34 | `AttendanceStatusScreen` | `lib/features/attendance/presentation/screens/attendance_status_screen.dart` | `/attendance` | Broken (Check-in/SOS) |
| 35 | `WalletHomeScreen` | `lib/features/earnings/presentation/screens/wallet_home_screen.dart` | `/wallet`, `/earnings` | Complete |
| 36 | `BankAccountScreen` | `lib/features/earnings/presentation/screens/bank_account_screen.dart` | `/wallet/bank` | Complete |
| 37 | `TransactionHistoryScreen` | `lib/features/earnings/presentation/screens/transaction_history_screen.dart` | `/wallet/transactions` | Complete |
| 38 | `WithdrawalFlowScreen` | `lib/features/earnings/presentation/screens/withdrawal_flow_screen.dart` | `/wallet/withdraw` | Complete |
| 39 | `PayoutHistoryScreen` | `lib/features/earnings/presentation/screens/payout_history_screen.dart` | `/wallet/payouts` | Complete |
| 40 | `EarningsReferenceScreen` | `lib/features/earnings/presentation/screens/earnings_reference_screen.dart` | Unregistered | Orphaned / Unused |
| 41 | `InterviewRequestsScreen` | `lib/features/interviews/presentation/screens/interview_requests_screen.dart` | `/interviews` | Complete |
| 42 | `InterviewDetailsScreen` | `lib/features/interviews/presentation/screens/interview_details_screen.dart` | `/interviews/detail` | Complete |
| 43 | `RatingsReceivedScreen` | `lib/features/ratings/presentation/screens/ratings_received_screen.dart` | `/ratings` | Complete |
| 44 | `ReviewDetailScreen` | `lib/features/ratings/presentation/screens/review_detail_screen.dart` | `/ratings/review-detail`| Complete |
| 45 | `SafetyBlockedUsersScreen` | `lib/features/safety/presentation/screens/safety_blocked_users_screen.dart` | Unregistered | Direct Route Only |
| 46 | `NotificationInboxScreen` | `lib/features/notifications/presentation/screens/notification_inbox_screen.dart` | `/notifications` | Complete |
| 47 | `NotificationDiagnosticsScreen`| `lib/features/notifications/presentation/screens/notification_diagnostics_screen.dart`| `/notification-diagnostics`| Complete |
| 48 | `SupportScreen` | `lib/features/support/presentation/screens/support_screen.dart` | `/support` (Dock Tab 2)| Complete |
| 49 | `CreateSupportRequestScreen` | `lib/features/support/presentation/screens/create_support_request_screen.dart` | `/support/create` | Complete |
| 50 | `SupportTicketDetailScreen` | `lib/features/support/presentation/screens/support_ticket_detail_screen.dart` | `/support/ticket-detail`| Complete |
| 51 | `DocumentsVerificationScreen`| `lib/features/profile/presentation/screens/documents_verification_screen.dart` | `/documents` | Complete |
| 52 | `ActiveSessionsScreen` | `lib/features/profile/presentation/screens/active_sessions_screen.dart` | Unregistered | Orphaned / Unused |
| 53 | `AccountDeletionScreen` | `lib/features/profile/presentation/screens/account_deletion_screen.dart` | Unregistered | Direct Route Only |
| 54 | `WorkProfileScreen` (Edit) | `lib/features/work_profile/presentation/screens/work_profile_screen.dart` | Direct Route Only | Buggy (Dead Code) |

---

## 2. Detailed Screen Audit (Key Representative Modules)

### Screen 1: `SplashScreen`
- **File**: `lib/features/auth/presentation/screens/splash_screen.dart`
- **Purpose**: App entrypoint, first-launch intro display, FCM initialization, session restoration, and target route resolution.
- **Main UI**: Asymmetrical deep navy header with SevaNest emblem, worker hero graphic, 3 value proposition rows ("Verified Customers", "Flexible Work", "On-Time Payments"), community trust badge, and "Get started →" primary button.
- **Actions**: Auto-advances returning users; fresh installs display intro and wait for user tap or 60ms timer in tests.
- **Navigation Destination**: Resolves via `OnboardingFlow.resumeRoute()`:
  - If unauthenticated: `/login`.
  - If draft worker: appropriate onboarding screen (`/profile-photo`, `/address`, `/kyc-upload`, etc.).
  - If submitted & unverified: `/verification-status`.
  - If active worker: `/home`.
- **States**: Loading spinner during initial bootstrap check.
- **Audit Assessment**: Fully working. Correctly integrates first-launch flag via `draftStorageProvider`.

### Screen 2: `LoginScreen` & Screen 3: `RegisterScreen`
- **Files**: `lib/features/auth/presentation/screens/login_screen.dart`, `register_screen.dart`
- **Purpose**: Mobile number collection and OTP initiation.
- **Main UI**: SevaNest icon header, phone input with fixed `+91` prefix container, inline validation error text, "Continue" primary button, and secondary "Register" / "Login" switch button.
- **Validations**: Empty check, length check (10 digits), regex pattern check (`^[6-9]\d{9}$`).
- **API Call**: `POST /api/v1/auth/otp/request` with body `{mobile, appType: 'WORKER'}`.
- **Audit Assessment**: Fully working. Inline validation errors prevent invalid submissions before API dispatch.

### Screen 4: `OtpVerificationScreen`
- **File**: `lib/features/auth/presentation/screens/otp_verification_screen.dart`
- **Purpose**: 6-digit OTP verification and session token establishment.
- **Main UI**: Phone illustration, masked mobile display, 6-digit PIN input, 30-second resend countdown timer, and Staging Demo Guidance banner when `enableDemoOtp` is active.
- **Actions**: Resend OTP, manual OTP entry, "Verify & Continue" button.
- **API Call**: `POST /api/v1/auth/otp/verify` with body `{mobile, appType: 'WORKER', otp}`.
- **Post-Login Routing**: Triggers `loadInitialProgress()`. Inspects `profile.onboardingStatus` and `verificationStatus.applicationStatus`. Resolves destination via `_resolveResumeRoute()`.
- **Audit Assessment**: Fully working. Verified that auto-advance on 6th digit was removed to prevent race conditions during rapid typing.

### Screens 6–11: Onboarding 6-Step Wizard Screens
- **Files**: `lib/features/onboarding/presentation/screens/step1_profile_photo_screen.dart` to `step6_preferences_screen.dart`
- **Host**: `OnboardingWizardScreen` (`/onboarding`)
- **Step 1 (Photo)**: Enforces <= 10MB size limit. Uploads to S3 via presigned URL.
- **Step 2 (KYC)**: Requires Aadhaar PDF only. Validates mandatory identity and address proofs.
- **Step 3 (Address & Emergency)**: Validates PIN code (6 digits), rejects emergency contact number if identical to registered mobile.
- **Step 4 (Reference)**: Validates previous employer phone != registered phone. **CRITICAL DEFECT**: RenderFlex overflows by up to 228px on 320dp widths / 1.5x text scale in Row at line 228 and line 566.
- **Step 5 (Roles & Languages)**: Maps roles to backend category IDs. **DEFECT**: Selecting "Other" service replaces all other selected roles. Inline `TextEditingController` at line 470 leaks memory.
- **Step 6 (Preferences & Availability)**: Captures salary, basis (`DAY`, `HOUR`, `MONTH`), clusters, and timings. **CRITICAL DEFECT**: Hardcodes `'languages': ['en']` in final submission payload at `onboarding_state.dart:1503`.

### Screens 12–22: Onboarding Discrete Screens
- **Files**: `profile_photo_screen.dart`, `personal_details_screen.dart`, `address_screen.dart`, `work_profile_screen.dart`, `work_experience_screen.dart`, `work_preferences_screen.dart`, `availability_screen.dart`, `kyc_upload_screen.dart`, `kyc_camera_screen.dart`, `kyc_uploading_screen.dart`, `kyc_success_screen.dart`
- **Route Chain**: Sequentially chained via `pushNamed`:
  `/profile-photo` → `/personal-details` → `/address` → `/work-profile` → `/work-experience` → `/work-preferences` → `/availability` → `/kyc-upload` → `/kyc-success` → `/verification-status`.
- **Audit Assessment**: Fully functional standalone flow. However, running parallel to the 6-step wizard creates maintenance duplication.

### Screen 26: `ProfileTabScreen`
- **File**: `lib/features/home/presentation/screens/profile_tab_screen.dart`
- **Purpose**: Worker summary, earnings glance, verification status banner, work preferences, document vault, and security options.
- **Defects**:
  1. Line 227–238: "SOS Help" button only shows a transient SnackBar; does not call emergency services.
  2. Line 504: Uses `MaterialPageRoute` to push `WorkProfileScreen` due to route collision with `OnboardingWorkProfileScreen`.
  3. Emergency contact shows "Not specified" with no edit button.

### Screen 34: `AttendanceStatusScreen`
- **File**: `lib/features/attendance/presentation/screens/attendance_status_screen.dart`
- **Purpose**: Daily shift check-in, check-out, live GPS distance, shift timer, map directions, and absence logging.
- **Defects**:
  1. Line 114: Button `Verify Location & Check-In` overrides selected status `ABSENT` / `ON_LEAVE` to `PRESENT`.
  2. Line 145–162: Check-out failure (`ok == false`) displays false success message: "Shift completed! Attendance saved."
  3. Line 635–654: "Report Safety Concern" SOS dialog has only a "Close" button.
  4. Line 77: Shift timer increments `_shiftSeconds++` every second; drifts significantly when app is in background.

---

## 3. End-to-End User Workflows Audit

### Workflow 1: Authentication & Onboarding Resumption
```
[App Launch] ──> [Splash Screen]
                       │
         ┌─────────────┴─────────────┐
         ▼                           ▼
[Unauthenticated]           [Authenticated]
         │                           │
   [Login Screen]            [Check Session]
         │                           │
  [Request OTP]               [Load Progress]
         │                           │
[Verify OTP Screen]                  │
         │                           │
         └─────────────┬─────────────┘
                       │
            [OnboardingFlow.resumeRoute]
                       │
       ┌───────────────┼───────────────┬────────────────┐
       ▼               ▼               ▼                ▼
[/profile-photo]  [/address]    [/kyc-upload]  [/verification-status]
```
- **Observed Navigation Gaps**:
  - `OnboardingFlow.resumeRoute()` directs users to the 9-screen discrete flow, never into `/onboarding` (`OnboardingWizardScreen`).
  - If a worker has an active draft with multiple steps completed, `OnboardingFlow` evaluates draft keys cleanly and resumes at the exact incomplete step.

### Workflow 2: Verification Status & Activation Route Guarding
```
[VerificationStatusScreen]
           │
     Poll / Refresh
           │
 ┌─────────┴─────────┐
 ▼                   ▼
[ACTIVE]        [PENDING / REJECTED]
 │                   │
 │ (Tap "Go to Work")│
 ▼                   ▼
[/home]       [VerificationRouteGuard Blocks]
                     │
                     ▼
          [Redirect to /verification-status]
```
- **Observed Gaps**:
  - `VerificationRouteGuard` provides fail-closed security: unverified workers cannot view jobs or active bookings.
  - However, `/home` is guarded as a whole. This blocks unverified workers from accessing `ProfileTabScreen` or `SupportScreen` through the bottom navigation dock.

### Workflow 3: Job Opportunity Discovery to Active Booking
```
[JobsOpportunityListScreen] ──> Tap Job ──> [JobRequirementSummaryScreen]
                                                   │
                                     ┌─────────────┴─────────────┐
                                     ▼                           ▼
                              [Accept Booking]            [Decline Booking]
                                     │                           │
                      [POST .../accept]           [POST .../decline]
                                     │                           │
                                     ▼                           ▼
                      [BookingDecisionResultScreen] ─────────────┘
                                     │
                                     ▼
                       [Navigate to My Work (Tab 1)]
```
- **Observed Gaps**:
  - Clean workflow. When accepted, `BookingDecisionResultScreen` provides direct CTAs to "View in My Work" (Tab index 1).
  - The "Call" button in the partner assistance banner at `jobs_opportunity_list_screen.dart:621` misleadingly pushes `/support` instead of launching phone dialer.

### Workflow 4: Active Shift & Attendance Execution
```
[MyWorkScreen] ──> Tap Booking ──> [ConfirmedBookingScreen] ──> [AttendanceStatusScreen]
                                                                        │
                                                ┌───────────────────────┴───────────────────────┐
                                                ▼                                               ▼
                                      [Present Check-In]                                 [Absent / On Leave]
                                                │                                               │
                                      [POST .../check-in]                             [Select Radio & Notes]
                                                │                                               │
                                                ▼                                               ▼
                                         [Shift Running]                               [CRITICAL DEFECT]
                                                │                                  (Button forces 'PRESENT')
                                                ▼
                                      [Complete & Check-Out]
                                                │
                                      [POST .../check-out]
                                                │
                                    ┌───────────┴───────────┐
                                    ▼                       ▼
                                [ok: true]              [ok: false]
                                    │                       │
                                    ▼                       ▼
                             [Success SnackBar]    [FALSE SUCCESS SNACKBAR]
```
- **Observed Gaps**:
  - Missing branch for submitting `ABSENT` / `ON_LEAVE` records.
  - False success reporting when checkout fails.

### Workflow 5: Wallet, Payouts, and Withdrawals
```
[ProfileTabScreen] ──> [WalletHomeScreen]
                             │
     ┌───────────────────────┼───────────────────────┐
     ▼                       ▼                       ▼
[TransactionHistory]   [BankAccountScreen]   [WithdrawalFlowScreen]
                                                     │
                                             [POST .../withdraw]
                                                     │
                                                     ▼
                                            [PayoutHistoryScreen]
```
- **Observed Gaps**:
  - Endpoints and models are integrated and verified.
  - `EarningsReferenceScreen` is orphaned and not accessible from this flow.

---

## 4. Navigation Gaps & Orphaned Screens Summary

1. **Orphaned Screen 1**: `ActiveSessionsScreen` (`lib/features/profile/presentation/screens/active_sessions_screen.dart`). No route in `router.dart`, no button in `ProfileTabScreen`.
2. **Orphaned Screen 2**: `EarningsReferenceScreen` (`lib/features/earnings/presentation/screens/earnings_reference_screen.dart`). No route in `router.dart`.
3. **Unregistered Direct Route 1**: `SafetyBlockedUsersScreen`. Pushed via `MaterialPageRoute` from `ProfileTabScreen:655`.
4. **Unregistered Direct Route 2**: `AccountDeletionScreen`. Pushed via `MaterialPageRoute` from `ProfileTabScreen:668`.
5. **Route Name Conflict**: `RouteNames.workProfile` is assigned to `OnboardingWorkProfileScreen`, causing `ProfileTabScreen` to use direct `MaterialPageRoute` to push the editable `WorkProfileScreen`.

