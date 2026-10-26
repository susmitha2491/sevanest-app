# Worker App | Module 5: Jobs

SevaNest Worker App, Version 1 | Flow document for the Jobs module. Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** let a verified worker receive job opportunities, read the customer's requirement summary, accept or decline, and follow the interview or trial schedule.
- **Feature folder:** `features/jobs` (opportunities, requirement summary, accept / decline).
- **Tab:** Jobs (first tab of the Main shell).
- **Backend areas:** Matching/Search, Booking.
- **Privacy rule:** the worker sees a requirement summary only, never full customer details.
- **Key use case:** AcceptJob (pure Dart rule in the Domain layer).

## 2. Screens

| Screen | Purpose | Primary action |
|--------|---------|----------------|
| Opportunity list | Paginated job cards | Open a job |
| Requirement summary | Customer requirement in short form | Accept (Decline as secondary) |
| Accept / Decline confirmation | Confirm an irreversible choice | Confirm |
| Interview / trial schedule | Date, time and place of the interview or trial | View / back |

## 3. Entry Points

- Jobs tab in the Main shell.
- Push notification deep link to a new job or to the interview / trial schedule.
- Verification approval, which unlocks opportunities.

## 4. Flow at a Glance

Opportunity list → Requirement summary → **Accept** → Confirmation → Interview / trial schedule → outcome decided by the backend → Job confirmation (Module 6).

Opportunity list → Requirement summary → **Decline** → Confirmation → job removed from the list.

## 5. Job Status Labels

| Backend status | Worker label | Next action |
|----------------|--------------|-------------|
| Matched | New job | Open and decide |
| Interview / Trial scheduled | Interview set | View schedule |
| Confirmed | Job confirmed | Go to My Work |
| Active | Working | Go to My Work |
| Completed / Cancelled | Finished / Cancelled | None |

Unknown statuses fall back to a generic label.

## 6. Detailed Flows

### 6.1 Viewing opportunities

1. Worker taps the Jobs tab.
2. A state holder loads the list; a loading view shows meanwhile.
3. The list appears as job cards with a status label and key facts.
4. The list uses pagination and lazy loading as the worker scrolls.
5. Worker pulls to refresh; a "last updated" indicator shows when the data was loaded.
6. If there are no jobs, a friendly empty view is shown.

### 6.2 Reading the requirement summary

1. Worker taps a job card.
2. Requirement summary shows only what the policy allows: service type, engagement type, timings, area, and a short requirement note.
3. Two large buttons are shown: Accept (primary) and Decline.

### 6.3 Accepting a job (how one tap travels)

| Step | What happens |
|------|--------------|
| 1 | Worker taps Accept |
| 2 | A confirmation dialog appears, because accepting is irreversible |
| 3 | Worker confirms; the Riverpod state holder sets loading |
| 4 | The AcceptJob use case runs (pure Dart) |
| 5 | The JobsRepository (domain contract) is called |
| 6 | The repository implementation maps data and calls the API client |
| 7 | The API client adds the token, a request ID and an idempotency key (Proposed) |
| 8 | The call goes through the Mobile API Gateway over HTTPS to the booking service |
| 9 | The result returns as a success, or as a domain failure turned into a plain message |
| 10 | On success, the job is shown with the status returned by the backend (for example Interview set) |

### 6.4 Declining a job

1. Worker taps Decline on the Requirement summary.
2. A confirmation dialog appears.
3. On confirm, the decline request is sent with an idempotency key (Proposed).
4. The job disappears from the list and the worker returns to the Opportunity list.

### 6.5 Interview or trial schedule

1. After acceptance, the backend and operations arrange the interview or trial with the customer.
2. The worker receives a push notification and the job shows the label Interview set.
3. The worker opens the schedule from the Jobs tab or the notification.
4. Schedule card shows date, time and place or instructions.
5. After the interview or trial, the outcome is recorded on the backend.
6. If the customer confirms the worker, the worker receives a notification and the job moves to Job confirmed (see Module 6).
7. If it does not proceed, the job is marked Cancelled or removed and the worker is notified.

## 7. Weak Network Behaviour

Tap Accept → request sent with idempotency key → network drops → clear message with a Retry button → Retry succeeds → one accepted job, never a duplicate.

| Data / action | Behaviour |
|---------------|-----------|
| Opportunity list | Shows last loaded data with a "last updated" indicator |
| Accept / Decline | Requires network; blocked with a clear message when offline |
| Failed write | Never silently dropped; the worker sees success or a plain message with Retry |

## 8. Error and Alternate Paths

| Situation | What the worker sees | What happens |
|-----------|----------------------|--------------|
| Job already taken or withdrawn (conflict) | "This job is no longer available." | Return to the list |
| Unauthorized | "Please log in again." | Login |
| Validation error | One short sentence | Stay on screen |
| Server error | One short sentence and Retry | Retry |
| Worker not verified | Message that verification is pending | Link to Verification status |
| Suspended or blacklisted worker | Clear message | Signed out or restricted |
| Deep link to a job that no longer exists | Short message | Opens the Jobs tab |

## 9. State

- **State held (Riverpod):** opportunity list, selected opportunity and accept / decline progress.
- **Lifetime:** the feature; disposed with it.
- **Source of truth:** the server for job status.

## 10. Analytics (Proposed)

Opportunity viewed, accepted and declined events, without personal data.

## 11. Exit Points

- Job confirmation / Current job (Module 6) after the interview or trial is successful.
- Back to the Opportunity list after a decline.
- Support tab, if the worker wants to raise a question.

## 12. Open Items

- Numeric performance budgets for list loading.
- Exact fields in the customer requirement summary, as agreed with the business.
