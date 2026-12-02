# Backend API Integration Audit

**Document ID**: `DOC-AUDIT-03`  
**Application**: SevaNest Worker Mobile App  
**Backend Base URL**: `https://sevanest-backend.onrender.com` (Configurable via `--dart-define=API_BASE_URL=...`)  
**Total Endpoints Inventoried**: 48 Distinct Endpoint Contracts  

---

## 1. Network Architecture & Client Configuration

### Network Infrastructure (`ApiClient`)
- **Location**: `lib/core/network/api_client.dart`
- **Underlying HTTP Client**: `package:http/http.dart` Client instance.
- **Base URL Construction**:
  ```dart
  Uri _buildUri(String path, [Map<String, dynamic>? queryParams])
  ```
  Safely combines `AppConfig.apiBaseUrl` with relative path segments and query parameters.
- **Configured Timeouts**:
  - Connect Timeout: 30 seconds (`AppConfig.connectTimeout`).
  - Receive Timeout: 30 seconds (`AppConfig.receiveTimeout`).
  - File Upload Timeout: 60 seconds (`AppConfig.uploadTimeout`).
- **Authorization Header**:
  Attaches `Authorization: Bearer <accessToken>` when `requiresAuth == true`.
- **401 Token Refresh & Concurrency Guard**:
  ```dart
  Future<bool> _attemptTokenRefresh() {
    final activeRefresh = _refreshFuture;
    if (activeRefresh != null) return activeRefresh;
    final future = _performTokenRefresh();
    _refreshFuture = future;
    return future.whenComplete(() {
      if (identical(_refreshFuture, future)) _refreshFuture = null;
    });
  }
  ```
  Concurrently arriving 401 responses wait on the single shared in-flight refresh request, preventing parallel refresh race conditions.
- **Error Mapping**:
  Maps HTTP status codes into typed `Failure` domain entities:
  - `400`: `ValidationFailure` with parsed `fieldErrors` map.
  - `401`: `UnauthorizedFailure`.
  - `403`: `AccountRestrictedFailure`.
  - `404`: `NotFoundFailure`.
  - `500`+: `ServerFailure`.
  - Socket / Timeout: `NetworkFailure`.

---

## 2. Complete Endpoint Inventory & Classification

Each endpoint is classified into one of the following audit statuses:
- **[A] Integrated & Structurally Consistent**: Verified against models, repositories, and unit tests.
- **[B] Potential Request/Response Mismatch**: Field name discrepancies or defensive alias workarounds detected.
- **[C] Missing or Undocumented Backend Contract**: Backend endpoint missing, returns 404, or unconfirmed.
- **[D] Error Handling Incomplete**: Silent failure or misleading state update on HTTP error.
- **[E] Unused or Duplicated**: Defined but not actively reachable from user workflows.

---

### A. Authentication & Session Module (`auth_repository.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/auth/otp/request` | POST | No | `{mobile: String, appType: "WORKER"}` | `{success: bool}` | **[A]** | Standard login/register OTP dispatch. |
| `/api/v1/auth/otp/verify` | POST | No | `{mobile: String, appType: "WORKER", otp: String}` | `AuthSession` | **[A]** | Returns `accessToken`, `refreshToken`, and `workerId`. |
| `/api/v1/auth/token/refresh` | POST | No | `{refreshToken: String}` | `{accessToken: String, refreshToken: String}` | **[A]** | Automatic refresh interceptor in `ApiClient`. |
| `/api/v1/auth/logout` | POST | Yes | Empty | None / 204 | **[A]** | Logs out session; local tokens cleared in `finally`. |
| `/api/v1/auth/device-token` | PUT | Yes | `{token: String, platform: "ANDROID"\|"IOS"}` | Void | **[A]** | Registers FCM token on auth. |
| `/api/v1/auth/device-token` | DELETE | Yes | Empty | Void | **[A]** | De-registers device token on logout. |
| `/api/v1/auth/sessions` | GET | Yes | None | `List<UserSessionModel>` | **[E]** | Endpoint implemented; UI screen (`ActiveSessionsScreen`) orphaned. |
| `/api/v1/auth/sessions/$sessionId` | DELETE | Yes | None | Void | **[E]** | Implemented in repo; UI unreachable. |
| `/api/v1/me/deletion-request` | POST | Yes | `{reason?: String}` | `DeletionRequestModel` | **[A]** | DPDP compliance deletion request. |
| `/api/v1/me/deletion-request` | GET | Yes | None | `DeletionRequestModel?` | **[A]** | Query active deletion status. |
| `/api/v1/me/deletion-request` | DELETE | Yes | None | Void | **[A]** | Cancel pending deletion request. |

