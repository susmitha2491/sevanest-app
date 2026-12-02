# Master Bug and Issue Register

**Document ID**: `DOC-AUDIT-04`  
**Application**: SevaNest Worker Mobile App  
**Total Issues Logged**: 21 Issues  
**Severity Breakdown**: 4 Critical, 5 High, 8 Medium, 4 Low  

---

## Issue Classification Index

```
CRITICAL (4)
├── MOB-CRIT-001: Non-Functional SOS Emergency Action in Profile Screen
├── MOB-CRIT-002: Non-Functional SOS Emergency Action in Attendance Screen
├── MOB-CRIT-003: Attendance Check-In Button Overrides Absent/Leave Selection to "PRESENT"
└── MOB-CRIT-004: Language Selection Silently Hardcoded to ['en'] in Onboarding Submission

HIGH (5)
├── MOB-HIGH-001: RenderFlex Layout Overflow in Onboarding Step 4 Screen
├── MOB-HIGH-002: "Other" Service Selection Replaces and Erases All Previously Selected Roles
├── MOB-HIGH-003: Inconsistent Shift Check-Out Behavior and False Success Notification on Failure
├── MOB-HIGH-004: Dual Onboarding Screen Architecture & Divergent Routing
└── MOB-HIGH-006: Missing GoogleService-Info.plist and Incomplete Firebase iOS Setup

MEDIUM (8)
├── MOB-HIGH-005: Incident Reporting Checkbox Defaults to alsoBlock = true Without Explicit Opt-In (Reclassified from High to Medium)
├── MOB-MED-001: Route Name Collision on /work-profile and Direct Navigation Bypass
├── MOB-MED-002: Orphaned Screens: ActiveSessionsScreen and EarningsReferenceScreen
├── MOB-MED-003: Misleading "Call" Button in Job Opportunities List
├── MOB-MED-004: Uncontrolled TextEditingController Reinstantiation in Step 5 Build Method
├── MOB-MED-005: Dead Validation Code in Work Profile Screen
├── MOB-MED-006: Missing Client-Side File Type Check on Profile Photo Pick
└── MOB-MED-007: Drift in Shift Timer Due to Periodic Interval Instead of Timestamp Diff

LOW (4)
├── MOB-LOW-001: Deprecated Material / Cupertino Imports across Entire Codebase
├── MOB-LOW-002: Fixed Max Width (390dp) on Floating Navigation Bar
├── MOB-LOW-003: Missing tel Scheme in iOS LSApplicationQueriesSchemes
└── MOB-LOW-004: Emergency Contact in Profile Tab Shows "Not specified" with No Edit Flow
```

---

## 1. Critical Issues (`MOB-CRIT-xxx`)

### MOB-CRIT-001: Non-Functional SOS Emergency Action in Profile Screen
- **Severity**: Critical
- **Affected Module**: `home` (`ProfileTabScreen`)
- **Exact Path**: `lib/features/home/presentation/screens/profile_tab_screen.dart:227-238` in `_buildAppBar()`
- **Observed Behavior**: Tapping the red "SOS Help" button triggers a transient SnackBar with the text: `"Connecting to SevaNest Emergency Helpline (24x7)..."`. No phone call is placed, no platform dialer intent is launched (`tel:`), and no backend emergency incident is created.
- **Expected Behavior**: Tapping "SOS Help" should provide an immediate emergency trigger. Clarification of emergency scope is required: calling national emergency services (`112`) is for personal physical danger, whereas internal coordinator/helpline assistance requires a verified SevaNest contact number or backend event dispatch. 112 must not be represented as the SevaNest internal helpline.
- **Root Cause**: The button callback was stubbed with a static UI SnackBar notification instead of integrating an actionable calling mechanism or emergency client.
- **User / Business Impact**: Threat to worker physical safety. In an emergency (harassment, physical assault, accident), the app falsely indicates that it is "Connecting", preventing the worker from seeking immediate alternate help.
- **Recommended Fix**: Clarify business requirements on emergency routing. If personal emergency calling is intended, provide a direct dialer trigger to national emergency services (`tel:112`). If internal coordinator support is intended, confirm the official 24x7 SevaNest helpline number or implement a backend distress dispatch event.
- **Backend Dependency**: Requires business/backend confirmation of official helpline phone number and optional SOS backend logging endpoint (`POST /api/v1/workers/me/safety/sos`). Do not assume or invent an internal phone number or contract without written specification.
- **Suggested Test Case**: Tap "SOS Help" button; verify with mock launcher that appropriate dialer intent or dispatch event is triggered.
- **Confidence**: Verified.

