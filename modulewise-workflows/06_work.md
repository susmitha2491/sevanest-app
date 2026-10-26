# Worker App | Module 6: Work

SevaNest Worker App, Version 1 | Flow document for the Work module (My Work tab). Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** manage the confirmed job: see the confirmation and start date, view current job details, record attendance or status, and view the earnings or payment reference.
- **Feature folder:** `features/work` (schedule, confirmation, attendance, earnings reference).
- **Tab:** My Work.
- **Backend area:** Booking.
- **Key use case:** UpdateAttendance (pure Dart rule in the Domain layer).
- **Out of scope for V1:** the Worker App has no payment flow, payroll is not included, and attendance is a worker-reported status (no GPS or geofencing).

## 2. Screens

| Screen | Purpose | Primary action |
|--------|---------|----------------|
| Interview / trial schedule | Shown from Jobs and My Work while the job is at the interview stage | View |
| Job confirmation and start date | Confirms the job and shows the start date | Got it / View job |
| Current job | Job details for the active engagement | View attendance |
| Attendance / status | Record and review daily status | Choose a status |
| Earnings / payment reference | Reference information for earnings or payments | View |

## 3. Entry Points

- My Work tab in the Main shell.
- Push notification for job confirmation, start date or schedule change.
- Link from the Jobs tab after an interview or trial succeeds.

## 4. Flow at a Glance

Interview / trial schedule → Job confirmation and start date → Current job (status Working) → Attendance / status each day → Earnings / payment reference → Job finished → Ratings (Module 7) or back to Jobs.

## 5. Job Status Path

New job → Interview set → **Job confirmed** → **Working** → **Finished** (or **Cancelled** at any point).

| Backend status | Worker label | What My Work shows |
|----------------|--------------|--------------------|
| Interview / Trial scheduled | Interview set | Schedule card |
| Confirmed | Job confirmed | Confirmation card with start date |
| Active | Working | Current job, attendance, earnings reference |
| Completed | Finished | Summary, ratings |
| Cancelled | Cancelled | Cancellation message |

## 6. Detailed Flows

### 6.1 Interview / trial schedule

1. Worker opens My Work and sees a schedule card (or arrives from a notification).
2. The card shows date, time and place or instructions.
3. If the schedule changes, the worker gets a notification and the card updates.
4. After the event, the backend records the outcome and sends a notification.

### 6.2 Job confirmation and start date

1. The customer confirms the worker; the backend updates the job to Confirmed.
2. The worker receives a push notification.
3. My Work shows a confirmation card with the job label Job confirmed and the start date.
4. Worker taps the large button to view the job details.

### 6.3 Current job

1. On or after the start date, the job status becomes Working.
2. The Current job screen shows the job summary: service type, engagement type, timings, area, start date.
3. Large buttons lead to Attendance / status and Earnings / payment reference.
4. Customer details are limited to what policy allows.

### 6.4 Attendance / status

| Step | What happens |
|------|--------------|
| 1 | Worker opens Attendance / status; the screen shows the current date and a list of earlier entries |
| 2 | Worker taps the attendance status selector and chooses a status (for example present, absent or leave, as configured) |
| 3 | A confirmation dialog appears before saving |
| 4 | The UpdateAttendance use case runs and the request goes through the API client with an idempotency key (Proposed) |
| 5 | On success, the entry appears in the list with the date and status |
| 6 | On failure, a plain message and Retry are shown; the entry is never silently dropped |

The worker can view past entries by date. Exceptions are reflected as entries with their own status.

### 6.5 Earnings / payment reference

1. Worker opens Earnings / payment reference.
2. Screen shows the earnings or payment reference details where applicable.
3. The screen is view-only; the app has no payment flow.

### 6.6 Finishing or cancelling a job

1. The backend marks the job Completed or Cancelled.
2. The worker is notified.
3. My Work shows Finished or Cancelled.
4. For a finished job, ratings appear in Ratings received (Module 7).
5. The worker returns to the Jobs tab to look for new opportunities.

## 7. Weak Network Behaviour

| Data / action | Behaviour |
|---------------|-----------|
| Current job and schedule | Last loaded data with a "last updated" indicator; refresh when online |
| Attendance writes | Require network; clear message and Retry |
| Earnings reference | Last loaded data with indicator |
| Duplicate taps | The idempotency key makes repeated taps produce one entry |

## 8. Error and Alternate Paths

| Situation | What the worker sees | What happens |
|-----------|----------------------|--------------|
| No current job | Empty view with a button to Jobs | Go to Jobs |
| Attendance save fails | One sentence and Retry | Retry; no silent drop |
| Conflict (entry already recorded) | "Already saved" | List refreshes |
| Unauthorized | "Please log in again." | Login |
| Unknown job status | Generic label | App does not fail |
| Suspended or blacklisted | Clear message | Signed out or restricted |

## 9. State

- **State held (Riverpod):** current job, schedule, attendance entries and earnings reference.
- **Lifetime:** the feature.
- **Source of truth:** the server.

## 10. Exit Points

- Ratings received (Module 7).
- Support tab (Module 8) for a complaint or request.
- Jobs tab for new opportunities.

## 11. Open Items

- The exact attendance status options, to be fixed with the business.
- Which earnings or payment reference fields are shown, to be agreed with the business.
