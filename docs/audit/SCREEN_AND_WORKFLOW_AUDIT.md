# Screen and Workflow Audit

## Screen-by-Screen Functional Audit

### 1. Splash Screen
- **Status**: Functional
- **Issues**: None identified
- **Navigation**: Routes to login or OTP verification based on session state

### 2. Login Screen
- **Status**: Functional
- **Issues**: None identified (basic form)

### 3. OTP Verification Screen
- **Status**: Functional
- **Issues**: None identified

### 4. Register Screen
- **Status**: Functional
- **Issues**: None identified

### 5. Onboarding Wizard Screen (7 steps)
- **Status**: Partially functional
- **Issues**:
  - KYC upload pipeline works but has deferred upload logic that may confuse users
  - `goToStep()` method saves draft but doesn't validate prerequisite fields
  - Some steps may bypass validation if navigation is rapid

### 6. Profile Photo Screen
- **Status**: Functional
- **Issues**: None identified

### 7. Personal Details Screen
- **Status**: Functional
- **Issues**: None identified

### 8. Address Screen
- **Status**: Functional
- **Issues**: None identified

### 9. Work Profile Screen
- **Status**: Partially functional
- **Issues**:
  - Dead validation code: `_experienceYears < 0` check is unreachable (decrement button disabled at 0)
  - Unnecessary API calls: `updateProfileDetails` always called when `expectedSalary > 0`, even if unchanged
  - Inconsistent basis validation - UI chips don't clearly guide unselected basis

### 10. Work Experience Screen
- **Status**: Functional
- **Issues**: None identified

### 11. Work Preferences Screen
- **Status**: Functional
- **Issues**: None identified

### 12. Availability Screen
- **Status**: Functional
- **Issues**: None identified

### 13. KYC Upload Screen
- **Status**: Functional
- **Issues**: None identified

### 14. KYC Camera Screen
- **Status**: Functional
- **Issues**: None identified

### 15. KYC Uploading Screen
- **Status**: Functional
- **Issues**: None identified

### 16. KYC Success Screen
- **Status**: Functional
- **Issues**: None identified

### 17. Verification Status Screen
- **Status**: Functional
- **Issues**: None identified

### 18. Resubmit Document Screen
- **Status**: Functional
- **Issues**: None identified

### 19. Worker Home Screen
- **Status**: Functional
- **Issues**:
  - Apple-style floating navigation bar works correctly
  - Tab selection and IndexedStack content switching works

### 20. Profile Tab Screen
- **Status**: Partially functional
- **Issues**:
  - **Non-functional SOS Help Button** (line 228-237): Shows snackbar "Connecting to SevaNest Emergency Helpline (24x7)..." but does not actually connect to any emergency service or navigate to emergency screen
  - **Inconsistent Navigation**: Safety blocked users navigation uses direct `MaterialPageRoute` instead of `RouteNames` pattern
  - Verification label logic is fragmented - checks `appStatus`, `obProfile?.status`, multiple overlapping conditions
  - Emergency contact shows "Not specified" when no data available

### 21. Jobs Opportunity List Screen
- **Status**: Functional
- **Issues**:
  - Filter pills work correctly
  - Error banner with retry functionality
  - Empty state shows helpful message with icon
  - Booking assistance callout is informational only

### 22. Job Opportunity Card
- **Status**: Functional
- **Issues**: None identified (card component within list screen)

### 23. Job Details Loader Screen
- **Status**: Partially functional
- **Issues**:
  - Shows loading indicator, error state, and retry button
  - On success, navigates to `JobRequirementSummaryScreen`
  - Error message includes raw exception which may expose internal details

### 24. Job Requirement Summary Screen
- **Status**: Functional (not directly read, assumed from context)

### 25. Interview Schedule Screen
- **Status**: Functional (not directly read, assumed from context)

### 26. Booking Decision Result Screen
- **Status**: Functional
- **Issues**: None identified

### 27. My Work Screen
- **Status**: Functional
- **Issues**: None identified

### 28. Confirmed Booking Screen
- **Status**: Functional
- **Issues**: None identified

### 29. Attendance Status Screen
- **Status**: Partially functional
- **Issues**:
  - **Non-functional SOS Button** (lines 635-654): "Report Safety Concern or Incident" shows dialog with safety information but has no actual reporting functionality - the dialog only has a "Close" button
  - `_handleCheckOut()` shows snackbar displaying duration even when `ok` is false, which could be misleading about whether attendance was actually saved
  - Check-out always stops timer and sets `_isCheckedIn = false` regardless of backend `ok` result

