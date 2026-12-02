# Backend Team Issues

Consolidated list of backend API contract issues, missing endpoints, and required clarifications identified from frontend implementation analysis.

## Missing Endpoints

| # | Endpoint | Method | Purpose | Evidence from Frontend | Impact |
|---|----------|--------|---------|------------------------|--------|
| MISSING-01 | `/api/v1/notifications/test-push` | POST | Test push notification dispatch for FCM setup verification | `FcmService.sendTestPushNotification()` calls this endpoint and handles 404 gracefully (returns `TestPushResult` with `isEndpointMissing: true`). Code at `fcm_service.dart:1106-1111` catches the error and returns appropriate result. | **High** - Test push functionality completely broken; developers cannot verify FCM setup |
| MISSING-02 | `/api/v1/support/tickets/{id}` | GET | Get support ticket detail by ID | `SupportRepositoryImpl` not directly inspected but `create_support_request_screen.dart` and `support_ticket_detail_screen.dart` imply need for ticket retrieval; `support_state.dart` manages ticket list state. | **Medium** - Support ticket detail view may not have backend data source |
| MISSING-03 | `/api/v1/me/bank-accounts` | GET | List worker's bank accounts | `bank_account_screen.dart` exists and likely fetches bank accounts; `withdrawal_flow_screen.dart` references bank account selection. No explicit GET endpoint found in `auth_repository.dart`. | **Medium** - Withdrawal flow may fail if bank accounts not fetchable |
| MISSING-04 | `/api/v1/me/payouts` | GET | List payout history | `payout_history_screen.dart` exists; `wallet_state.dart` manages payout state. No explicit endpoint in repository. | **Medium** - Payout history view may be broken |

## Incorrect API Contracts

