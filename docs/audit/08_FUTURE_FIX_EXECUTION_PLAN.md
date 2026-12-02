# Future Fix Execution Plan & Remediation Roadmap

**Document ID**: `DOC-AUDIT-08`  
**Application**: SevaNest Worker Mobile App  
**Status**: PLANNING ONLY — NO CODE MODIFIED DURING AUDIT  
**Goal**: Provide a prioritized, dependency-ordered blueprint for future remediation batches  

---

## 1. Remediation Strategy Overview

To maximize engineering efficiency, prevent regressions, and avoid repeatedly scanning the same files, all 21 identified issues are organized into **5 logical execution batches**:

```
┌────────────────────────────────────────────────────────────┐
│                    IMPLEMENTATION ROADMAP                  │
├─────────┬──────────────────────────────────────────────────┤
│ Batch 1 │ Immediate Safety & Critical Flow Blockers        │
│         │ (MOB-CRIT-001, MOB-CRIT-002, MOB-CRIT-003,       │
│         │  MOB-CRIT-004)                                   │
├─────────┼──────────────────────────────────────────────────┤
│ Batch 2 │ High-Priority Defects & Platform Configuration   │
│         │ (MOB-HIGH-001, MOB-HIGH-002, MOB-HIGH-003,       │
│         │  MOB-HIGH-006)                                   │
├─────────┼──────────────────────────────────────────────────┤
│ Batch 3 │ Architecture Consolidation & Safety Defaults     │
│         │ (MOB-HIGH-005, MOB-HIGH-004, MOB-MED-004,        │
│         │  MOB-MED-006, MOB-MED-007)                       │
├─────────┼──────────────────────────────────────────────────┤
│ Batch 4 │ Routing Consolidation & Dead Code Cleanup        │
│         │ (MOB-MED-001, MOB-MED-002, MOB-MED-003,         │
│         │  MOB-MED-005, MOB-LOW-004)                       │
├─────────┼──────────────────────────────────────────────────┤
│ Batch 5 │ Platform Maintenance & iOS Build Readiness       │
│         │ (MOB-LOW-001, MOB-LOW-002, MOB-LOW-003)          │
└─────────┴──────────────────────────────────────────────────┘
```

---

## 2. Detailed Batch Specifications

### Batch 1: Immediate Safety & Critical Flow Blockers
*Focus: Resolve critical submission/attendance blockers and address emergency actions pending business/backend clarification.*

| Issue ID | Description | Severity | Complexity | Affected Files |
|---|---|---|---|---|
| **MOB-CRIT-001** | Profile SOS button only shows SnackBar; trigger emergency action *(conditional on business clarification)* | Critical | Small | `lib/features/home/presentation/screens/profile_tab_screen.dart` |
| **MOB-CRIT-002** | Attendance SOS dialog has no calling action; add emergency trigger *(conditional on business clarification)* | Critical | Small | `lib/features/attendance/presentation/screens/attendance_status_screen.dart` |
| **MOB-CRIT-003** | Check-in button forces status `PRESENT`; adapt button for `ABSENT` / `ON_LEAVE` notice submission | Critical | Medium | `lib/features/attendance/presentation/screens/attendance_status_screen.dart` |
| **MOB-CRIT-004** | Language selection hardcoded to `['en']`; map user draft languages to submission payload | Critical | Small | `lib/features/onboarding/presentation/state/onboarding_state.dart` |

> [!IMPORTANT]
> **Emergency SOS Prerequisite & Business Clarification**:
> Implementation of MOB-CRIT-001 and MOB-CRIT-002 is strictly conditional on business/backend clarification:
> 1. Calling `112` is appropriate for personal physical danger (police/ambulance), but 112 is NOT the SevaNest corporate helpline.
> 2. Directing calls to an internal 24x7 helpline requires business confirmation of the verified phone number.
> 3. In-app distress events require backend confirmation of an SOS logging endpoint (e.g. `POST /api/v1/workers/me/safety/sos`).
> No internal phone numbers or contracts may be assumed without written specification.

- **Dependencies**: Business/backend confirmation for SOS trigger behaviors.
- **Verification Strategy**:
  - Unit test verifying multi-language payload in `submitProfileForVerification` retains regional languages.
  - Widget test selecting `ON_LEAVE`, entering notes, and verifying `saveAttendance(status: 'ON_LEAVE')` is invoked without check-in geofence.
  - Widget test verifying SOS actions trigger verified dialer intent or dispatch event once confirmed by business.

---

### Batch 2: High-Priority Defects & Platform Configuration
*Focus: Resolve visual regressions, data wiping in roles, checkout status accuracy, and iOS Firebase configuration.*