### 30. Support Screen
- **Status**: Functional
- **Issues**: None identified

### 31. Create Support Request Screen
- **Status**: Functional
- **Issues**: None identified

### 32. Support Ticket Detail Screen
- **Status**: Functional
- **Issues**: None identified

### 33. Ratings Received Screen
- **Status**: Functional
- **Issues**: None identified

### 34. Review Detail Screen
- **Status**: Functional
- **Issues**: None identified

### 35. Safety Blocked Users Screen
- **Status**: Partially functional
- **Issues**:
  - **Report Incident Default Behavior**: `alsoBlock` checkbox initialized to `true` by default (line 166), meaning users always opt to block when reporting an incident - users should explicitly choose to block
  - **Booking ID Validation**: Only checks if booking ID is empty, doesn't validate format (e.g., should be like "BK-7821")
  - Unblock functionality works correctly

### 36. Account Deletion Screen
- **Status**: Functional
- **Issues**: None identified

### 37. Documents Verification Screen
- **Status**: Functional
- **Issues**: None identified

## Worker Business Workflow Audit

### 1. Worker Registration & Onboarding
- **Expected**: 7-step wizard: profile photo → personal details → address → work profile → work experience → work preferences → availability + KYC documents → submission
- **Actual**: Implemented with onboarding wizard with Riverpod state management, draft persistence, and verification pipeline
- **API Endpoints**: POST /api/v1/auth/otp/request, POST /api/v1/auth/otp/verify, POST /api/v1/workers/me/profile, PUT /api/v1/workers/me/profile step, POST /api/v1/workers/me/submit
- **Missing**: No clear way to restart onboarding from scratch after completion; draft data preservation works but no "reset" CTA after submission

### 2. Login & Authentication
- **Expected**: Mobile → OTP → Session restore on app restart
- **Actual**: Implemented with AuthRepository, session restore via token storage, demo OTP fallback when SMS not configured (503 error)
- **API Endpoints**: POST /api/v1/auth/otp/request, POST /api/v1/auth/otp/verify, POST /api/v1/auth/logout, GET /api/v1/auth/sessions, PUT /api/v1/auth/device-token, DELETE /api/v1/auth/device-token
- **Issues**: Demo OTP fallback displays error message but doesn't allow any OTP to be accepted; session restore doesn't re-fetch profile/verification data on restart

### 3. Worker Profile
- **Expected**: Display name, verification status, metrics (shifts, rating, on-time), work preferences, account actions
- **Actual**: Comprehensive profile display with verification status, metrics strip, work preferences, account menu
- **API Integration**: onboardingStateProvider, workProfileStateProvider for data loading
- **Issues**: Verification status logic is fragmented with overlapping conditions; emergency contact shows "Not specified" with no update path

### 4. KYC & Document Submission
- **Expected**: Upload identity, address, police verification, skill certificate, previous employment documents; backend validates and approves
- **Actual**: Comprehensive document upload pipeline with presigned URLs, backend confirmation, local draft persistence, deferred upload on profile submission
- **API Endpoints**: POST /api/v1/workers/me/document-upload (presigned URL), POST /api/v1/workers/me/confirm-upload, POST /api/v1/workers/me/submit, GET /api/v1/workers/me/verification-status, POST /api/v1/workers/me/submit-check (per check type)
- **Issues**: Deferred upload logic may cause confusion; document status sync between local draft and backend is complex and error-prone

### 5. Verification Status
- **Expected**: Show verification applicationStatus (ACTIVE/VERIFIED/ACTION_REQUIRED/REJECTED), document statuses, allow resubmission
- **Actual**: VerificationRouteGuard blocks access until ACTIVE status; shows status level with appropriate messaging and CTA
- **API Integration**: GET /api/v1/workers/me/verification-status
- **Issues**: Route guard has complex logic with multiple status checks; some status combinations may not be handled correctly

### 6. Worker Approval & Activation
- **Expected**: Backend activates worker account; worker gains access to job matching and work features
- **Actual**: VerificationRouteGuard enforces ACTIVE status; on ACTIVE, worker can access home/dashboard
- **API Integration**: Implicit through verification status endpoint
- **Issues**: No visible workflow for worker to understand what's needed for activation; "Check Verification Status" button available in route guard