---

### B. Worker Profile & Onboarding (`onboarding_repository.dart`, `work_profile_repository_impl.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/workers/me` | GET | Yes | None | `WorkerProfileModel` | **[A]** | Fetches profile, nested address, and draft flags. |
| `/api/v1/workers` | POST | Yes | `{name: String, ...}` | `WorkerProfileModel` | **[A]** | Creates initial worker profile. |
| `/api/v1/workers/me/profile` | PATCH | Yes | `{experienceMonths, languages, expectedSalary, ...}` | `WorkerProfileModel` | **[B]** | Language hardcoded to `['en']` in `onboarding_state.dart:1485`. |
| `/api/v1/workers/me/address` | PATCH | Yes | `{line1, city, postalCode, emergencyContactName, ...}` | `WorkerProfileModel` | **[A]** | Updates address & emergency contact. |
| `/api/v1/workers/me/skills` | PUT | Yes | `{categoryIds: List<String>}` | `WorkerProfileModel` | **[B]** | Custom "Other" service drops predefined roles. |
| `/api/v1/workers/me/availability` | PUT | Yes | `{engagementPreference, areaIds, timeWindows, salaryPeriod}` | `WorkerProfileModel` | **[A]** | Saves clusters, timings, and basis. |
| `/api/v1/workers/me/preferences` | PATCH | Yes | `{engagementPreference, ...}` | `WorkerProfileModel` | **[A]** | Work preferences patch. |
| `/api/v1/workers/me/submit` | POST | Yes | Comprehensive submission JSON | `WorkerProfileModel` | **[B]** | Final submission payload hardcodes `languages: ['en']`. |
| `/api/v1/workers/me/verification/checks/$checkType/documents` | POST | Yes | `{contentType: String, sizeBytes: int}` | `UploadInstruction` | **[A]** | Presigned S3 upload URL request. |
| `/api/v1/workers/me/verification/documents/$documentId/confirm` | POST | Yes | Empty | Void | **[A]** | Confirms S3 document upload completion. |
| `/api/v1/workers/me/verification` | GET | Yes | None | `VerificationStatusModel` | **[A]** | Queries application status & check list. |
| `/api/v1/workers/me/verification/checks/$checkType/submit` | POST | Yes | `{notes?: String, documentId?: String}` | Void | **[A]** | Submits single check for review. |
| `/api/v1/workers/me/step` | PUT | Yes | `{step: int}` | Void | **[A]** | Progress synchronization. |
| `/api/v1/workers/me/step` | GET | Yes | None | `{step: int}` | **[A]** | Retrieves remote step progress. |

---

