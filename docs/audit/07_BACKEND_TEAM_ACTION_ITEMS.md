# Backend Team Action Items & Contract Clarifications

**Document ID**: `DOC-AUDIT-07`  
**Application**: SevaNest Worker Mobile App  
**Target Audience**: SevaNest Backend & API Engineering Team  
**Audit Scope**: Strictly backend-dependent contracts, missing endpoints, schema mismatches, and required API behaviors  

---

## 1. Action Item 1: Test Push Notification Endpoint Missing (`POST /api/v1/notifications/test-push`)

- **Endpoint**: `POST /api/v1/notifications/test-push`
- **Current Observed Behavior**:
  The frontend `FcmService.sendTestPushNotification()` dispatches:
  ```json
  POST /api/v1/notifications/test-push
  Headers: { "Authorization": "Bearer <accessToken>", "Content-Type": "application/json" }
  Body: {
    "token": "<fcm_registration_token>",
    "title": "SevaNest Test Notification",
    "body": "Your notifications are working properly.",
    "data": { "category": "SYSTEM_DIAGNOSTIC" }
  }
  ```
  The live backend (`https://sevanest-backend.onrender.com`) returns **HTTP 404 Not Found**.
- **Impact**: The in-app Notification Diagnostics tool cannot verify whether device tokens are valid on FCM servers.
- **Required Backend Action**:
  - Implement `POST /api/v1/notifications/test-push` on the backend to trigger an immediate FCM message to the provided token via Firebase Admin SDK.
  - Or, if this endpoint is deprecated, confirm that the diagnostics screen should be removed from the worker production build.

---

## 2. Action Item 2: Business & Backend Clarification for Emergency SOS Requirements

- **Domain**: Safety, Emergency Assistance & Incident Dispatch
- **Current Observed Behavior**:
  The mobile application has two SOS entry points:
  1. Profile tab top bar ("SOS Help" button displaying `"Connecting to SevaNest Emergency Helpline (24x7)..."` via SnackBar).
  2. Active shift screen ("Report Safety Concern or Incident" button displaying an informative dialog advising workers to call 112).
  Neither screen initiates an actual phone call, launches a platform dialer (`tel:`), or dispatches a network event to the backend. Currently, no emergency distress endpoint exists in `SafetyRepository` or the backend API documentation, nor is any internal helpline phone number configured in the repository.
- **Required Business & Backend Action**:
  Product, business, and backend engineering teams must formally establish the intended emergency behavior for worker SOS actions:
  a. **Personal Emergency Services**: Should the action launch the device dialer to call national emergency services (`112`) for immediate physical danger/police/ambulance?
  b. **In-App Emergency Event Dispatch**: Should the app dispatch an in-app emergency event payload to notify SevaNest operations coordinators and log incident details with GPS coordinates?
  c. **Internal 24x7 Helpline**: Should the action launch a phone dialer connecting to a dedicated internal SevaNest 24x7 worker support helpline?
- **Strict Constraint — Do Not Assume or Invent Contacts / Contracts**:
  - The engineering team must not invent an internal phone number or assume an unverified contract.
  - Calling `112` is exclusively for personal physical emergencies and is NOT the SevaNest corporate helpline.
  - If option (b) is selected and an in-app backend dispatch endpoint is required, the following illustrative contract format is recommended for consideration pending backend confirmation:
    ```http
    POST /api/v1/workers/me/safety/sos
    Headers: { "Authorization": "Bearer <accessToken>" }
    Body: {
      "bookingId": "bk-1234",          // Optional: active booking reference
      "latitude": 12.9716,            // Optional: worker current GPS coordinates
      "longitude": 77.5946,
      "batteryLevel": 85,             // Optional: device battery percentage
      "triggerSource": "APP_TOP_BAR"  // "ACTIVE_SHIFT" | "APP_TOP_BAR"
    }
    ```
  - Backend and operations teams must specify SLA response protocols, coordinator notifications, and incident logging prior to client implementation.

---

## 3. Action Item 3: Clarification of Verification Status Schema & Field Aliases

