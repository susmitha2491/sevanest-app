# Complete Codebase Audit

## Technology Stack

- **Framework**: Flutter 3.x with Dart 3.x
- **State Management**: Riverpod ^3.4.3 (Notifiers + Provider pattern)
- **HTTP & Network**: http ^1.6.0 with ApiClient featuring retry logic and token refresh
- **Local Storage**: flutter_secure_storage ^11.2.0 (for tokens), shared_previa ^2.5.6 (for draft data)
- **Image Picking**: image_picker ^1.2.4
- **Firebase**: core ^4.15.0, messaging ^16.7.0, flutter_local_notifications ^22.3.3
- **URL Launch**: url_launcher ^6.3.3
- **Fonts**: Inter (500-800 weights), Source Serif 4 (600-700 weights, italic variants)

## Project Architecture

**MVVM (Model-View-ViewModel) with Riverpod** - Feature-based directory organization where each feature has three layers:

- **Data**: Models + Repository implementations
- **Domain**: Abstract repository interfaces  
- **Presentation**: Riverpod Notifiers + UI screens

**Core Infrastructure** (`lib/core/`):
- `config/` - AppConfig (API base URL, timeouts, demo OTP flag), core providers
- `errors/` - Sealed Failure classes (ServerFailure, NetworkFailure, UnauthorizedFailure, ValidationFailure, NotFoundFailure, AccountRestrictedFailure)
- `constants/` - App colors, app title
- `network/api_client.dart` - Full-featured HTTP client with retry logic, token refresh (401→refresh), upload support, error mapping
- `security/token_storage.dart` - TokenStorage interface + SecureTokenStorage using flutter_secure_storage
- `utils/` - ChargeBasis enum with parsing/formatting, display formatters, document upload diagnostics, responsive layout utils

**Authentication Flow**: Splash → Login → OTP Verification → Authenticated → Home
- Splash screen as entry point
- Login screen with mobile number input
- OTP verification screen
- Authenticated state with session management

**Feature Modules** (15 features):
1. `auth/` - Authentication, session management, OTP, logout, device token, account deletion
2. `onboarding/` - 7-step wizard with KYC document upload, profile completion
3. `work_profile/` - Work profile management, charge basis, engagement preferences
4. `earnings/` - Wallet, transactions, payouts, withdrawals, bank accounts
5. `home/` - Dashboard with tabbed interface (Jobs / My Work / Support / Profile)
6. `active_work/` - Active bookings, attendance tracking
7. `interviews/` - Interview requests and scheduling
8. `jobs/` - Job opportunities, booking decisions
9. `verification/` - Verification status, document resubmission
10. `notifications/` - Inbox, diagnostics, push notifications
11. `support/` - Support tickets, categories, form validation
12. `ratings/` - Ratings received, review details
13. `safety/` - Blocked users, incident reporting
14. `profile/` - Profile management, account deletion

## Major Modules Responsibility Summary

| Module | Responsibility |
|--------|----------------|
| `auth` | Login, OTP verification, session restore, logout, device token management, account deletion |
| `onboarding` | Multi-step worker registration with KYC documents, profile completion, verification pipeline |
| `work_profile` | Service roles, engagement preferences, charge basis, area/category selection |
| `earnings` | Wallet balance, transaction history, payout management, bank account storage |
| `home` | Primary dashboard with quick access to jobs, work, support, profile |
| `active_work` | Active booking attendance, check-in/check-out, shift timing |
| `interviews` | Interview scheduling, trial coordination |
| `jobs` | Job opportunity matching, accept/decline flow, booking decisions |
| `verification` | 6-point credential vetting, document status, resubmission workflow |
| `notifications` | Push notifications, inbox, unread count, device token sync |
| `support` | Support ticket submission, category selection, ticket detail view |
| `ratings` | Client ratings and feedback, review details |
| `safety` | Blocked customer management, incident reporting |
| `profile` | Worker profile display, verification status, account actions |

## Overall Implementation Status

The application is **largely functional** with a complete onboarding flow, authentication system, and primary navigation. However, several critical issues exist:

- Multiple non-functional SOS/emergency buttons that show dialogs/snackbars without actual action
- Dead code and unreachable validation
- Unnecessary API calls in certain code paths
- Inconsistent navigation and routing patterns
- Missing error states and empty states in several screens
- API integration inconsistencies and undefined backend contract behaviors