| Issue ID | Description | Severity | Complexity | Affected Files |
|---|---|---|---|---|
| **MOB-HIGH-001** | RenderFlex overflow in Step 4 Reference Screen on 320dp width & 1.5x/1.8x scale | High | Medium | `lib/features/onboarding/presentation/screens/step4_reference_screen.dart` |
| **MOB-HIGH-002** | "Other" service name deletes previously selected roles; combine role arrays | High | Small | `lib/features/onboarding/presentation/screens/step5_roles_languages_screen.dart` |
| **MOB-HIGH-003** | Checkout failure displays false success; show red error and retain checked-in state | High | Small | `lib/features/attendance/presentation/screens/attendance_status_screen.dart` |
| **MOB-HIGH-006** | Copy `GoogleService-Info.plist` to `ios/Runner/` and update `firebase_options.dart` | High | Small | `lib/firebase_options.dart`, `ios/Runner/GoogleService-Info.plist` |

- **Dependencies**: None.
- **Verification Strategy**:
  - Run `flutter test test/widget/responsive_ui_consistency_test.dart` to verify all 6 failing layout tests pass.
  - Widget test selecting "Cook" + "Other: Gardener" and verifying both exist in selected roles.
  - Widget test simulating check-out failure and confirming screen remains in checked-in state with error SnackBar.
  - Verify `GoogleService-Info.plist` presence and valid iOS appId in `firebase_options.dart`.

---

### Batch 3: Architecture Consolidation & Safety Defaults
*Focus: Correct safety default values, consolidate dual onboarding architecture, and harden form/state handling.*

| Issue ID | Description | Severity | Complexity | Affected Files |
|---|---|---|---|---|
| **MOB-HIGH-005** | Incident report checkbox defaults to `alsoBlock = true`; change default to `false` | Medium *(Reclassified)* | Small | `lib/features/safety/presentation/screens/safety_blocked_users_screen.dart` |
| **MOB-HIGH-004** | Dual onboarding architecture; unify `/onboarding` routing | Medium *(Tech Debt)* | Large | `lib/app/router.dart`, `lib/app/onboarding_flow.dart`, `lib/app/route_names.dart` |
| **MOB-MED-004** | Inline `TextEditingController` instantiation in build method; move to state | Medium | Small | `lib/features/onboarding/presentation/screens/step5_roles_languages_screen.dart` |
| **MOB-MED-006** | Profile photo format validation before requesting presigned URL | Medium | Small | `lib/features/onboarding/presentation/screens/step1_profile_photo_screen.dart`, `profile_photo_screen.dart` |
| **MOB-MED-007** | Shift timer drifts due to interval increment; calculate from `checkInTime` diff | Medium | Small | `lib/features/attendance/presentation/screens/attendance_status_screen.dart` |

- **Dependencies**: Batch 1 and Batch 2 completed.
- **Verification Strategy**:
  - Widget test verifying `SafetyBlockedUsersScreen` dialog checkbox starts unchecked.
  - Unit test verifying shift duration calculation against mock elapsed timestamps.
  - Test verifying unified onboarding flow routing across fresh login and resume states.

---

### Batch 4: Routing Consolidation & Dead Code Cleanup
*Focus: Resolve routing collisions, link orphaned screens, and align navigation.*

| Issue ID | Description | Severity | Complexity | Affected Files |
|---|---|---|---|---|
| **MOB-MED-001** | Route name collision on `/work-profile`; separate onboarding vs edit routes | Medium | Small | `lib/app/route_names.dart`, `lib/app/router.dart`, `lib/features/home/presentation/screens/profile_tab_screen.dart` |
| **MOB-MED-002** | Link orphaned `ActiveSessionsScreen` into Profile Security and review `EarningsReferenceScreen` | Medium | Medium | `lib/features/home/presentation/screens/profile_tab_screen.dart`, `lib/app/router.dart` |
| **MOB-MED-003** | Fix misleading "Call" button in job assistance banner to launch dialer | Medium | Small | `lib/features/jobs/presentation/screens/jobs_opportunity_list_screen.dart` |
| **MOB-MED-005** | Remove dead validation code `if (_experienceYears < 0)` | Medium | Small | `lib/features/work_profile/presentation/screens/work_profile_screen.dart` |
| **MOB-LOW-004** | Add edit action for Emergency Contact in Profile Tab | Low | Medium | `lib/features/home/presentation/screens/profile_tab_screen.dart` |

- **Dependencies**: Batches 1, 2, and 3 completed.
- **Verification Strategy**:
  - Regression test verifying all named route pushes across the application.
  - Verification that `ActiveSessionsScreen` can be opened and sessions revoked.

---

### Batch 5: Platform Maintenance & iOS Build Readiness
*Focus: Clean up Flutter SDK deprecations and platform queries configuration.*

| Issue ID | Description | Severity | Complexity | Affected Files |
|---|---|---|---|---|
| **MOB-LOW-001** | Suppress or migrate 91 deprecated material package info messages | Low | Small | `analysis_options.yaml` |
| **MOB-LOW-002** | Adapt floating navigation bar maxWidth for tablet viewports | Low | Small | `lib/features/home/presentation/screens/worker_home_screen.dart` |
| **MOB-LOW-003** | Add `tel` and `mailto` to `LSApplicationQueriesSchemes` in `Info.plist` | Low | Small | `ios/Runner/Info.plist` |

- **Dependencies**: Batches 1–4 completed.
- **Verification Strategy**:
  - Run `flutter analyze` and confirm 0 issues.
  - Verify iOS configuration syntax and bundle readiness.