| # | Endpoint | Issue | Evidence from Frontend | Required Clarification |
|---|----------|-------|------------------------|------------------------|
| CONTRACT-01 | `/api/v1/notifications/test-push` | Returns 404 - endpoint not implemented | `FcmService.sendTestPushNotification()` at `fcm_service.dart:1106` calls this endpoint and catches `404/NotFoundFailure`. Returns `TestPushResult` with `isEndpointMissing: true`. | **Urgent**: Is this endpoint intentionally not implemented? Should it be removed from frontend code or implemented on backend? |
| CONTRACT-02 | `/api/v1/workers/me/verification-status` | Field structure uncertainty | App at `onboarding_state.dart:310-343` syncs verification status from backend, handling multiple field name variations (`checkType`, `documents`, `status`, `maskedDocumentNumber`, `documentExpiresOn`). Defensively handles many field name variants suggesting backend contract instability. | **High**: What is the exact backend structure? Which fields are mandatory? |
| CONTRACT-03 | `/api/v1/workers/me/submit` | Profile submission payload structure | `OnboardingNotifier._executeEnsureProfileSubmitted()` at `onboarding_state.dart:1498-1515` builds comprehensive payload with many field aliases (`categories`, `categoryIds`, `areas`, `areaIds`, `timeWindows`, `expectedSalary`, etc.). Multiple field name variations handled. | **High**: Backend expected payload structure? Which `categoryIds` vs `categories` vs `category` field name? |
| CONTRACT-04 | `/api/v1/workers/me/document-upload` | Presigned URL request fields | Client sends `{checkType, contentType, sizeBytes}` per `uploadDocumentFile()` at `onboarding_state.dart:647-651`. Backend may expect different field names or additional fields. | **High**: What exact fields does backend expect? What does response `{documentId, uploadUrl, httpMethod, contentType}` structure look like? |
| CONTRACT-05 | `/api/v1/workers/me/roles` | Role update fields | `OnboardingNotifier.saveServiceRoles()` and `saveRolesAndLanguages()` update roles via `repo.updateRoles(roleCategoryIds)`. Backend expected structure for role IDs not clearly documented. | **Medium**: What format does backend expect for roleCategoryIds? |
| CONTRACT-06 | `/api/v1/workers/me/availability` | Charge basis/period field names | Multiple field names handled defensively: `salaryPeriod`, `expectedSalaryPeriod`, `chargeBasis`, `budgetPeriod`, `ratePeriod`, `salaryCadence` in `ChargeBasis.fromJson()` and `JobOpportunityModel.fromJson()`. | **Medium**: What is the canonical backend field name for charge basis/period? |
| CONTRACT-07 | `/api/v1/auth/device-token` | Token registration format | Client sends `{token, platform: ANDROID/IOS}` via `PUT /api/v1/auth/device-token`. FCM service registers device token with backend. | **Medium**: Does backend accept any token format? What response structure expected? |
| CONTRACT-08 | `/api/v1/auth/otp/verify` | OTP verification success response | `AuthSession.fromJson()` at `auth_session.dart:14-25` resolves `accessToken`, `refreshToken`, `workerId` from variable JSON fields (`accessToken`/`token`, `refreshToken`, `workerId`/`userId/`id`). | **Medium**: What is the exact success response structure from backend? |

## Required Clarifications from Backend Team

| # | Clarification Topic | Current Frontend Assumption | Risk if Incorrect | Priority |
|---|---|---|---|---|
| CLARIF-01 | Test push endpoint status | Endpoint exists but returns 404 (code handles gracefully) | Wasted developer effort; cannot verify FCM setup; may need to implement or remove | **Critical** |
| CLARIF-02 | Verification status structure | Backend returns `VerificationStatusModel` with `checks` array; app handles field name variants | App may fail to display correct status; document counts may be wrong; route guard may misbehave | **Critical** |
| CLARIF-03 | Profile submission payload | Backend expects specific payload structure at `POST /api/v1/workers/me/submit` | Profile submission may fail; wrong fields sent; backend returns validation error | **Critical** |
| CLARIF-04 | Document upload workflow | Presigned URL → upload → confirm flow is correct; fields match backend expectations | Document upload may fail; documents may not be tracked correctly; KYC may be incomplete | **High** |
| CLARIF-05 | Charge basis / salary period | Backend uses canonical `DAY`, `HOUR`, `MONTH`, `ONE_TIME` values | App's defensive parsing may mask backend issues; wrong period may be sent | **Medium** |
| CLARIF-06 | Role category IDs format | Backend expects specific format for role IDs in `updateRoles()` | Role updates may fail; worker may not get correct service categories | **Medium** |
| CLARIF-07 | Engagement preference values | Backend accepts `FULL_TIME`, `PART_TIME`, `CONTRACT` (or other values) | Wrong engagement preference saved; may affect job matching and availability | **Medium** |
| CLARIF-08 | Notification ack/read endpoints | `POST /api/v1/notifications/{id}/ack` and `POST /api/v1/notifications/{id}/read` are functional | Notification state may not sync correctly; unread count may be inaccurate | **Medium** |
| CLARIF-09 | SOS emergency backend | No backend endpoint for emergency SOS; frontend shows dialogs only | Security concern; users have no actual emergency assistance through app | **Critical** |
| CLARIF-10 | Account deletion grace period | DPDP compliance deletion flow with 30-day grace period | Deletion flow may not match compliance requirements; legal risk | **High** |

## Evidence from Frontend Implementation

### 1. Test Push Endpoint (fcm_service.dart:1068-1143)
- `FcmService.sendTestPushNotification()` calls `POST /api/v1/notifications/test-push`
- Code explicitly handles 404: `if (errMsg.contains('404') || errMsg.contains('NotFoundFailure'))`
- Returns `TestPushResult(success: false, isEndpointMissing: true, message: 'Backend test push endpoint returned 404.')`
- **Evidence**: Endpoint not implemented on backend; frontend code handles error gracefully

### 2. Verification Status Complexity (onboarding_state.dart:310-343)
- App syncs truthful backend verification status
- Handles multiple field name variations: `checkType`, `maskedDocumentNumber`, `documentExpiresOn`
- Migrates document status from `chk.documents` and `chk.status`
- **Evidence**: Backend verification status structure is uncertain; app built with defensive field name handling

### 3. Profile Submission Payload (onboarding_state.dart:1498-1515)
- Complex payload with many field aliases:
  - `categories` / `categoryIds`
  - `areas` / `areaIds`
  - `expectedSalary` with nullable `?` operator
- Uses `expYears * 12` for `experienceMonths`
- **Evidence**: Backend contract for profile submission not fully documented; app handles many variations

### 4. Document Upload Workflow (onboarding_state.dart:617-695)
- `uploadDocumentFile()` requests presigned URL, uploads file, confirms upload
- Deferred upload logic when backend requires profile submission first
- `recordDocumentUpload()` persists document state locally
- **Evidence**: Complex workflow with multiple steps; backend contract should be clarified

### 5. Charge Basis Multiple Field Names (charge_basis.dart:139-148)
- `ChargeBasis.fromJson()` tries multiple field names: `salaryPeriod`, `expectedSalaryPeriod`, `chargeBasis`, `budgetPeriod`, `ratePeriod`, `salaryCadence`
- `tryParse()` normalizes many string variations
- **Evidence**: Backend may use any of these field names; app handles all variants defensively

### 6. Auth Session JSON Resolution (auth_session.dart:14-25)
- `AuthSession.fromJson()` resolves `accessToken`/`token`, `refreshToken`, `workerId`/`userId`/`-`id`
- Worker ID resolved through nested fallback chain
- **Evidence**: Backend JSON structure may vary; app handles multiple possible field names

### 7. SOS Buttons Non-Functional (attendance_status_screen.dart:635-654, profile_tab_screen.dart:228-237)
- No backend API integration for emergency functionality
- Dialogs and snackbars shown without any API calls or external intents
- **Evidence**: Emergency SOS feature exists only as frontend UI; no API integration or external service connection

### 8. Default Block Behavior (safety_blocked_users_screen.dart:166)
- `alsoBlock` initialized to `true` in `_showReportDialog()`
- Users cannot opt-out of blocking when reporting incident
- **Evidence**: Frontend default may not match backend or compliance requirements; should be explicit user choice