- **Endpoint**: `GET /api/v1/workers/me/verification` (or `/api/v1/workers/me/verification-status`)
- **Current Observed Behavior**:
  The mobile app employs defensive multi-field resolution in `onboarding_state.dart` and `VerificationStatusModel` due to ambiguous backend naming:
  - Application Status: resolved across `applicationStatus`, `status`, `appStatus`, `overallStatus`.
  - Verification Level: resolved across `verificationLevel`, `level`, `tier`.
  - Checks Array: resolved across `checks`, `items`, `verificationChecks`.
  - Document Object: resolved across `documents`, `docs`, `files`.
- **Required Backend Action**:
  Provide an official OpenAPI contract establishing the canonical schema:
  ```json
  {
    "id": "v-1001",
    "workerId": "w-501",
    "applicationStatus": "ACTIVE", // "DRAFT" | "SUBMITTED" | "UNDER_REVIEW" | "ACTION_REQUIRED" | "ACTIVE" | "REJECTED"
    "verificationLevel": "STANDARD", // "TIER_1" | "TIER_2" | "NOT_STARTED"
    "rejectionReason": null,
    "checks": [
      {
        "id": "chk-1",
        "checkType": "IDENTITY", // "IDENTITY" | "ADDRESS" | "PREVIOUS_EMPLOYMENT" | "POLICE_CLEARANCE"
        "status": "APPROVED", // "PENDING" | "SUBMITTED" | "APPROVED" | "REJECTED" | "ACTION_REQUIRED"
        "reviewerRemarks": null,
        "rejectionCode": null,
        "isMandatory": true,
        "documents": [
          {
            "id": "doc-01",
            "documentType": "AADHAAR",
            "fileUrl": "https://storage...",
            "maskedDocumentNumber": "•••• 1234",
            "expiresAt": null
          }
        ]
      }
    ]
  }
  ```

---

## 4. Action Item 4: Worker Profile Submission Schema & Multi-Language Support

- **Endpoint**: `POST /api/v1/workers/me/submit`
- **Current Observed Behavior**:
  The mobile client currently sends dual aliases to accommodate backend uncertainty:
  ```json
  {
    "categories": ["cat-cook", "cat-driver"],
    "categoryIds": ["cat-cook", "cat-driver"],
    "languages": ["hi", "kn", "en"],
    "preferredLanguage": "hi",
    "experience": 36,
    "experienceMonths": 36,
    "experienceYears": 3,
    "areas": ["area-koramangala"],
    "areaIds": ["area-koramangala"],
    "timeWindows": [{"start": "08:00", "end": "18:00"}],
    "expectedSalary": 18000,
    "engagementPreference": "FULL_TIME"
  }
  ```
- **Required Backend Action**:
  - Confirm whether the backend expects `categoryIds` (UUID strings) or `categories`.
  - Confirm whether `experience` represents whole months or whole years.
  - Confirm that `languages` accepts an array of ISO language codes (`["hi", "kn", "en"]`) and persists all items rather than overwriting with `['en']`.

---

## 5. Action Item 5: Attendance Recording for ABSENT & ON_LEAVE Statuses

- **Endpoint**: `POST /api/v1/workers/me/attendance/bookings` or `POST /api/v1/workers/me/attendance/status`
- **Current Observed Behavior**:
  The check-in endpoint (`POST .../check-in`) requires `latitude` and `longitude` within a geofence. When a worker is sick or on leave, they are not at the household location and cannot check in.
- **Required Backend Action**:
  - Confirm the exact endpoint and payload for submitting an absence notice:
    ```json
    POST /api/v1/workers/me/attendance/bookings
    {
      "bookingId": "bk-7821",
      "status": "ON_LEAVE", // "ABSENT" | "ON_LEAVE"
      "date": "2026-11-16",
      "notes": "Fever and unable to report for shift today."
    }
    ```
  - Confirm whether this endpoint requires coordinate parameters or bypasses the geofence check when status is `ABSENT` / `ON_LEAVE`.

