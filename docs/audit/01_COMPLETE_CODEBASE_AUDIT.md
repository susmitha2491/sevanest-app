# Complete Codebase Audit: Architecture, Structure & Quality

**Document ID**: `DOC-AUDIT-01`  
**Application**: SevaNest Worker Mobile App  
**Package Name**: `sevanest_worker_app`  
**Flutter SDK**: 3.50.0 • Channel stable  
**Dart SDK**: 3.14.0 (Language target: `^3.12.2`)  
**Audit Scope**: Entire application architecture, packages, platform layers, and quality metrics  

---

## 1. Project Folder Structure

The project follows a feature-driven, layered architecture inside `lib/`:

```
lib/
├── app/                              # Global application layer
│   ├── app.dart                      # SevaNestWorkerApp root widget & theme
│   ├── onboarding_flow.dart          # Dynamic step resumption resolution
│   ├── route_names.dart              # Static route string constants
│   ├── router.dart                   # Centralized onGenerateRoute dispatcher
│   └── verification_route_guard.dart # Fail-closed access guard for unverified accounts
├── core/                             # Core cross-cutting infrastructure
│   ├── config/                       # AppConfig (Base URL, timeouts, debug flags)
│   ├── constants/                    # AppColors (Figma palette) & AppConstants
│   ├── errors/                       # Typed Failure hierarchy (Server, Network, etc.)
│   ├── network/                      # ApiClient with token injection & retry logic
│   ├── security/                     # SecureTokenStorage (FlutterSecureStorage)
│   ├── services/                     # FcmService (Firebase Cloud Messaging)
│   ├── storage/                      # SharedPreferencesDraftStorage
│   ├── theme/                        # AppTheme (Material 3 with Inter & Source Serif)
│   └── utils/                        # ChargeBasis, DisplayFormatters, Diagnostics
├── features/                         # 14 Domain feature modules
│   ├── active_work/                  # Confirmed bookings, job execution, schedules
│   ├── attendance/                   # Geofenced check-in/out, shift timers, maps
│   ├── auth/                         # Splash, login, register, OTP verification
│   ├── earnings/                     # Wallet, transactions, bank accounts, withdrawals
│   ├── home/                         # WorkerHomeScreen (dock) & ProfileTabScreen
│   ├── interviews/                   # Household interview requests, schedule, details
│   ├── jobs/                         # Matching opportunities, job summary, decision
│   ├── notifications/                # In-app inbox, diagnostic tester, token registration
│   ├── onboarding/                   # 6-step wizard & 9 standalone onboarding screens
│   ├── profile/                      # DPDP account deletion, sessions, doc status
│   ├── ratings/                      # Customer feedback, performance ratings
│   ├── safety/                       # Incident reporting, customer blocking
│   ├── support/                      # Help categories, ticketing, ticket chat
│   ├── verification/                 # Verification status screen & document resubmission
│   └── work_profile/                 # Post-verification editable worker profile
├── shared/                           # Shared UI components
│   └── widgets/                      # ResponsiveLayout, SnUi, FigmaComponents
├── firebase_options.dart             # Firebase initialization configuration
└── main.dart                         # Application entrypoint
```

---

## 2. Dependency & Package Analysis

### Runtime Dependencies (`pubspec.yaml`)

| Package | Version | Purpose | Audit Notes |
|---|---|---|---|
| `flutter` | SDK | Framework UI foundation | Flutter 3.50.0 stable baseline |
| `cupertino_icons` | `^1.0.8` | iOS iconography | Standard |
| `http` | `^1.6.0` | HTTP network client | Used in `ApiClient` for REST APIs |
| `flutter_riverpod` | `^3.4.3` | State management & DI | Modern Riverpod 3 with Notifier providers |
| `flutter_secure_storage` | `^11.2.0` | Encrypted credential store | Stores JWT access & refresh tokens securely |
| `shared_preferences` | `^2.5.6` | Key-value local storage | Stores unverified onboarding drafts & first-launch flag |
| `image_picker` | `^1.2.4` | Camera & gallery selection | Used for profile photo & KYC camera capture |
| `file_picker` | `13.3.3` | Document picking | Used for PDF Aadhaar & work reference selection |
| `firebase_core` | `^4.15.0` | Firebase base SDK | Push notifications foundation |
| `firebase_messaging` | `^16.7.0` | Push notifications | Handles background & foreground FCM messages |
| `flutter_local_notifications` | `^22.3.3` | System notification alerts | Displays heads-up notification toasts in foreground |
| `url_launcher` | `^6.3.3` | System intent launcher | Launches map directions & external links |

### Dev Dependencies