---

### MOB-CRIT-002: Non-Functional SOS Emergency Action in Attendance Screen
- **Severity**: Critical
- **Affected Module**: `attendance` (`AttendanceStatusScreen`)
- **Exact Path**: `lib/features/attendance/presentation/screens/attendance_status_screen.dart:635-654`
- **Observed Behavior**: The "Report Safety Concern or Incident" button displays an `AlertDialog` titled "Safety & Emergency Help" with text advising the worker to call 112. The dialog contains only a "Close" button. No direct dialer action or incident reporting flow is initiated.
- **Expected Behavior**: Provide an immediate one-tap calling action for personal emergencies (112) and an actionable reporting button to reach SevaNest coordinators. 112 is for personal emergency services and should not be confused with internal SevaNest coordinator support.
- **Root Cause**: Hardcoded dialog with only an informative message and a dismiss action.
- **User / Business Impact**: A worker facing danger during an active household shift is given static text rather than an actionable safety mechanism.
- **Recommended Fix**: Add a "Call Emergency Services (112)" action button (`launchUrl(Uri.parse('tel:112'))`) for personal physical safety, and an actionable "Report to Coordinator" button inside the dialog (subject to business confirmation of coordinator contact/endpoint).
- **Backend Dependency**: Backend coordination event endpoint if dispatching in-app incident reports to operations.
- **Suggested Test Case**: Tap "Report Safety Concern"; verify that the dialog displays actionable calling and reporting buttons.
- **Confidence**: Verified.

---

### MOB-CRIT-003: Attendance Check-In Button Overrides Absent/Leave Selection to "PRESENT"
- **Severity**: Critical
- **Affected Module**: `attendance` (`AttendanceStatusScreen`)
- **Exact Path**: `lib/features/attendance/presentation/screens/attendance_status_screen.dart:114, 573-608`
- **Observed Behavior**: When a worker selects status `ABSENT` or `ON_LEAVE` and enters reason notes in the text field, the only primary action button on the screen is labeled `Verify Location & Check-In` (or `Checking in...`). Clicking this calls `_handleCheckIn()`, which in its fallback path on line 114 executes `notifier.setStatus('PRESENT')`. This unconditionally overwrites the worker's selected absence or leave status with `PRESENT`.
- **Expected Behavior**: If `state.selectedStatus == 'ABSENT'` or `'ON_LEAVE'`, the button should read "Submit Absence Notice" or "Submit Leave Request". Clicking it should call `notifier.saveAttendance()` with the selected status and notes without invoking geofenced check-in or overriding status to `PRESENT`.
- **Root Cause**: The UI button logic is hardcoded to call `_handleCheckIn()` regardless of the radio status selected by the worker.
- **User / Business Impact**: Workers are completely unable to report absence or leave. Attendance and payout records become inaccurate or disputed.
- **Recommended Fix**: Conditionally adapt the primary button based on `state.selectedStatus`. If `selectedStatus != 'PRESENT'`, display "Submit Notice" and dispatch `notifier.saveAttendance()`.
- **Backend Dependency**: Ensure `/api/v1/workers/me/attendance/bookings` accepts status `ABSENT` / `ON_LEAVE` with notes.
- **Suggested Test Case**: Select `ON_LEAVE`, enter note, click submit; verify payload contains `status: 'ON_LEAVE'` and `notes: '...'`.
- **Confidence**: Verified.

---

