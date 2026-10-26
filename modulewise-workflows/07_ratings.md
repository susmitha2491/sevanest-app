# Worker App | Module 7: Ratings

SevaNest Worker App, Version 1 | Flow document for the Ratings module. Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** show the worker the ratings they have received, so they can see how their work is perceived.
- **Feature folder:** `features/ratings` (ratings received).
- **Location in the app:** My Work tab → Ratings received.
- **Backend area:** Booking, with rating data from the backend (see the backend document for the exact service).
- **Nature:** read-only for the worker. Ratings are given by customers and are tied to completed or eligible engagements.

## 2. Screens

| Screen | Purpose | Primary action |
|--------|---------|----------------|
| Ratings received | Overall rating summary and the list of ratings | Open a rating (if detail is available) |

## 3. Entry Points

- My Work tab → Ratings received.
- Push notification when a new rating is received (if enabled by the backend).
- Job finished screen in the Work module (Module 6).

## 4. Flow at a Glance

My Work tab → Ratings received → view overall rating → scroll the list → open one rating for detail → back to My Work.

## 5. Detailed Flow

### 5.1 Opening Ratings received

1. Worker taps My Work and then Ratings received.
2. A state holder loads the data; a loading view appears first.
3. The screen shows an overall rating at the top, in large text with a label such as "Your rating".
4. Below it, the ratings list appears, newest first, one card per rating (stars or score, short remark if the policy allows, job or date reference).
5. The list loads in pages as the worker scrolls.
6. A "last updated" indicator shows when the data was loaded.

### 5.2 Viewing one rating

1. Worker taps a rating card.
2. A detail view shows the score, the short remark, the date and the related job reference.
3. Customer personal details are not shown; the privacy policy applies.
4. Worker taps Back to return to the list.

### 5.3 Receiving a new rating

1. A customer rates a completed engagement.
2. The backend updates the worker's ratings and sends a notification, if enabled.
3. Worker taps the notification → Ratings received opens (deep link) → the new rating appears at the top after refresh.

## 6. Screen States

Every async screen has four states:

| State | What the worker sees |
|-------|----------------------|
| Loading | Simple loading view |
| Data | Overall rating and list |
| Empty | A friendly message such as "No ratings yet" with a short explanation that ratings appear after finished jobs |
| Error | One short sentence and a Retry button |

## 7. Error and Alternate Paths

| Situation | What the worker sees | What happens |
|-----------|----------------------|--------------|
| No ratings yet | Empty view | Worker can go back or to Jobs |
| No network | Last loaded ratings with a "last updated" indicator | Refresh when online |
| First load fails and nothing is cached | Error view with Retry | Retry |
| Unauthorized | "Please log in again." | Login |
| Deep link to a rating that no longer exists | Short message | Opens Ratings received |

## 8. State

- **State held:** ratings list, overall rating and loading status.
- **Lifetime:** the feature.
- **Source of truth:** the server. The worker cannot edit, delete or dispute a rating inside this module; a concern is raised through Support (Module 8).

## 9. Exit Points

- Back to My Work.
- Support tab, to raise a concern about a rating or job.
- Jobs tab, for new opportunities.

## 10. Open Items

- Exact fields shown for each rating (remark text, job reference), as approved by the business and the privacy policy.
- Whether a notification is sent for each new rating.
