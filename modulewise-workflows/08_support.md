# Worker App | Module 8: Support

SevaNest Worker App, Version 1 | Flow document for the Support module. Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** let the worker raise a support request or complaint and follow its progress.
- **Feature folder:** `features/support` (requests and complaints).
- **Tab:** Support (third tab of the Main shell).
- **Backend area:** Support/Complaint. Tickets are handled by support executives in the admin portal; the app only creates and displays them.
- **Not included:** in-app chat or call masking (Phase 2).

## 2. Screens

| Screen | Purpose | Primary action |
|--------|---------|----------------|
| Support home | List of existing requests and a way to create a new one | Create request |
| Create request / complaint | Short form to describe the issue | Submit |
| Request status | Status and updates for one request | View / back |

## 3. Entry Points

- Support tab in the Main shell.
- Links from My Work, Jobs or Ratings (for a concern about a job or rating).
- Push notification about a request update (deep link to Request status).

## 4. Flow at a Glance

Support tab → Create request / complaint → Submit → Request status → updates from the support team → resolved → back to Support home.

## 5. Detailed Flows

### 5.1 Opening Support

1. Worker taps the Support tab.
2. A state holder loads the request list; a loading view is shown.
3. The screen shows a large Create request button and the list of earlier requests, each with a status label.
4. If no requests exist, an empty view explains how to ask for help.

### 5.2 Creating a request or complaint

| Step | What happens |
|------|--------------|
| 1 | Worker taps Create request |
| 2 | Worker selects a request type (for example a question, a complaint about a job, an issue with verification, an app problem; exact types are configured on the backend) |
| 3 | If the issue relates to a job, the worker may select the related job from a short list |
| 4 | Worker adds a short description in a few lines |
| 5 | Local validation: a type and a description are required |
| 6 | Worker taps Submit; a confirmation appears |
| 7 | The request is sent to the backend; a request ID is returned |
| 8 | A success message is shown and the worker is taken to Request status |

While the worker is typing, the draft is kept; it is cleared on a successful submit.

### 5.3 Following a request

1. Worker opens a request from the list.
2. Request status shows the type, the date, the description and a status label with an icon.
3. Updates from the support team appear as status changes and short notes.
4. A push notification tells the worker when the status changes.
5. Tapping the notification opens Request status directly.

### 5.4 Resolution

1. Support marks the request resolved.
2. The worker sees the status as Resolved with the resolution note.
3. If the worker still has a concern, they can create a new request that refers to the earlier one.

## 6. Request Status Labels (Proposed)

| Backend status (example) | Worker label |
|--------------------------|--------------|
| Open | Sent |
| Assigned / In progress | Being handled |
| Escalated | Being handled |
| Resolved / Closed | Resolved |

The exact status names are defined by the backend and mapped to short labels by the status mapping class. Unknown statuses fall back to a generic label.

## 7. Error and Alternate Paths

| Situation | What the worker sees | What happens |
|-----------|----------------------|--------------|
| Missing type or description | Short message on the field | Submit blocked |
| No network when submitting | "No internet. Your request is saved." with Retry | Draft kept; worker retries |
| Submit fails (server) | One sentence and Retry | Retry |
| Double tap on Submit | One request created | Idempotency key (Proposed) |
| No requests yet | Empty view | Create request |
| List cannot load | Last loaded list with "last updated", or an error view with Retry | Retry |
| Deep link to a request that no longer exists | Short message | Opens Support home |
| Unauthorized | "Please log in again." | Login |

## 8. State

- **State held (Riverpod):** request list and the draft of a request being created.
- **Lifetime:** the feature.
- **Source of truth:** the server.

## 9. Analytics (Proposed)

Support request created, without personal data in the event.

## 10. Exit Points

- Request status after Submit.
- Back to the Support home.
- My Work, Jobs or Ratings when the worker returns to the related item.

## 11. Open Items

- The list of request and complaint types, to be configured with operations.
- The exact set of statuses to show to workers.