### MOB-CRIT-004: Language Selection Silently Hardcoded to `['en']` in Onboarding Submission
- **Severity**: Critical
- **Affected Module**: `onboarding` (`OnboardingState`)
- **Exact Path**: `lib/features/onboarding/presentation/state/onboarding_state.dart:1485, 1503` in `_executeEnsureProfileSubmitted()`
- **Observed Behavior**: Workers select their spoken languages (Hindi, Kannada, Telugu, Tamil, Marathi, etc.) in Step 5 (`step5_roles_languages_screen.dart`), which saves them into draft. However, during the final verification submission in `_executeEnsureProfileSubmitted()`, line 1485 hardcodes:
  ```dart
  'languages': ['en'],
  'preferredLanguage': 'en',
  ```
  and line 1503 in `submissionPayload` repeats:
  ```dart
  'languages': ['en'],
  'preferredLanguage': 'en',
  ```
- **Expected Behavior**: The submission payload should read the user's selected languages from `draft['languages']` and `draft['preferredLanguage']`.
- **Root Cause**: Hardcoded placeholder `['en']` was left in the submission payload generator.
- **User / Business Impact**: Severe matching failure. Domestic workers who do not speak English and selected regional Indian languages are registered on the backend as English-only speakers, causing matching failures with local households.
- **Recommended Fix**: Read `draftLanguages = (draft['languages'] as List?)?.cast<String>() ?? ['en']` and `draftPrefLang = draft['preferredLanguage'] as String? ?? 'hi'`. Pass these dynamic values into `profilePatch` and `submissionPayload`.
- **Backend Dependency**: Backend must accept multi-language arrays.
- **Suggested Test Case**: Complete Step 5 with Hindi and Kannada; submit verification; assert backend payload has `languages: ['hi', 'kn']`.
- **Confidence**: Verified.

---

## 2. High-Priority Issues (`MOB-HIGH-xxx`)

### MOB-HIGH-001: RenderFlex Layout Overflow in Onboarding Step 4 Screen
- **Severity**: High
- **Affected Module**: `onboarding` (`OnboardingStep4ReferenceScreen`)
- **Exact Path**: `lib/features/onboarding/presentation/screens/step4_reference_screen.dart:228:13` and `566:38`
- **Observed Behavior**: On compact screens (320dp width) and elevated font scales (1.5x, 1.8x), two RenderFlex overflows occur:
  1. Line 228: `Row(mainAxisAlignment: MainAxisAlignment.spaceBetween)` overflows by 138px to 228px on the right.
  2. Line 566: `Row` inside the `OutlinedButton` ("Back") overflows by 18px to 21px on the right.
  Verified by automated failure in `test/widget/responsive_ui_consistency_test.dart`.
- **Expected Behavior**: Header badges and button contents should wrap or scale without RenderFlex errors.
- **Root Cause**: Unconstrained horizontal rows with fixed text strings in containers with tight flex bounds.
- **User / Business Impact**: Broken UI, clipped progress badges, and non-tappable/clipped back navigation on small devices.
- **Recommended Fix**: Wrap the header `Row` with `Wrap` or wrap the inner container with `Expanded`/`Flexible`. Remove fixed inner row constraints in the OutlinedButton.
- **Backend Dependency**: None.
- **Suggested Test Case**: Run `flutter test test/widget/responsive_ui_consistency_test.dart --plain-name "Step4Reference"`.
- **Confidence**: Verified (Caught by test framework).

---

### MOB-HIGH-002: "Other" Service Selection Replaces and Erases All Previously Selected Roles
- **Severity**: High
- **Affected Module**: `onboarding` (`OnboardingStep5RolesLanguagesScreen`)
- **Exact Path**: `lib/features/onboarding/presentation/screens/step5_roles_languages_screen.dart:199-201` in `_handleSaveAndNext()`
- **Observed Behavior**:
  ```dart
  final selectedRoleNames = _isOtherServiceSelected
      ? [_otherServiceName!.trim()]
      : _selectedRoles;
  ```
  If a worker chooses "Cook" AND "Other" (specifying "Gardener"), `_isOtherServiceSelected` is true, so `selectedRoleNames` becomes ONLY `['Gardener']`. "Cook" is completely deleted.
