# Worker App | Module 1: Auth

SevaNest Worker App, Version 1 | Flow document for the Auth module. Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** let a worker register or log in with a mobile number and OTP, and keep a secure token-based session.
- **Feature folder:** `features/auth` (OTP login, session).
- **Backend area:** Authentication, through the Mobile API Gateway over HTTPS.
- **Result of the module:** a valid session, and a decision on where the worker goes next (Login, Onboarding or Main shell).

## 2. Screens

| Screen | Purpose | Primary action |
|--------|---------|----------------|
| Splash | Checks for a stored session while the app loads | None (automatic) |
| Language selection (Proposed) | Worker picks a display language at first launch | Continue |
| Login | Worker enters mobile number | Send OTP |
| OTP entry | Worker enters the code received by SMS | Verify |

## 3. Entry Points

- First app launch after install.
- Any later app launch (Splash decides where to go).
- Session expiry or failed token refresh.
- Forced sign-out of a suspended or blacklisted worker.
- Logout from the Profile tab.

## 4. Flow at a Glance

Splash → session valid? → **No:** Language (first launch only, Proposed) → Login → OTP entry → session created → onboarding complete? → **No:** next unfinished onboarding step / **Yes:** Main shell.

Splash → session valid? → **Yes:** onboarding complete? → **No:** next unfinished step / **Yes:** Main shell.

## 5. Detailed Flows

### 5.1 First launch (new worker)

| Step | Screen | What happens | Next |
|------|--------|--------------|------|
| 1 | Splash | App starts and looks in secure storage for a session token. None is found. | Language |
| 2 | Language selection (Proposed) | Business-approved V1 languages are listed. Worker taps one. Choice is stored locally and later sent to the backend for notification language. | Login |
| 3 | Login | Worker types a mobile number. Local validation checks the format. Worker taps the large Send OTP button. | OTP entry |
| 4 | OTP entry | Backend sends an SMS OTP. A resend timer starts. Worker enters the code (automatic reading is optional, Proposed). | Verify |
| 5 | Verify | App sends the code to the backend. On success, the backend returns the session tokens. | Session created |
| 6 | Session created | Tokens are saved in secure storage. The router checks onboarding progress. | Onboarding or Main shell |

A brand-new worker has no onboarding progress, so the router sends them to the first onboarding step (Module 2).

### 5.2 Returning worker with a valid session

1. Splash checks secure storage and finds a token.
2. The auth interceptor attaches the token on the first API call; if it has expired, it is refreshed silently.
3. Router checks onboarding status:
   - Incomplete → next unfinished onboarding step.
   - Complete → Main shell (Verification status is shown prominently until approval).

### 5.3 Returning worker, session no longer valid

1. Splash finds a token, but refresh fails or the token is revoked.
2. Stored tokens are cleared.
3. Worker is sent to Login, then OTP entry, and the flow continues as in 5.1 from step 3.

### 5.4 Session expiry during use

1. Any API call returns Unauthorized.
2. The interceptor tries one token refresh.
3. Refresh succeeds → the original call is repeated; the worker notices nothing.
4. Refresh fails → a short message ("Please log in again") and the worker goes to Login. Unsaved onboarding drafts stay on the device.

### 5.5 Logout

1. Worker opens Profile and taps Logout.
2. A confirmation dialog appears.
3. On confirm: session tokens are removed from secure storage, temporary KYC image files are deleted, and the notification token is unregistered.
4. Worker lands on Login.

### 5.6 Restricted account

1. The backend reports the account as suspended or blacklisted (on login or on any call).
2. The worker is signed out or restricted.
3. A clear, plain message is shown with the next step (contact support).

## 6. Error and Alternate Paths

| Situation | What the worker sees | Where they go |
|-----------|----------------------|---------------|
| Invalid mobile number format | Short message under the field | Stay on Login |
| Wrong OTP | "Code is wrong. Try again." | Stay on OTP entry |
| Too many wrong attempts | Backend rate-limit message shown as received | Wait, then retry |
| Resend tapped too early | Resend button disabled with the timer visible | Stay on OTP entry |
| OTP expired | "Code expired. Send a new one." | Resend, then OTP entry |
| No network | "No internet. Try again." with a Retry button | Stay on current screen |
| Server error | One short sentence and a Retry button | Stay on current screen |
| App closed during OTP entry | Nothing saved except language choice | Splash → Login |

## 7. State and Storage

| Data | Where kept | Lifetime |
|------|------------|----------|
| Session tokens | Secure storage | Until logout or expiry |
| Authentication status, user identity, language | Session state holder (Riverpod, global) | App lifetime |
| Language choice | Local storage | Until changed |
| OTP code | Never stored | Entered once |

No personal data is written to logs, crash reports or analytics.

## 8. API Behaviour

- Every call goes through the same pipeline: auth interceptor, correlation ID, retry with backoff for safe requests, PII-free logging.
- Failures are mapped to domain errors: Network, Unauthorized, Validation, Not found, Conflict, Server, Unknown.
- OTP sending is done by the backend; the app only respects timers and attempt limits.

## 9. Exit Points

- To Onboarding (next unfinished step).
- To Main shell.
- To Login (logout, expiry, restriction).

## 10. Open Items

- Automatic OTP reading is optional (Proposed).
- The V1 language list must be approved by the business.
- Certificate pinning evaluation is open (Proposed).
