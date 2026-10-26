# Worker App | Module 9: Notifications

SevaNest Worker App, Version 1 | Flow document for the Notifications module. Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** receive push notifications about verification, jobs, schedules, attendance and support, and open the right screen when the worker taps one.
- **Feature folder:** `features/notifications` (push handling, inbox, deep links).
- **Technology:** Firebase Cloud Messaging (FCM), as specified by the PRD.
- **Backend area:** Notification service. Message language follows the language choice sent by the app.
- **Not included:** SMS and WhatsApp messages are handled by the backend and are not part of the app. The worker app has no in-app chat in V1.

## 2. Screens

| Screen | Purpose | Primary action |
|--------|---------|----------------|
| Notification inbox | List of past notifications with unread count | Open a notification |
| Target screens (deep links) | Jobs, My Work, Support, Verification status | Depends on target |

## 3. Entry Points

- Push notification tapped from the device (foreground, background or cold start).
- Notification inbox opened from the app.
- Login, when the FCM token is registered.

## 4. Flow at a Glance

Login → register FCM token → backend sends push → app receives (foreground, background or cold start) → worker taps → router reads route and identifier → target screen opens.

## 5. Detailed Flows

### 5.1 Token registration

1. Worker logs in successfully (Module 1).
2. The app asks for notification permission if the platform requires it, with a short explanation.
3. The app gets the FCM token and sends it to the backend, tied to the worker's session.
4. When the token changes, the app sends the new token.
5. On logout, the token is unregistered so the worker does not receive notifications for that session.

### 5.2 Receiving a notification

| App state | What happens |
|-----------|--------------|
| Foreground | A short in-app banner is shown, the unread count updates and the inbox gains the item |
| Background | The system shows a notification; tapping it opens the app and the router handles the route |
| Cold start (app closed) | Tapping opens the app; startup completes, then the route is processed |

### 5.3 Deep links

Every push carries a route and an identifier. The app opens the matching screen.

| Notification type | Opens |
|-------------------|-------|
| New job opportunity | Jobs → Requirement summary |
| Interview / trial schedule or change | Jobs or My Work → Schedule |
| Job confirmation and start date | My Work → Job confirmation |
| Attendance or job status update | My Work → Current job |
| Verification result or recheck | Verification status |
| Support request update | Support → Request status |
| New rating | Ratings received |

If the worker is not logged in, the app goes to Login first and then to the target screen. If onboarding is incomplete, the router sends the worker to the next unfinished step and does not open the target.

### 5.4 Notification inbox

1. Worker opens the inbox (for example from a bell icon in the app header).
2. A state holder loads the list; loading, empty and error states are handled.
3. Each item shows a short title, a plain message, the time and an unread marker.
4. Tapping an item marks it as read and opens its deep link.
5. The unread count updates.

## 6. Error and Alternate Paths

| Situation | What the worker sees | What happens |
|-----------|----------------------|--------------|
| Notification permission denied | App keeps working | Inbox shows items after refresh; a gentle prompt can explain how to enable |
| Token registration fails | Nothing shown to the worker | Retried on next launch or token refresh |
| Deep-link target no longer exists | Short message | Opens the matching tab |
| Not logged in | Login first | Then the target screen |
| Worker suspended or blacklisted | Clear message | Signed out or restricted |
| Inbox cannot load | Last loaded list with indicator, or error view with Retry | Retry |
| Empty inbox | Friendly empty view | None |

## 7. State

- **State held (Riverpod):** unread count and inbox list.
- **Lifetime:** the app.
- **Logging:** no personal data in notification logs, crash reports or analytics.

## 8. Exit Points

- Jobs, My Work, Support, Ratings or Verification status, depending on the notification.
- Login, when a session is required.

## 9. Open Items

- Final notification list and message texts, to be agreed with the business.
- Notification language for the V1 languages approved by the business.