- **Expected Behavior**: The list should preserve all selected predefined roles and append the custom role name: `[..._selectedRoles.where((r) => r != 'Other'), _otherServiceName!.trim()]`.
- **Root Cause**: Ternary assignment replaces the entire collection instead of combining them.
- **User / Business Impact**: Workers offering multiple domestic services have their primary skills wiped out when specifying an additional skill.
- **Recommended Fix**: Combine `_selectedRoles` (minus `'Other'`) with `_otherServiceName`.
- **Backend Dependency**: None.
- **Suggested Test Case**: Select "Cook", select "Other", enter "Driver", submit; verify both "Cook" and "Driver" are saved.
- **Confidence**: Verified.

---

### MOB-HIGH-003: Inconsistent Shift Check-Out Behavior and False Success Notification on Failure
- **Severity**: High
- **Affected Module**: `attendance` (`AttendanceStatusScreen`)
- **Exact Path**: `lib/features/attendance/presentation/screens/attendance_status_screen.dart:145-162` in `_handleCheckOut()`
- **Observed Behavior**:
  ```dart
  final ok = await notifier.checkOut(bookingId: widget.bookingId);
  ...
  _stopShiftTimer();
  setState(() => _isCheckedIn = false);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        ok
            ? '✓ Shift completed! Checked out successfully. Duration: ...'
            : 'Shift completed! Duration: ... Attendance saved.',
      ),
      backgroundColor: AppColors.teal,
    ),
  );
  ```
  When `ok == false`, the app terminates the local shift, sets `_isCheckedIn = false`, and displays a positive teal SnackBar claiming "Attendance saved."
- **Expected Behavior**: If check-out fails, display an error message in red/amber, keep `_isCheckedIn = true`, and provide a retry button.
- **Root Cause**: Defensive fallback sets checkout state locally regardless of API success.
- **User / Business Impact**: The worker walks away thinking their shift was saved, but the backend record remains open/unresolved, causing payroll disputes.
- **Recommended Fix**: Only set `_isCheckedIn = false` and stop the timer when `ok == true`. Show a retry SnackBar with `AppColors.error` when `ok == false`.
- **Backend Dependency**: None.
- **Suggested Test Case**: Mock checkOut returning false; verify screen remains in checked-in state with error message.
- **Confidence**: Verified.

---

### MOB-HIGH-004: Dual Onboarding Screen Architecture & Divergent Routing
- **Severity**: High
- **Affected Module**: `app` (`router.dart`, `onboarding_flow.dart`)
- **Exact Path**: `lib/app/router.dart:56-77, 107-182`, `lib/app/onboarding_flow.dart:12-76`
- **Observed Behavior**: The codebase contains two completely separate sets of onboarding screens:
  1. The 9-screen discrete flow (`ProfilePhotoScreen`, `PersonalDetailsScreen`, `AddressScreen`, `OnboardingWorkProfileScreen`, `WorkExperienceScreen`, `WorkPreferencesScreen`, `AvailabilityScreen`, `KycUploadScreen`, `KycSuccessScreen`).
  2. The 6-step wizard (`OnboardingWizardScreen` hosting `Step1` through `Step6`).
  Live authentication (`SplashScreen`, `OtpVerificationScreen`) calls `OnboardingFlow.resumeRoute()`, which exclusively routes to the 9-screen discrete flow. `/onboarding` is registered in `router.dart` but never navigated to by any live code.
- **Expected Behavior**: A single canonical onboarding architecture.
- **Root Cause**: A wizard refactor was started alongside existing discrete screens, leaving both in the repository.
- **User / Business Impact**: High maintenance risk. Bug fixes applied to `step1` through `step6` do not protect users running the discrete flow, and vice-versa.
- **Recommended Fix**: Either deprecate the unused screen set or officially route `/onboarding` as the unified onboarding entrypoint.
- **Backend Dependency**: None.
- **Suggested Test Case**: Trace user login and verify route destination consistency.
- **Confidence**: Verified.

---