### C. Opportunities & Bookings (`jobs_repository_impl.dart`, `work_booking_repository_impl.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/workers/me/opportunities` | GET | Yes | `?status=MATCHED` | `List<JobOpportunityModel>` | **[A]** | Parses `WorkerBookingView` contracts. |
| `/api/v1/workers/me/opportunities/$id` | GET | Yes | None | `JobOpportunityModel` | **[A]** | Opportunity detail lookup. |
| `/api/v1/workers/me/opportunities/$jobId/accept` | POST | Yes | Empty | `JobOpportunityModel` | **[A]** | Worker accepts matched booking. |
| `/api/v1/workers/me/opportunities/$jobId/reject` | POST | Yes | `{reason?: String}` | Void | **[A]** | Worker declines matched booking. |
| `/api/v1/workers/me/bookings` | GET | Yes | None | `List<WorkBookingModel>` | **[A]** | Lists confirmed / active bookings. |
| `/api/v1/workers/me/bookings/$bookingId` | GET | Yes | None | `WorkBookingModel` | **[A]** | Single active booking details. |
| `/api/v1/workers/me/bookings/$bookingId/start` | POST | Yes | Empty | `WorkBookingModel` | **[A]** | Transition to in-progress. |
| `/api/v1/workers/me/bookings/$bookingId/complete` | POST | Yes | Empty | `WorkBookingModel` | **[A]** | Marks job complete. |
| `/api/v1/workers/me/bookings/$bookingId/cancel` | POST | Yes | `{reason: String}` | `WorkBookingModel` | **[A]** | Cancels booking. |

---

### D. Attendance Tracking (`attendance_repository_impl.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/workers/me/attendance/bookings` | GET | Yes | None | `List<AttendanceModel>` | **[A]** | Shift attendance listing. |
| `/api/v1/workers/me/attendance/bookings/$bookingId/check-in` | POST | Yes | `{latitude: num, longitude: num, timestamp: String}` | `AttendanceModel` | **[A]** | Dedicated worker shift check-in. |
| `/api/v1/workers/me/attendance/bookings/$bookingId/check-out` | POST | Yes | `{latitude: num, longitude: num, timestamp: String}` | `AttendanceModel` | **[D]** | Screen displays false success on failure. |
| `/api/v1/workers/me/attendance/bookings/$bookingId/summary` | GET | Yes | None | `AttendanceSummaryModel` | **[A]** | Punctuality & attendance stats. |

---

### E. Earnings & Wallet (`earnings_repository_impl.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/workers/me/wallet/summary` | GET | Yes | None | `WalletSummaryModel` | **[A]** | Balance, pending, and total earnings. |
| `/api/v1/workers/me/wallet/transactions` | GET | Yes | None | `List<WalletTransactionItemModel>` | **[A]** | Detailed transaction ledger. |
| `/api/v1/workers/me/bank-accounts` | GET | Yes | None | `List<BankAccountEntity>` | **[A]** | Linked payout bank accounts. |
| `/api/v1/workers/me/bank-accounts` | POST | Yes | Bank details DTO | `BankAccountEntity` | **[A]** | Adds new payout bank account. |
| `/api/v1/workers/me/bank-accounts/$accountId` | DELETE | Yes | None | Void | **[A]** | Deletes bank account. |
| `/api/v1/workers/me/wallet/payouts` | GET | Yes | None | `List<PayoutItemModel>` | **[A]** | Worker payout history. |
| `/api/v1/workers/me/wallet/analytics` | GET | Yes | None | `WalletAnalyticsModel` | **[A]** | Earnings growth analytics. |
| `/api/v1/workers/me/wallet/withdrawals` | POST | Yes | `{amount: num, bankAccountId: String}` | `WithdrawalResponse` | **[A]** | Requests wallet withdrawal. |
| `/api/v1/workers/me/earnings` | GET | Yes | None | `WorkerEarningsViewModel` | **[A]** | General worker earnings overview. |

---

### F. Interviews Module (`interviews_repository_impl.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/workers/me/interviews` | GET | Yes | None | `List<InterviewModel>` | **[A]** | Lists household interview requests. |
| `/api/v1/workers/me/interviews/$interviewId` | GET | Yes | None | `InterviewModel` | **[A]** | Single interview detail. |
| `/api/v1/workers/me/interviews/$interviewId/accept` | POST | Yes | Empty | `InterviewModel` | **[A]** | Accepts interview slot. |
| `/api/v1/workers/me/interviews/$interviewId/decline` | POST | Yes | `{reason?: String}` | Void | **[A]** | Declines interview request. |
| `/api/v1/workers/me/interviews/$interviewId/propose` | POST | Yes | `{proposedTime: String}` | `InterviewModel` | **[A]** | Proposes alternate interview slot. |
| `/api/v1/workers/me/interviews/$interviewId/cancel` | POST | Yes | `{reason?: String}` | Void | **[A]** | Cancels interview. |

