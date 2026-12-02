# API Integration Audit

## API Inventory

### Authentication Endpoints

| # | Endpoint | Method | Auth | Contract Details |
|---|----------|--------|------|------------------|
| 1 | `/api/v1/auth/otp/request` | POST | No | Request OTP for worker login. Body: `{mobile, appType: WORKER}`. Returns void/200 on success. |
| 2 | `/api/v1/auth/otp/verify` | POST | No | Verify OTP code. Body: `{mobile, appType: WORKER, otp}`. Returns AuthSession with accessToken, refreshToken, workerId on success. |
| 3 | `/api/v1/auth/logout` | POST | Yes | Logout worker. Proceeds with local logout regardless of network response. Clears tokens locally. |
| 4 | `/api/v1/auth/device-token` | PUT | Yes | Register FCM device token. Body: `{token, platform: ANDROID/IOS}`. |
| 5 | `/api/v1/auth/sessions` | GET | Yes | List active sessions. Returns list of UserSessionModel. |
| 6 | `/api/v1/auth/sessions/{id}` | DELETE | Yes | Revoke specific session. |
| 7 | `/api/v1/me/deletion-request` | POST | Yes | Request DPDP account deletion. Body may include `reason`. Returns DeletionRequestModel. |
| 8 | `/api/v1/me/deletion-request` | GET | Yes | Get deletion request status. Returns DeletionRequestModel? or null. |
| 9 | `/api/v1/me/deletion-request` | DELETE | Yes | Cancel account deletion request. |

### Worker Profile & Onboarding Endpoints

| # | Endpoint | Method | Auth | Contract Details |
|---|----------|--------|------|------------------|
| 10 | `/api/v1/workers/me/profile` | GET | Yes | Get worker profile. Returns WorkerProfileModel. May return 404 WORKER_PROFILE_NOT_FOUND. |
| 11 | `/api/v1/workers/me/profile` | PUT | Yes | Update profile step. Body: stepData map. Returns updated profile. |
| 12 | `/api/v1/workers/me/create-profile` | POST | Yes | Create new worker profile. Body: `{name, dateOfBirth, gender}`. |
| 13 | `/api/v1/workers/me/availability` | PUT | Yes | Update availability. Body: `{engagementPreference, areaIds, timeWindows}`. |
| 14 | `/api/v1/workers/me/submit` | POST | Yes | Submit profile for verification. Body: comprehensive payload with categories, languages, experience, areas, timeWindows, expectedSalary, engagementPreference. |
| 15 | `/api/v1/workers/me/document-upload` | POST | Yes | Request presigned upload URL. Body: `{checkType, contentType, sizeBytes}`. Returns `{documentId, uploadUrl, httpMethod, contentType}`. |
| 16 | `/api/v1/workers/me/confirm-upload` | POST | Yes | Confirm document upload. Body: `{documentId}`. |
| 17 | `/api/v1/workers/me/submit-check` | POST | Yes | Submit individual verification check. Body: `{checkType}`. |
| 18 | `/api/v1/workers/me/roles` | PUT | Yes | Update roles. Body: `{roleCategoryIds, roleNames}`. |
| 19 | `/api/v1/workers/me/verification-status` | GET | Yes | Get verification status. Returns VerificationStatusModel with checks array. |

### Job & Booking Endpoints

| # | Endpoint | Method | Auth | Contract Details |
|---|----------|--------|------|------------------|
| 20 | `/api/v1/workers/me/opportunities` | GET | Yes | Get job opportunities. Returns list of JobOpportunityModel. Filterable by status. |
| 21 | `/api/v1/workers/me/jobs/{id}/accept` | POST | Yes | Accept job booking. Returns updated JobOpportunityModel. |
| 22 | `/api/v1/workers/me/jobs/{id}/decline` | POST | Yes | Decline job booking. Body may include `reason`. Returns success bool. |
| 23 | `/api/v1/workers/me/jobs/{id}` | — | — | **Not explicitly integrated** - individual job detail fetching appears in JobDetailsLoaderScreen. |

### Notification Endpoints

| # | Endpoint | Method | Auth | Contract Details |
|---|----------|--------|------|------------------|
| 24 | `/api/v1/notifications/test-push` | POST | Yes | **RETURN 404** - Test push endpoint appears not implemented on backend. Used by FcmService.sendTestPushNotification(). |
| 25 | `/api/v1/notifications/{id}/ack` | POST | Yes | Acknowledge notification. Body: `{eventType: RECEIVED/DISPLAYED/TAPPED}`. |
| 26 | `/api/v1/notifications/{id}/read` | POST | Yes | Mark notification as read. Body: `{eventType}`. |

### Support Endpoints

| # | Endpoint | Method | Auth | Contract Details |
|---|----------|--------|------|------------------|
| 27 | `/api/v1/support/tickets` | POST | Yes | Submit support ticket. Body: ticket category, messages, etc. |
| 28 | `/api/v1/support/tickets` | GET | Yes | List support tickets. Returns list of support ticket models. |
| 29 | `/api/v1/support/tickets/{id}` | GET | Yes | Get ticket detail. Returns support ticket model. |

### Deprecated/Unused Endpoints
- None clearly identified; all appear to have corresponding code paths.

## Endpoints Status Summary