### MOB-HIGH-006: Missing `GoogleService-Info.plist` and Incomplete Firebase iOS Setup
- **Severity**: High
- **Affected Module**: `core` (`firebase_options.dart`, `ios/Runner`)
- **Exact Path**: `lib/firebase_options.dart:33`, `ios/Runner/GoogleService-Info.plist`
- **Observed Behavior**: `DefaultFirebaseOptions.ios` has `appId: '1:669725240903:ios:pending_googleservice_info_plist'` and `GoogleService-Info.plist` is absent from `ios/Runner/`.
- **Expected Behavior**: Complete, valid Firebase iOS credentials bundled with the project.
- **Root Cause**: Android credentials (`google-services.json`) were configured, but iOS credentials were deferred.
- **User / Business Impact**: iOS builds cannot receive push notifications and may crash during `Firebase.initializeApp()`.
- **Recommended Fix**: Download `GoogleService-Info.plist` from Firebase Console (`sevanest-ab168`) into `ios/Runner/` and update `firebase_options.dart`.
- **Backend Dependency**: Firebase project access.
- **Suggested Test Case**: Run `flutter build ios --no-codesign` on macOS.
- **Confidence**: Verified.

---

## 3. Medium-Priority Issues (`MOB-MED-xxx`)

### MOB-HIGH-005: Incident Reporting Checkbox Defaults to `alsoBlock = true` Without Explicit Opt-In
- **Severity**: Medium *(Reclassified from High: UX default risk rather than workflow blocker or data loss)*
- **Affected Module**: `safety` (`SafetyBlockedUsersScreen`)
- **Exact Path**: `lib/features/safety/presentation/screens/safety_blocked_users_screen.dart:166`
- **Observed Behavior**: In `_showReportDialog()`, `bool alsoBlock = true;` is initialized to `true`. The dialog presents the checkbox as checked by default.
- **Expected Behavior**: Blocking a customer is a severe, irreversible action and must require explicit, unforced opt-in (`alsoBlock = false` by default).
- **Root Cause**: Hardcoded initial value.
- **User / Business Impact**: Workers reporting minor scheduling issues accidentally block households from ever booking them again.
- **Recommended Fix**: Change default to `bool alsoBlock = false;`.
- **Backend Dependency**: None.
- **Suggested Test Case**: Open incident dialog; assert checkbox is unselected by default.
- **Confidence**: Verified.

---

### MOB-MED-001: Route Name Collision on `/work-profile` and Direct Navigation Bypass
- **Severity**: Medium
- **Affected Module**: `app` (`router.dart`, `profile_tab_screen.dart`)
- **Exact Path**: `lib/app/router.dart:131-135`, `lib/features/home/presentation/screens/profile_tab_screen.dart:503-507`
- **Observed Behavior**: `RouteNames.workProfile` is assigned in `router.dart` to `onboarding.OnboardingWorkProfileScreen`. To open the editable profile, `ProfileTabScreen` bypasses named routing and calls `Navigator.push(MaterialPageRoute(builder: (_) => const WorkProfileScreen()))`.
- **Expected Behavior**: Use distinct route names (`RouteNames.onboardingWorkProfile` vs `RouteNames.workProfile`) and use named routing consistently.
- **Confidence**: Verified.

### MOB-MED-002: Orphaned Screens: `ActiveSessionsScreen` and `EarningsReferenceScreen`
- **Severity**: Medium
- **Affected Module**: `profile`, `earnings`
- **Exact Path**: `lib/features/profile/presentation/screens/active_sessions_screen.dart`, `lib/features/earnings/presentation/screens/earnings_reference_screen.dart`
- **Observed Behavior**: Both screens are implemented in `lib/`, but neither has a registered route in `router.dart` or a navigation trigger in any menu.
- **Expected Behavior**: Link `ActiveSessionsScreen` to Profile Security settings and `EarningsReferenceScreen` to Job details, or remove them.
- **Confidence**: Verified.

### MOB-MED-003: Misleading "Call" Button in Job Opportunities List
- **Severity**: Medium
- **Affected Module**: `jobs` (`JobsOpportunityListScreen`)
- **Exact Path**: `lib/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart:621-632`
- **Observed Behavior**: In the "Partner Manager: Suresh K." card, tapping "Call" navigates to `/support` (ticket inbox) instead of launching a phone call.
- **Expected Behavior**: Launch `tel:` dialer or change button label to "Support".
- **Confidence**: Verified.