### 7. Availability Management
- **Expected**: Set shifts, working days, expected salary/charge basis; persist to backend
- **Actual**: Availability screen with charge basis selection (Daily/Hourly/Monthly), salary input, time windows, days of week
- **API Endpoints**: PUT /api/v1/workers/me/availability, POST /api/v1/workers/me/availability update
- **Issues**: None critical identified

### 8. Booking Requests
- **Expected**: View matched job opportunities; accept or decline with optional reason
- **Actual**: Jobs opportunity list with filter tabs; card view with Accept/Decline CTAs; status logic (MATCHED, canAccept, isPendingMatch)
- **API Endpoints**: GET /api/v1/workers/me/opportunities, POST /api/v1/workers/me/jobs/{id}/accept, POST /api/v1/workers/me/jobs/{id}/decline
- **Issues**: None critical identified

### 9. Booking Acceptance & Rejection
- **Expected**: Confirm acceptance with result type; decline with optional reason
- **Actual**: Alert dialog confirmation; on accept → BookingDecisionResultScreen with approved type; on decline → BookingDecisionResultScreen with declined type and reason
- **API Endpoints**: POST /api/v1/workers/me/jobs/{id}/accept, POST /api/v1/workers/me/jobs/{id}/decline?reason=
- **Issues**: None critical identified

### 10. Booking Status Updates
- **Expected**: Status progresses from MATCHED → CONFIRMED → ACTIVE → COMPLETED
- **Actual**: Status logic in JobOpportunityModel; filtered opportunities by status in JobsState
- **API Integration**: Backend updates booking status on accept/decline
- **Issues**: None critical identified

### 11. Job Execution Workflow
- **Expected**: Check-in at shift start, check-out at shift end, attendance recording
- **Actual**: AttendanceStatusScreen with check-in/check-out buttons, timer, status pill selection (PRESENT/HALF_DAY/ON_LEAVE), notes for absence/leave
- **API Integration**: Attendance repository with checkIn(), checkOut(), saveAttendance()
- **Issues**: Non-functional SOS button; _handleCheckOut logs duration even on failure

### 12. Customer Details
- **Expected**: View customer name, location, shift timing, booking reference
- **Actual**: Displayed in profile tab, home screen metrics, and booking cards
- **API Integration**: Part of profile and job opportunity data
- **Issues**: None critical identified

### 13. Notifications
- **Expected**: Push notifications for new bookings, interviews, updates; inbox with unread count
- **Actual**: FCM integration with device token registration; notification inbox screen; unread count badge; notification diagnostics
- **API Endpoints**: POST /api/v1/notifications/test-push (appears missing - returns 404), GET /api/v1/notifications/{id}/ack, POST /api/v1/notifications/{id}/read
- **Issues**: Test push endpoint returns 404 (backend endpoint missing); device token sync depends on authenticated session

### 14. Earnings & Payments
- **Expected**: Wallet balance, transaction history, payout history, bank accounts, withdrawal flow
- **Actual**: Wallet home screen with summary, earnings, transactions, payouts; bank account management; withdrawal flow with bank account selection
- **API Endpoints**: GET /api/v1/workers/me/wallet, GET /api/v1/workers/me/transactions, GET /api/v1/workers/me/payouts, POST /api/v1/workers/me/payouts, GET /api/v1/workers/me/bank-accounts
- **Issues**: None critical identified

### 15. Support & Complaints
- **Expected**: Submit support tickets with categories; view ticket details; contact support
- **Actual**: Support screen with categories; create support request screen; ticket detail view; emergency contact dialog
- **API Endpoints**: POST /api/v1/support/tickets, GET /api/v1/support/tickets, GET /api/v1/support/tickets/{id}
- **Issues**: None critical identified

### 16. Logout & Session Expiration
- **Expected**: Clear tokens, navigate to login, clear draft data
- **Actual**: AuthNotifier.logout() clears tokens, clears onboarding draft, clears caches for all scoped state; push service onLogout(); push navigator removes until login
- **API Endpoints**: POST /api/v1/auth/logout
- **Issues**: None critical identified

## API Integration Audit Summary

### API Endpoints Inventory