| Package | Version | Purpose |
|---|---|---|
| `flutter_test` | SDK | Unit & widget testing framework |
| `flutter_lints` | `^6.0.0` | Official Flutter lint rules |
| `test` | `^1.32.0` | Dart core test runner |

### Dependency Assessment
- No duplicate HTTP clients (Dio or raw sockets are not present; `http` is the single client).
- Security packages (`flutter_secure_storage`) are up to date and correctly isolate sensitive tokens from general preferences.
- Asset declarations in `pubspec.yaml` cleanly expose SVG icons, fonts, and images.

---

## 3. Architecture & State Management Implementation

### A. State Management (Riverpod)
The application standardizes on `flutter_riverpod`:
- **Pattern**: `StateNotifier` and `Notifier` / `AsyncNotifier` equivalents managing immutable state classes (`AuthState`, `OnboardingState`, `WorkBookingState`, `AttendanceState`, `EarningsState`, `JobsState`, `SupportState`).
- **Dependency Injection**: Services and repositories are wired through `Provider<T>` (e.g. `apiClientProvider`, `authRepositoryProvider`, `onboardingRepositoryProvider`).
- **Reactive UI**: Screens use `ConsumerStatefulWidget` or `ConsumerWidget` with `ref.watch()` for UI rebuilds and `ref.read()` for event callbacks.

### B. Networking Layer (`ApiClient`)
- **Single Instance**: Provided via `apiClientProvider`, injected with `SecureTokenStorage`.
- **Timeouts**: 30-second connect timeout, 30-second receive timeout, 60-second file upload timeout.
- **Token Injection**: Automatically attaches `Authorization: Bearer <accessToken>` when `requiresAuth == true`.
- **Token Refresh Queue**: `_attemptTokenRefresh()` joins active in-flight refresh requests via `_refreshFuture` to avoid race conditions when multiple parallel requests encounter 401s.
- **Data Redaction**: `_sanitizeBody()` strips `accessToken`, `refreshToken`, `password`, `otp`, and `secret` before writing to debug logs.

### C. Navigation & Route Guarding
- **Centralized Routing**: `AppRouter.onGenerateRoute` in `lib/app/router.dart` controls screen instantiation.
- **Fail-Closed Guard**: `VerificationRouteGuard` wraps authenticated features (`RouteNames.home`, `RouteNames.jobs`, `RouteNames.activeWork`, `RouteNames.attendance`, `RouteNames.wallet`, `RouteNames.interviews`, `RouteNames.profile`). Unless `applicationStatus == 'ACTIVE'`, access to work modules is intercepted and redirected to `VerificationStatusScreen`.

---

## 4. Platform Configurations

### Android Configuration (`android/`)
- **Gradle Version**: 9.3.1 (via `gradle-wrapper.properties`).
- **Android Gradle Plugin (AGP)**: 9.1.1.
- **Kotlin Version**: 2.3.20.
- **Java Target**: Java 17 (`JavaVersion.VERSION_17`, `jvmTarget = JVM_17`).
- **Desugaring**: Core library desugaring enabled with `com.android.tools:desugar_jdk_libs:2.1.4`.
- **Namespace & AppId**: `com.sevanest.worker.sevanest_worker_app`.
- **Permissions**: `INTERNET`, `POST_NOTIFICATIONS`.
- **Google Services**: Plugin `4.4.2` applied with valid `android/app/google-services.json` (Project ID: `sevanest-ab168`).

### iOS Configuration (`ios/`)
- **Bundle ID**: `com.sevanest.worker.sevanestWorkerApp`.
- **Permissions in `Info.plist`**: `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSLocationWhenInUseUsageDescription`.
- **Missing Items**:
  - `GoogleService-Info.plist` is absent from `ios/Runner`.
  - Placeholder `appId: '1:669725240903:ios:pending_googleservice_info_plist'` in `firebase_options.dart`.
  - `LSApplicationQueriesSchemes` lacks `tel` and `mailto`.

---

## 5. Code Quality & Static Analysis

1. **Static Analysis Results**:
   - `flutter analyze` completed in 78.8s with **0 compilation errors**, **0 warnings**, and **91 informational messages**.
   - All 91 messages originate from the Flutter 3.50 framework deprecating `package:flutter/material.dart` and `package:flutter/cupertino.dart` in favor of experimental preview packages (`package:material_ui/`).
2. **Markers & Code Smells**:
   - Zero `TODO` or `FIXME` comments exist in `lib/`.
   - Zero hardcoded passwords or API secrets in application logic.
   - One inline controller instantiation without disposal at `step5_roles_languages_screen.dart:470`.
   - One dead code validation block at `work_profile_screen.dart:670`.
3. **Asset Consistency**:
   - High-resolution SVG assets and custom Inter / Source Serif fonts are bundled and correctly declared in `pubspec.yaml`.