### MOB-MED-004: Uncontrolled `TextEditingController` Reinstantiation in Step 5 Build Method
- **Severity**: Medium
- **Affected Module**: `onboarding` (`OnboardingStep5RolesLanguagesScreen`)
- **Exact Path**: `lib/features/onboarding/presentation/screens/step5_roles_languages_screen.dart:470`
- **Observed Behavior**: `controller: TextEditingController(text: _otherServiceName ?? '')` is created inside `build()`.
- **Expected Behavior**: Allocate controller in `initState()` and dispose in `dispose()`.
- **Confidence**: Verified.

### MOB-MED-005: Dead Validation Code in Work Profile Screen
- **Severity**: Medium
- **Affected Module**: `work_profile` (`WorkProfileScreen`)
- **Exact Path**: `lib/features/work_profile/presentation/screens/work_profile_screen.dart:670`
- **Observed Behavior**: `if (_experienceYears < 0)` is dead code because the minus button is disabled at 0.
- **Expected Behavior**: Clean up dead branch.
- **Confidence**: Verified.

### MOB-MED-006: Missing Client-Side File Type Check on Profile Photo Pick
- **Severity**: Medium
- **Affected Module**: `onboarding` (`step1_profile_photo_screen.dart`, `profile_photo_screen.dart`)
- **Exact Path**: `lib/features/onboarding/presentation/screens/step1_profile_photo_screen.dart:90-100`
- **Observed Behavior**: Accepts image picker outputs without checking if extension is `.jpg` or `.png`. S3 presigned URL request may fail if phone produces `.heic` or `.webp`.
- **Expected Behavior**: Validate file extension or re-encode to JPEG before requesting presigned upload URL.
- **Confidence**: Verified.

### MOB-MED-007: Drift in Shift Timer Due to Periodic Interval Instead of Timestamp Diff
- **Severity**: Medium
- **Affected Module**: `attendance` (`AttendanceStatusScreen`)
- **Exact Path**: `lib/features/attendance/presentation/screens/attendance_status_screen.dart:75-82`
- **Observed Behavior**: Shift duration counter increments `_shiftSeconds++` every second. Background OS execution throttling causes the counter to fall behind wall-clock time.
- **Expected Behavior**: Record `checkInTime` timestamp and compute `DateTime.now().difference(checkInTime)`.
- **Confidence**: Verified.

---

## 4. Low-Priority Issues (`MOB-LOW-xxx`)

### MOB-LOW-001: Deprecated Material / Cupertino Imports across Entire Codebase
- **Severity**: Low
- **Affected Module**: All modules (91 occurrences)
- **Observed Behavior**: Flutter 3.50 preview analyzer flags `package:flutter/material.dart` as deprecated in favor of `package:material_ui/`.
- **Confidence**: Verified.

### MOB-LOW-002: Fixed Max Width (390dp) on Floating Navigation Bar
- **Severity**: Low
- **Affected Module**: `home` (`WorkerHomeScreen`)
- **Exact Path**: `lib/features/home/presentation/screens/worker_home_screen.dart:99`
- **Observed Behavior**: Floating navigation bar has `constraints: BoxConstraints(maxWidth: 390)`, which stays small in the center on tablets.
- **Confidence**: Verified.

### MOB-LOW-003: Missing `tel` Scheme in iOS `LSApplicationQueriesSchemes`
- **Severity**: Low
- **Affected Module**: `platform` (`ios/Runner/Info.plist`)
- **Exact Path**: `ios/Runner/Info.plist:69-76`
- **Observed Behavior**: `LSApplicationQueriesSchemes` does not include `tel`, which may cause `canLaunchUrl(Uri.parse('tel:...'))` to return false on iOS.
- **Confidence**: Verified.

### MOB-LOW-004: Emergency Contact in Profile Tab Shows "Not specified" with No Edit Flow
- **Severity**: Low
- **Affected Module**: `home` (`ProfileTabScreen`)
- **Exact Path**: `lib/features/home/presentation/screens/profile_tab_screen.dart:550-565`
- **Observed Behavior**: Profile displays emergency contact, but provides no UI button or bottom sheet to update it once onboarding is completed.
- **Confidence**: Verified.

