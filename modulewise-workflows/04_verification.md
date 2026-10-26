# Worker App | Module 4: Verification

SevaNest Worker App, Version 1 | Flow document for the Verification module. Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** show the worker where their verification stands and let them fix any document that was rejected or needs a recheck.
- **Feature folder:** `features/verification` (document status, resubmission).
- **Backend area:** Worker Verification. The backend (operations and verification executives) decides the status; the app only displays it.
- **Key principle:** a worker is never shown as fully verified until the configured checks are approved by an authorized operations user. The server is the source of truth.

## 2. Screens

| Screen | Purpose | Primary action |
|--------|---------|----------------|
| Verification status | Overall status and one status per document | Open a document (when action is needed) |
| Resubmit document | Remarks and capture again | Take photo / Upload |

## 3. Entry Points

- Automatically after the final onboarding Submit.
- Every app launch until the worker is approved (shown prominently).
- Profile tab → Documents / verification.
- Push notification about a verification change.

## 4. Flow at a Glance

Onboarding Submit → Verification status (Not sent / Sent) → Checking → **Verified** → Jobs unlocked.

Checking → **Needs action** → Resubmit document → upload queue → Received → Under review → Verified.

Verified → **Check again** (recheck due) → Resubmit document → Under review → Verified.

## 5. Status Mapping

**Overall verification status**

| Backend status | Worker label | Meaning | Next action for the worker |
|----------------|--------------|---------|-----------------------------|
| Not submitted | Not sent | Profile not submitted yet | Finish onboarding |
| Submitted | Sent | Profile received | Wait |
| In review | Checking | Operations are reviewing | Wait |
| Approved | Verified | All checks approved | Use the app for jobs |
| Rejected | Needs action | A document or item needs fixing | Open and resubmit |
| Recheck due | Check again | A document needs rechecking | Open and resubmit |

**Per-document status**

| Label | Meaning |
|-------|---------|
| Uploading | File is being sent |
| Received | Server has the file |
| Under review | Reviewer is checking it |
| Approved | Document accepted |
| Needs action | Rejected; capture again and resubmit |

One mapping class converts a backend status into a short label, an icon and a next action. Unknown statuses fall back to a generic label. Status never relies on colour alone: text and icon always accompany colour.

## 6. Detailed Flows

### 6.1 Waiting for verification

1. Worker arrives on Verification status after Submit.
2. The screen shows the overall label (Sent, then Checking) and a list of documents, each with its own status chip.
3. The worker may leave the screen; the status stays prominent on app start until approval.
4. The backend updates status as reviewers work.
5. A push notification arrives when the status changes.
6. Worker taps the notification → Verification status opens with the new status.

### 6.2 Approval

1. The status becomes Approved and the label shows Verified.
2. The app refreshes the profile and unlocks job opportunities in the Jobs tab.
3. Worker continues to the Main shell.

### 6.3 Rejection and resubmission

1. The overall label shows Needs action; the affected document shows Needs action.
2. Worker taps the document.
3. Resubmit document screen shows the reviewer's remark in plain words and a framing guide.
4. Worker taps Take photo (or Choose from gallery); permission is requested if not already given.
5. Preview → Use this photo or Retake.
6. Image is compressed and added to the upload queue.
7. Status changes: Uploading → Received → Under review.
8. The overall label returns to Checking.
9. Reviewer decides again: Verified, or Needs action once more.

### 6.4 Recheck due

1. A previously verified item reaches its recheck date.
2. The label shows Check again with a push notification.
3. Worker follows the same steps as 6.3.

### 6.5 Account restriction

1. If the worker is suspended or blacklisted, the app signs them out or restricts access.
2. A clear message is shown with the next step (contact support).

## 7. Error and Alternate Paths

| Situation | What the worker sees | What happens |
|-----------|----------------------|--------------|
| No network | Last loaded status with a "last updated" indicator | Refresh when online |
| Status fetch fails | One sentence and Retry | Retry |
| Upload fails during resubmission | Plain message; tile shows retry | Queue retries with backoff |
| Network lost mid-upload | Tile shows paused | Resumes when network returns |
| Camera permission denied | Short explanation and settings path | Retry after enabling |
| Unknown backend status | Generic label | App does not crash |

## 8. Privacy Rules

- Identity documents are never displayed back in full beyond the capture preview.
- Routine screens show masked identifiers only.
- Local copies of KYC images are deleted after a successful upload and at logout.
- Documents are uploaded over HTTPS to restricted storage, never to a public or shared location.

## 9. State

- **State held (Riverpod):** per-check status, reviewer remarks and resubmission state.
- **Lifetime:** the feature.
- **Refresh:** on screen open, on pull-to-refresh and after a push notification.

## 10. Exit Points

- Main shell, once Verified.
- Back to the Profile tab.
- Login, if the account is restricted.

## 11. Open Items

- Data retention rules for documents.
- Verification partner dependency: the backend supports a manual status workflow as fallback; the app only displays the resulting status.