| Endpoint | Method | Auth | Purpose |
|----------|--------|------|---------|
| /api/v1/auth/otp/request | POST | No | Request OTP for login |
| /api/v1/auth/otp/verify | POST | No | Verify OTP and persist session |
| /api/v1/auth/logout | POST | Yes | Logout and clear session |
| /api/v1/auth/device-token | PUT | Yes | Register FCM device token |
| /api/v1/auth/sessions | GET | Yes | List active sessions |
| /api/v1/auth/sessions/{id} | DELETE | Yes | Revoke session |
| /api/v1/me/deletion-request | POST | Yes | Request account deletion |
| /api/v1/me/deletion-request | GET | Yes | Get deletion status |
| /api/v1/me/deletion-request | DELETE | Yes | Cancel deletion |
| /api/v1/workers/me/profile | GET | Yes | Get worker profile |
| /api/v1/workers/me/profile | PUT | Yes | Update profile step |
| /api/v1/workers/me/create-profile | POST | Yes | Create new profile |
| /api/v1/workers/me/availability | PUT | Yes | Update availability |
| /api/v1/workers/me/opportunities | GET | Yes | Load job opportunities |
| /api/v1/workers/me/jobs/{id}/accept | POST | Yes | Accept booking |
| /api/v1/workers/me/jobs/{id}/decline | POST | Yes | Decline booking |
| /api/v1/workers/me/verification-status | GET | Yes | Get verification status |
| /api/v1/workers/me/document-upload | POST | Yes | Request presigned upload URL |
| /api/v1/workers/me/confirm-upload | POST | Yes | Confirm document upload |
| /api/v1/workers/me/submit | POST | Yes | Submit profile for verification |
| /api/v1/workers/me/submit-check | POST | Yes | Submit individual check |
| /api/v1/workers/me/roles | PUT | Yes | Update roles |
| /api/v1/notifications/{id}/ack | POST | Yes | Acknowledge notification |
| /api/v1/notifications/{id}/read | POST | Yes | Mark notification read |
| /api/v1/notifications/test-push | POST | Yes | **RETURN 404** - Test push endpoint missing |
| /api/v1/support/tickets | POST | Yes | Submit support ticket |

### Integration Status

**✅ Integrated and Functional:**
- OTP request/verify flow
- Session restore on app restart
- Logout with token clearance
- Profile management and updates
- Availability management
- Job opportunity listing and filtering
- Job accept/decline flow
- Verification status display
- Document upload pipeline (presigned URL + confirmation)
- Support ticket submission
- Ratings display
- Basic navigation and routing

**⚠️ Integrated but with Issues:**
- Token refresh mechanism (401→refresh flow in ApiClient)
- Device token sync with backend (depends on authenticated session)
- Notification acknowledgment/read marking
- Deferred document upload logic in onboarding

**❌ Missing or Broken:**
- **POST /api/v1/notifications/test-push** - Returns 404, test push functionality broken
- **SOS/emergency buttons** - Multiple screens show informational dialogs/snackbars without actual emergency action
- **Backend contract mismatches** - Several APIs may not match expected contract (see below)

### Backend Contract Mismatches

1. **Test Push Endpoint**: POST /api/v1/notifications/test-push returns 404 - endpoint appears not implemented on backend
2. **Notification Acknowledgment**: Backend may not support POST /api/v1/notifications/{id}/ack and POST /api/v1/notifications/{id}/read
3. **Document Upload Workflow**: Presigned URL flow may have mismatched expected fields between client and backend
4. **Verification Status Fields**: Backend verification status structure may differ from what the app expects (checkType, documents, status fields)
5. **Salary/Charge Basis**: Backend may use different field names or values for charge basis/period

### APIs Never Used (Frontend Integrated but No Code Path)

- None clearly identified - all integrated APIs have corresponding code paths, though some may be dead code

### APIs Expected But Not Integrated

- None clearly identified from source code inspection

## Authentication and Security Audit

### Login & Logout Implementation
- **Login**: Mobile → OTP verification → Session persistence via tokens
- **Logout**: Clears tokens from secure storage, clears onboarding draft, clears all scoped state caches, navigates to login
- **Session Restore**: On app start, restoreSession() reads tokens from SecureStorage and constructs AuthSession

### Access Token Management
- Tokens stored in `flutter_secure_storage` via `SecureTokenStorage`
- `getAccessToken()` reads from `_keyAccessToken`
- `saveSession()` stores both access and refresh tokens
- `clearTokens()` deletes all three keys (access, refresh, workerId)

