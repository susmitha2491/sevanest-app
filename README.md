# SevaNest Worker Mobile Application

The production mobile application for workers on the **SevaNest** platform, built with Flutter and Dart.

---

## 1. Project Purpose

SevaNest Worker App connects domestic workers and service professionals to jobs, onboarding verification, interview scheduling, work tracking, attendance, earnings, and support. 

Key product modules include:
- **Authentication**: Phone number OTP login, session handling, token refresh.
- **Onboarding & Work Profile**: Multi-step wizard (identity, KYC documents, address, emergency contact, past experience, roles, work preferences, and verification status tracking).
- **Core Operations**: Jobs marketplace, interviews, active work management, attendance check-in/out, earnings tracking, ratings, and worker support.

---

## 2. Prerequisites & Setup

### Prerequisites
- **Flutter SDK**: 3.12+ (Dart 3.12+)
- **Android Studio / Xcode** for mobile platform builds and simulators/emulators
- **Backend API**: [https://sevanest-backend.onrender.com](https://sevanest-backend.onrender.com)

### Installation & Dependency Resolution
```bash
# Fetch dependencies
flutter pub get
```

### Running the Application
```bash
# Run on connected device or emulator (default environment)
flutter run

# Run with custom backend API URL via Dart define
flutter run --dart-define=API_BASE_URL=https://sevanest-backend.onrender.com
```

---

## 3. Folder Structure & Responsibilities

The codebase follows a feature-first, Clean Architecture approach separating data, domain, and presentation:

```
sevanest_worker_app/
├── android/                   # Native Android host configuration
├── ios/                       # Native iOS host configuration
├── assets/                    # Static runtime assets
│   ├── images/                # Product images and illustrations
│   ├── icons/                 # Custom SVG / vector / raster icons
│   ├── fonts/                 # Typography assets
│   └── animations/            # Lottie or custom animation definitions
├── lib/
│   ├── main.dart              # Framework initialization & app runner
│   ├── app/                   # Root application configuration & routing
│   │   ├── app.dart           # MaterialApp root setup & theme
│   │   ├── router.dart        # Route generator and route interceptors
│   │   └── route_names.dart   # Centralized route name constants
│   ├── core/                  # Shared framework infrastructure
│   │   ├── config/            # App configuration (AppConfig, environment vars)
│   │   ├── constants/         # Cross-feature constants (layout, keys)
│   │   ├── errors/            # Failure and exception contracts (Failure, ServerFailure)
│   │   ├── network/           # HTTP clients, interceptors, base API handlers
│   │   ├── security/          # Secure token storage abstractions & crypto utils
│   │   ├── storage/           # Local caching & preferences
│   │   └── utils/             # Cross-cutting utility helpers
│   ├── shared/                # Cross-feature domain-agnostic UI and primitives
│   │   ├── models/            # Shared data transfer objects
│   │   ├── widgets/           # Reusable UI widgets (buttons, text inputs, headers)
│   │   └── utils/             # Common formatting & validation helpers
│   └── features/              # Autonomous feature modules
│       ├── auth/              # Phone OTP login, token lifecycle & session
│       ├── onboarding/        # Identity, KYC, address, step wizard
│       ├── work_profile/      # Roles, experience, timings, preferences
│       ├── verification/      # Worker KYC verification status tracking
│       ├── home/              # Main dashboard and shell
│       ├── jobs/              # Job listings, match recommendations
│       ├── interviews/        # Interview invites & scheduling
│       ├── active_work/       # Ongoing assignments & tasks
│       ├── attendance/        # Daily check-in / check-out
│       ├── earnings/          # Payouts, payment history, earnings breakdown
│       ├── ratings/           # Customer feedback and worker ratings
│       ├── notifications/     # In-app alerts and notifications
│       └── support/           # Helpdesk, FAQ, dispute resolution
├── test/
│   ├── unit/                  # Unit tests (business logic, use cases, mappers)
│   ├── widget/                # Widget tests (screens, components, interactions)
│   └── integration/           # End-to-end integration flows
├── modulewise-workflows/      # PRD and module specification flow documents
├── uiux/                      # UI/UX reference design project & Figma specifications
├── pubspec.yaml               # Project dependencies and asset manifests
├── analysis_options.yaml      # Static analysis and lint configurations
├── .gitignore                 # Version control exclusions
└── README.md                  # Project overview and developer guide
```

---

## 4. Feature-Module Boundaries

Each feature is organized internally into three layers:
1. **Data Layer (`data/`)**:
   - `models/`: JSON serialization, entity mappers, request/response DTOs.
   - `repositories/`: Concrete implementations of domain repository interfaces.
   - `services/`: Remote data sources (API requests) and local data sources (cache).
2. **Domain Layer (`domain/`)**:
   - `entities/`: Pure Dart business entities, free of framework dependencies.
   - `repositories/`: Abstract repository contracts.
   - `usecases/`: Single-responsibility business actions.
3. **Presentation Layer (`presentation/`)**:
   - `screens/`: Scaffolded views and pages.
   - `widgets/`: Feature-scoped reusable UI elements.
   - `state/`: State management controllers / notifiers.

### Module Separation Highlights:
- **Authentication (`features/auth`)**: Owns OTP login, token renewal, session initialization.
- **Onboarding (`features/onboarding`)**: Owns the onboarding wizard, draft progress, KYC document uploads, emergency contact.
- **Work Profile (`features/work_profile`)**: Owns role selection, years of experience, shift preferences, expected salary, and languages.

---

## 5. Environment Configuration

Sensitive credentials, API secrets, and tokens **must never be committed to source code**.

Environment configuration is managed via `lib/core/config/app_config.dart` using compile-time Dart defines:
```dart
static const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://sevanest-backend.onrender.com',
);
```

To run or build with a custom environment:
```bash
flutter run --dart-define=API_BASE_URL=https://staging-api.example.com
```

Session tokens and refresh tokens are handled securely using `TokenStorage` abstractions under `lib/core/security/`.

---

## 6. Testing & Static Analysis

### Code Formatting
```bash
dart format .
```

### Static Analysis
```bash
flutter analyze
```

### Running Tests
```bash
# Run all tests
flutter test

# Run specific test suites
flutter test test/widget/
flutter test test/unit/
```