### ✅ Confirmed Working (Frontend Integrated)
- `/api/v1/auth/otp/request` - OTP request flow
- `/api/v1/auth/otp/verify` - OTP verification and session creation
- `/api/v1/auth/logout` - Logout with local cleanup
- `/api/v1/workers/me/profile` - Profile GET and PUT
- `/api/v1/workers/me/availability` - Availability updates
- `/api/v1/workers/me/opportunities` - Job opportunities listing
- `/api/v1/workers/me/jobs/{id}/accept` - Job acceptance
- `/api/v1/workers/me/jobs/{id}/decline` - Job decline
- `/api/v1/workers/me/verification-status` - Verification status
- `/api/v1/workers/me/document-upload` - Document upload presigned URL
- `/api/v1/workers/me/confirm-upload` - Document confirmation
- `/api/v1/support/tickets` - Support ticket submission

### ⚠️ Conditionally Working
- `/api/v1/auth/device-token` - Requires authenticated session; defers if no token
- `/api/v1/me/deletion-request` - Full CRUD flow implemented
- `/api/v1/workers/me/submit` - Profile submission for verification
- `/api/v1/workers/me/submit-check` - Individual check submission
- `/api/v1/workers/me/roles` - Role updates
- `/api/v1/notifications/{id}/ack` - Notification acknowledgment (backend support unknown)
- `/api/v1/notifications/{id}/read` - Notification read marking (backend support unknown)

### ❌ Missing or Broken
- **`/api/v1/notifications/test-push`** - Returns 404, endpoint not implemented on backend. Affects FcmService.sendTestPushNotification() test functionality.
- **SOS emergency buttons** - Frontend integrated but no backend action; shows dialogs without actual emergency service connection.

## Integration Mismatches (Frontend vs Backend Contract)

1. **Test Push Endpoint**: `POST /api/v1/notifications/test-push` returns 404. Frontend code in `FcmService.sendTestPushNotification()` handles this gracefully by catching the error and returning a TestPushResult with `isEndpointMissing: true`, but the endpoint itself is not available on the backend.

2. **Notification Acknowledgment/Read**: Endpoints `POST /api/v1/notifications/{id}/ack` and `POST /api/v1/notifications/{id}/read` are called in the code but backend contract not verified. May return 404 or fail silently.

3. **Document Upload Workflow**: The presigned URL flow (`POST /api/v1/workers/me/document-upload` → upload → `POST /api/v1/workers/me/confirm-upload`) may have field mismatches. The client sends `{checkType, contentType, sizeBytes}` but backend may expect different field names.

4. **Verification Status Fields**: The app expects `VerificationStatusModel` with `checks` array containing `checkType`, `documents`, `status`, `maskedDocumentNumber`, `documentExpiresOn`. Backend may use different field names or structure.

5. **Charge Basis / Salary Period**: Multiple field name variations handled in `ChargeBasis.fromJson()` and `JobOpportunityModel.fromJson()`:
   - `salaryPeriod`, `expectedSalaryPeriod`, `chargeBasis`, `budgetPeriod`, `ratePeriod`, `salaryCadence`
   - Backend may use any of these; app handles many variations defensively.

6. **Role Category IDs**: Frontend sends `roleCategoryIds` list; backend may expect different field name or structure.

7. **Experience Months**: Frontend calculates `experienceMonths = experienceYears * 12`; backend may expect different format or field name.

8. **Engagement Preference**: Frontend uses strings like `FULL_TIME`, `PART_TIME`, `CONTRACT`; backend may use different enum values.

## Missing API Requirements (Identified Gaps)

1. **Test Push Endpoint**: Backend must implement `POST /api/v1/notifications/test-push` for FCM testing functionality.

2. **Emergency/ SOS API**: No API endpoint exists for emergency/ SOS functionality. The frontend shows dialogs/snackbars but has no backend integration for actual emergency response.

3. **Notification Management Endpoints**: `POST /api/v1/notifications/{id}/ack` and `POST /api/v1/notifications/{id}/read` may need backend implementation to complete the notification workflow.

4. **Document Upload Presigned URL Fields**: Backend should document exact expected fields for document upload presigned URL request.

5. **Verification Check Submission**: The `submit-check` endpoint per check type (IDENTITY, ADDRESS, etc.) should have clear contract documentation.

6. **Account Deletion Grace Period API**: DPDP compliance deletion flow may need additional backend endpoints for grace period management and status tracking.

7. **Emergency Contact Update API**: No dedicated API found for updating emergency contact details; currently handled through onboarding profile steps.

8. **Push Subscription/Firebase Token Refresh API**: Backend may need endpoint to handle FCM token registration and updates beyond the current `/api/v1/auth/device-token`.

## Backend Issues Requiring Clarification

1. **Test Push Endpoint Status**: Is `POST /api/v1/notifications/test-push` intentionally not implemented? Should it return 404 or be implemented?

2. **SOS/Emergency Backend**: Is there a backend endpoint for emergency SOS functionality, or is this feature entirely frontend-only (which would be a security concern)?

3. **Notification Contract**: What is the expected backend contract for notification ack/read endpoints? Current 404 on test-push suggests may endpoints are missing.

4. **Verification Status Structure**: What is the exact backend structure for verification status? The app handles multiple field name variations defensively, suggesting uncertainty in the contract.

5. **Document Upload Workflow**: What is the exact document upload flow? Presigned URL → upload → confirm? What fields are required at each step?

6. **Response Deadline Logic**: Job opportunities have `responseDeadlineHours = 4` hardcoded in model; is this backend-provided or hardcoded?

7. **Engagement Preference Values**: What are the valid engagement preference values on the backend? Frontend uses `FULL_TIME`, `PART_TIME`, `CONTRACT` but backend may use different values.

8. **Rate Period Format**: Backend may use `DAY`, `HOUR`, `MONTH`, `ONE_TIME` or different values; the app handles many variations but backend contract should be clarified.