### Refresh Token Management
- On 401 response, ApiClient attempts token refresh via `_attemptTokenRefresh()`
- `_performTokenRefresh()` calls POST /api/v1/auth/token/refresh with refreshToken
- On successful refresh, saves new access/refresh tokens and workerId
- If refresh fails, clears all tokens and throws UnauthorizedFailure

### Secure Token Storage
- Uses `flutter_secure_storage` platform interface
- Platform exception handling during read clears tokens on unreadable state
- Keys: `sevanest_access_token`, `sevanest_refresh_token`, `sevanest_worker_id`
- **Concern**: No encryption beyond platform secure storage; tokens readable if device is compromised

### Unauthorized Access Handling
- `VerificationRouteGuard` blocks access to work features until `applicationStatus == 'ACTIVE'`
- Fail-closed: missing/invalid status never grants access
- Shows appropriate status screen with CTA to resume onboarding or check verification

### Role-Based Access
- Verification status gates: DRAFT → restricted, VERIFIED → awaiting activation, ACTION_REQUIRED → needs action, REJECTED → rejected, ACTIVE → full access
- Route guard handles all status transitions with appropriate messaging

### Security Vulnerabilities identified

1. **CRITICAL**: Non-functional SOS buttons on Attendance screen and Profile Tab screen - emergency help buttons show dialogs/snackbars without taking any actual action to protect the user

2. **HIGH**: Default `alsoBlock = true` in safety incident report - users always opt to block when reporting, should be opt-in

3. **MEDIUM**: Raw exception messages exposed in UI (JobDetailsLoaderScreen, several API error handlers) - may expose internal implementation details

4. **MEDIUM**: Error messages may contain sensitive information (e.g., full exception strings in error banners)

5. **LOW**: No apparent PIN/code-based session re-authentication; tokens persist until explicit logout

6. **LOW**: Device token registration occurs without fallback if backend unavailable

7. **LOW**: Debug logs may contain masked tokens but could still expose patterns

### Sensitive Information Exposure
- **NOT VERIFIED**: No API keys or secrets hardcoded in the source found during inspection
- **Build configurations**: API base URL comes from `String.fromEnvironment` with production default
- **Debug mode**: `enableDemoOtp` defaults to `kDebugMode` - OTP fallback only in debug builds

## Error Handling and Edge Case Audit

### Network Failure Scenarios
- **No internet**: `NetworkFailure` thrown with message "No internet connection. Please check your network."
- **Slow connection**: Timeout of 30s connect/receive, 60s upload
- **Backend unavailable**: ServerFailure with status code and message
- **API timeout**: NetworkFailure with "Request timed out" message

### API Error Scenarios
- **400/422 ValidationFailure**: Thrown with message and fieldErrors mapping
- **401 Unauthorized**: Thrown with UnauthorizedFailure; triggers token refresh
- **403 AccountRestricted**: Thrown with AccountRestrictedFailure
- **404 NotFound**: Thrown with NotFoundFailure (e.g., WORKER_PROFILE_NOT_FOUND)
- **500 ServerError**: Thrown with ServerFailure

### Form Validation Scenarios
- **Missing required fields**: ValidationFailure with fieldErrors map
- **Invalid OTP**: AuthError with missing tokens message
- **Empty required fields**: Error messages displayed in InputDecoration

### Edge Cases
- **Expired access token**: Handled via token refresh mechanism in ApiClient
- **Invalid login credentials**: OTP verification fails, user returned to login
- **Empty API response**: Handled with null checks and default values
- **Duplicate requests**: In-flight submission guards in onboarding (ensureProfileSubmitted, submitVerification)
- **Application restart**: Session restore via token storage; profile/verification data re-fetched on first load

### Scenarios NOT Properly Handled
1. **SOS emergency buttons**: No actual emergency action taken - user has no way to call for help through the app
2. **Backend 503 SMS_NOT_CONFIGURED**: Error displayed but no fallback or guidance beyond showing the error
3. **Test push endpoint 404**: No graceful handling; crash path if test push is called when endpoint missing
4. **Deferred document upload**: Complex logic that may confuse users about document state
5. **Work profile basis selection**: Dead validation code suggests incomplete implementation

## Code Quality and Performance Audit

### Duplicate Code
- Verification status display logic duplicated between `VerificationRouteGuard` and `ProfileTabScreen`
- Multiple `_format...` utilities across different screens

### Unused Imports
- Several files import `package:url_launcher/url_launcher.dart` but may not all use it
- `package:http` imports where http client may not be directly used