---

### G. Safety & Incident Module (`safety_repository_impl.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/safety/blocks` | POST | Yes | `{bookingId: String, reason?: String}` | `SafetyBlockModel` | **[A]** | Blocks customer from future bookings. |
| `/api/v1/safety/blocks` | GET | Yes | None | `List<SafetyBlockModel>` | **[A]** | Lists blocked customers. |
| `/api/v1/safety/blocks/$blockId` | DELETE | Yes | None | Void | **[A]** | Unblocks customer. |
| `/api/v1/safety/reports` | POST | Yes | `{bookingId: String, reasonCode: String, note?: String, alsoBlock: bool}` | `SafetyReportModel` | **[B]** | `alsoBlock` defaults to true in dialog. |
| *`/api/v1/workers/me/safety/sos`* | *POST* | *Yes* | *None* | *None* | **[C]** | **MISSING**: No backend endpoint exists for worker SOS emergency dispatch. |

---

### H. Notifications Module (`notifications_repository_impl.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/notifications` | GET | Yes | `?limit=50` | `List<NotificationItemModel>` | **[A]** | In-app notification inbox. |
| `/api/v1/notifications/unread-count` | GET | Yes | None | `{count: int}` | **[A]** | Badge count query. |
| `/api/v1/notifications/$id/read` | POST | Yes | Empty | Void | **[A]** | Marks single notification as read. |
| `/api/v1/notifications/read-all` | POST | Yes | Empty | Void | **[A]** | Marks all notifications as read. |
| `/api/v1/notifications/test-push` | POST | Yes | `{token: String, title: String, body: String}` | Diagnostic Result | **[C]** | **RETURNS 404**: Live backend has no test-push route. Handled gracefully. |

---

### I. Support Ticketing Module (`support_repository_impl.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/support/categories` | GET | Yes | None | `List<SupportCategoryModel>` | **[A]** | Retrieves support categories. |
| `/api/v1/support/tickets` | GET | Yes | None | `List<SupportTicketModel>` | **[A]** | Lists worker support tickets. |
| `/api/v1/support/tickets/$id` | GET | Yes | None | `SupportTicketModel` | **[A]** | Retrieves ticket details. |
| `/api/v1/support/tickets` | POST | Yes | `CreateTicketDto` | `SupportTicketModel` | **[A]** | Creates support ticket. |
| `/api/v1/support/tickets/$ticketId/messages` | GET | Yes | None | `List<SupportTicketMessageModel>` | **[A]** | Chat messages for ticket. |
| `/api/v1/support/tickets/$ticketId/messages` | POST | Yes | `{body: String}` | `SupportTicketMessageModel` | **[A]** | Sends reply on support ticket. |

---

### J. Metadata Endpoints (`onboarding_repository.dart`)

| Endpoint | Method | Auth | Payload / Params | Response Model | Classification | Audit Notes |
|---|---|---|---|---|---|---|
| `/api/v1/service-categories` | GET | No/Yes | None | `List<Map>` | **[A]** | Standard role/service categories. |
| `/api/v1/service-areas` | GET | No/Yes | None | `List<Map>` | **[A]** | Service clusters (Bengaluru, etc.). |
| `/api/v1/pricing/guidance` | GET | Yes | `?categoryId=...&areaId=...` | `PricingGuidanceResponse` | **[A]** | Recommended minimum/average rate. |
| `/api/v1/ratings/bookings/$bookingId` | GET | Yes | None | `RatingSummaryModel` | **[A]** | Booking ratings & reviews. |