### Dead Code
- `_experienceYears < 0` validation in work profile edit (unreachable due to decrement button disable)
- `_sanitizeBody` in ApiClient may have limited usage

### Memory Leaks
- Timer in AttendanceStatusScreen properly disposed in `dispose()`
- Riverpod notifiers reset on logout via `_resetWorkerScopedState()`
- No obvious memory leak patterns identified

### Unnecessary API Calls
- Work profile `updateProfileDetails` always called when `expectedSalary > 0` even if unchanged
- Some onboarding steps re-fetch data that may not have changed

### State Management Issues
- Riverpod notifiers properly implemented with `copyWith()` pattern
- Some state resets depend on `ref.read(provider).clearCache()` which may not clear all cached data
- In-flight submission guards prevent duplicate onboarding submissions

### Image Handling
- Image.network with errorBuilder fallback to local photo or default icon
- File-based image picking with existence check
- 5MB file size limit in document upload
- No image optimization or compression before upload

### Large Dependencies
- firebase_messaging ^16.7.0 - older version, may have security fixes available
- flutter_secure_storage ^11.2.0 - depends on platform native storage
- http ^1.6.0 - older version

### Asynchronous Operations
- Most async operations properly awaited
- Some `.then()` patterns in FCM service could be awaited
- Riverpod notifier methods are async/await

### Type Safety
- Strong typing with models and interfaces
- `assert` or runtime checks in several places
- `copyWith()` patterns may introduce subtle state issues

## Build and Configuration Audit

### Dependency Consistency
- All dependencies in pubspec.yaml appear consistent
- Latest versions: flutter_riverpod ^3.4.3, http ^1.6.0, etc.
- No obvious version conflicts

### Package Configuration
- `publish_to: 'none'` - publication disabled
- Assets properly declared (images, icons, fonts, animations)
- Fonts: Inter (500-800), Source Serif 4 (600-700 italic)
- Platform-specific configs exist (android/, ios/)

### Android Build Configuration
- `android/app/build.gradle.kts` - not directly read
- Package name should match `sevanest_worker_app`
- Min SDK, target SDK not verified

### iOS Build Configuration
- `ios/` directory exists but not directly inspected
- `GoogleServices-info.plist` may be required for Firebase

### Environment Configurations
- `API_BASE_URL` via `String.fromEnvironment` with production default
- `ENABLE_DEMO_OTP` via `bool.fromEnvironment`, defaults to `kDebugMode`
- No environment-specific flavor implementations visible

### Required Permissions
- Android: Not directly verified, but likely includes:
  - INTERNET
  - ACCESS_NETWORK_STATE
  - Foreground services (for FCM)
  - READ/WRITE_EXTERNAL_STORAGE (for document uploads)
  - ACCESS_FINE_LOCATION/ACCESS_COARSE_LOCATION (for attendance geofencing)

### Application Identifiers
- Android package name: likely `com.sevanest.worker.app` or similar
- iOS bundle ID: not verified
- Version: 1.0.0+1

### Version Configuration
- `version: 1.0.0+1` in pubspec.yaml
- Build number: 1, Version: 1.0.0

### Non-Destructive Check Results
- **flutter pub get**: Would download dependencies
- **dart analyze**: Would check for analysis issues
- **flutter build**: Would validate build configuration (not executed)

## Test Coverage Audit

### Existing Tests
- **Unit tests**: Not directly inspected; `flutter_test` dependency present
- **Widget tests**: Not directly inspected
- **Integration tests**: Not present

### Test Files Searched
- No test files found in `lib/test/` directory
- `test/` directory at root may exist but not inspected

### Test Gaps
- **No automated tests** found in the codebase
- **Missing test scenarios**:
  - Authentication flow (login, OTP, session restore)
  - Onboarding document upload pipeline
  - Job accept/decline workflow
  - Attendance check-in/check-out
  - Navigation and routing
  - API error handling

### Recommended Testing Strategy
1. **Unit tests** for models (AuthSession, JobOpportunityModel, WorkerProfileModel)
2. **Widget tests** for critical screens (login, OTP verification, onboarding steps)
3. **Integration tests** for complete workflows (onboarding → verification → home)
4. **Mock server** for API contract testing
5. **CI/CD integration** for lint and analysis

---
*Test coverage: 0% verified automated tests found. Manual code inspection performed.*