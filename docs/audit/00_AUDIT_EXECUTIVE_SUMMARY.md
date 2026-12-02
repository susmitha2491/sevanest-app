# SevaNest Worker Mobile App — Technical Audit Executive Summary

**Document ID**: `DOC-AUDIT-00`  
**Audit Date**: November 16, 2026  
**Auditor**: Antigravity Technical Audit Engine  
**Application**: SevaNest Worker Mobile App (`sevanest_worker_app`)  
**Repository Branch**: `feature/onboarding-otp-isolated`  
**Commit Baseline**: `ac4c36d` (Latest commit: *fix(build): resolve baseline undefined screen classes in profile tab*)  
**Execution Type**: READ-ONLY TECHNICAL AUDIT  

---

## 1. Overall Application Health & Assessment

| Dimension | Status | Summary Evaluation |
|---|---|---|
| **Compilation & Syntax** | 🟢 **PASS** | Zero Dart compilation errors. Clean type analysis across all 54 screen files and models. |
| **Static Analysis** | 🟡 **INFO ONLY** | 91 informational warnings regarding `package:flutter/material.dart` deprecation in Flutter 3.50 preview build. Zero fatal analyzer errors. |
| **Unit Test Suite** | 🟢 **PASS (100%)** | 258 of 258 unit tests passed across 22 test files (`test/unit/`). |
| **Widget Test Suite** | 🟡 **98.3% PASS** | 354 of 360 widget test assertions passed. 6 test failures verified in `responsive_ui_consistency_test.dart` due to RenderFlex overflow in `step4_reference_screen.dart`. |
| **Feature Completeness** | 🟠 **~75–80% (Unverified Heuristic Estimate)** | Estimated ~75–80% (unverified heuristic estimate; no formal weighted scoring method applied). Core onboarding, authentication, job discovery, wallet UI, and profile screens implemented. Critical emergency SOS and shift-management flows have non-functional or miswired buttons. |
| **Backend Integration** | 🟡 **Partially Verified** | Comprehensive HTTP API client with Bearer auth, token refresh, and request logging. Certain backend endpoints (e.g. `/api/v1/notifications/test-push`, emergency SOS) are missing or return 404. |
| **Architecture Stability** | 🟠 **Split Architecture** | Dual onboarding architecture: 9 standalone screens vs 6-step wizard (`OnboardingWizardScreen`). Live auth resumes to standalone screens; wizard is mounted on `/onboarding` but unreferenced in live auth flow. |

---

## 2. Key Metrics & Scope Breakdown

```
┌──────────────────────────────────────────────────────────────┐
│                  SEVANEST WORKER APP AUDIT                   │
├────────────────────────┬─────────────────────────────────────┤
│ Total Feature Modules  │ 14 Feature Directories              │
│ Total Screen Files     │ 54 Dart Screen Files                │
│ Total Dart Source Code │ 56 Modified Files, ~17,000 Lines    │
│ Registered Routes      │ 38 Named Routes in AppRouter        │
│ API Endpoints Used     │ 48 Distinct Endpoint Contracts      │
│ Total Identified Issues│ 21 Issues (4 Critical, 5 High,      │
│                        │  8 Medium, 4 Low)                   │
│ Unit Tests Verified    │ 258 Passed / 0 Failed (100%)        │
│ Widget Tests Verified  │ 354 Passed / 6 Failed (98.3%)       │
└────────────────────────┴─────────────────────────────────────┘
```

---

## 3. Critical Findings (Immediate Blocker Level)

1. **MOB-CRIT-001 — Non-Functional SOS Emergency Action in Profile Screen**  
   - **Path**: `lib/features/home/presentation/screens/profile_tab_screen.dart:227-238`  
   - **Finding**: Tapping the top-bar "SOS Help" button triggers a transient SnackBar stating `"Connecting to SevaNest Emergency Helpline (24x7)..."`. It makes no phone call, launches no dialer intent (`tel:`), dispatches no network event, and leaves a worker in physical distress completely unaided.  
   - **Emergency Scope & Clarification**: Calling `112` is for personal physical emergencies (police/ambulance), whereas internal coordinator assistance requires a confirmed SevaNest contact number or backend distress dispatch contract. The internal 24x7 helpline number and SOS dispatch behavior require formal business confirmation before implementation.

2. **MOB-CRIT-002 — Non-Functional SOS Emergency Action in Attendance Screen**  
   - **Path**: `lib/features/attendance/presentation/screens/attendance_status_screen.dart:635-654`  
   - **Finding**: The "Report Safety Concern or Incident" button displays an `AlertDialog` advising the worker to call 112, but contains only a "Close" button. There is no one-tap emergency call action and no automatic incident dispatch to SevaNest coordinators.  
   - **Emergency Scope & Clarification**: Calling `112` is for personal emergencies, while in-app reporting to operations coordinators requires an actionable dispatch flow. Internal helpline numbers and backend SOS contracts require business confirmation.

3. **MOB-CRIT-003 — Attendance Check-In Button Overrides Absent/Leave Selection to "PRESENT"**  
   - **Path**: `lib/features/attendance/presentation/screens/attendance_status_screen.dart:114, 573-608`  
   - **Finding**: When a worker marks their shift status as `ABSENT` or `ON_LEAVE` and enters reason notes, the only available button is `Verify Location & Check-In`. Clicking this calls `_handleCheckIn()`, which unconditionally sets status to `PRESENT` in its fallback path (`notifier.setStatus('PRESENT')`), making it impossible for workers to report legitimate absences.

4. **MOB-CRIT-004 — Worker Language Selection Hardcoded to `['en']` During Verification Submission**  
   - **Path**: `lib/features/onboarding/presentation/state/onboarding_state.dart:1485, 1503`  
   - **Finding**: In Step 5, the worker selects regional languages (e.g. Hindi, Kannada, Telugu). However, in `_executeEnsureProfileSubmitted()`, line 1485 and line 1503 hardcode `'languages': ['en'], 'preferredLanguage': 'en'`, erasing all user-selected languages from the backend submission payload.

---

## 4. High-Priority Architecture & UI Findings

- **MOB-HIGH-001 — RenderFlex Overflow in Step 4 Reference Screen**: Verified layout overflow of 138px–228px on narrow screens (320dp) and large accessibility text scales (1.5x–1.8x) at `step4_reference_screen.dart:228` and line `566`.
- **MOB-HIGH-002 — "Other" Service Name Discards All Selected Predefined Roles**: If a worker chooses "Cook" and "Other" (e.g. "Gardener"), line 199 in `step5_roles_languages_screen.dart` replaces the entire role array with only the custom string, deleting all standard roles.
- **MOB-HIGH-003 — False Success Feedback on Failed Shift Checkout**: `_handleCheckOut()` sets `_isCheckedIn = false` and shows a green "Shift completed! Attendance saved" SnackBar even when the backend check-out API call returns failure (`ok == false`).
- **MOB-HIGH-004 — Dual Onboarding Implementations**: The repository maintains two parallel onboarding flows (the 9-screen discrete route flow and the 6-step `OnboardingWizardScreen`). Live app entry points route exclusively to the discrete screens, while several test suites only exercise the wizard.
- **MOB-HIGH-006 — Missing `GoogleService-Info.plist` & Placeholder iOS Firebase AppId**: iOS FCM push notifications cannot run or compile cleanly due to missing configuration and placeholder ID in `firebase_options.dart`.

*(Note: MOB-HIGH-005 regarding default blocking in incident reporting has been reclassified to Medium severity in Section 3 of the Issue Register, bringing total High issues to 5).*

---

## 5. Build and Test Readiness

- **Dart SDK & Toolchain**: Compatible with Dart 3.12+ / 3.14.0 and Flutter 3.50.0.
- **Static Analysis**: Clean. 91 INFO items regarding `package:flutter/material.dart` deprecation.
- **Test Automation**:
  - `test/unit/`: 258/258 PASSED (0 failures).
  - `test/widget/`: 354/360 PASSED (6 failures in `responsive_ui_consistency_test.dart` caused by MOB-HIGH-001).
- **Android Toolchain**: Configured with Gradle 9.3.1, AGP 9.1.1, Kotlin 2.3.20, Java 17, and core library desugaring (`desugar_jdk_libs:2.1.4`). Android permissions declared for Internet and Post Notifications.

---

## 6. Audit Documentation Index

The audit comprises 10 comprehensive documents stored in `docs/audit/`:

1. `00_AUDIT_EXECUTIVE_SUMMARY.md` — High-level health, metrics, and critical risks.
2. `01_COMPLETE_CODEBASE_AUDIT.md` — Project structure, architecture, dependencies, platform setups.
3. `02_SCREEN_AND_WORKFLOW_AUDIT.md` — Inventory of all 54 screens and end-to-end user workflows.
4. `03_BACKEND_API_INTEGRATION_AUDIT.md` — Inventory of 48 API endpoints, payloads, contracts, and mismatches.
5. `04_BUG_AND_ISSUE_REGISTER.md` — Consolidated register with unique IDs (`MOB-CRIT-xxx` to `MOB-LOW-xxx`).
6. `05_SECURITY_AND_PRIVACY_AUDIT.md` — Tokens, storage, sensitive data, permissions, DPDP compliance.
7. `06_TEST_AND_BUILD_READINESS.md` — Analysis of unit/widget test coverage and build prerequisites.
8. `07_BACKEND_TEAM_ACTION_ITEMS.md` — Dedicated action items requiring backend team contract alignment.
9. `08_FUTURE_FIX_EXECUTION_PLAN.md` — Prioritized, batched implementation roadmap for future remediation.
10. `09_AUDIT_EVIDENCE_AND_VERIFICATION.md` — Raw execution logs, test outputs, and source code citations.

---

## 7. Recommended Remediation Priority Order

To resolve critical blockers immediately and ensure regression-free progress, all 21 identified issues are structured into five execution batches:

- **Batch 1 (Critical Blockers — 4 Issues)**:
  - `MOB-CRIT-001`: Profile SOS trigger (conditional on business/backend confirmation of internal helpline vs 112 dispatch).
  - `MOB-CRIT-002`: Attendance SOS dialog action (conditional on business/backend confirmation of dialer vs coordinator reporting).
  - `MOB-CRIT-003`: Attendance check-in button overriding absent/leave status to `PRESENT`.
  - `MOB-CRIT-004`: Worker language selection hardcoded to `['en']` in onboarding submission payload.
- **Batch 2 (High-Priority UI Defects & Platform Setup — 4 Issues)**:
  - `MOB-HIGH-001`: RenderFlex overflow in Step 4 Reference Screen (resolves 6 widget test failures).
  - `MOB-HIGH-002`: "Other" role selection wiping out pre-selected services.
  - `MOB-HIGH-003`: False success feedback on failed shift checkout.
  - `MOB-HIGH-006`: Missing `GoogleService-Info.plist` and placeholder iOS Firebase configuration.
- **Batch 3 (Safety Defaults & Core Flow Integrity — 5 Issues)**:
  - `MOB-HIGH-005`: Default `alsoBlock = false` in safety incident dialog (Reclassified as Medium).
  - `MOB-HIGH-004`: Dual onboarding architecture consolidation (Medium technical debt).
  - `MOB-MED-004`: Uncontrolled `TextEditingController` reinstantiation in Step 5.
  - `MOB-MED-006`: Client-side image format validation for profile photo uploads.
  - `MOB-MED-007`: Shift timer drift correction using timestamp differences.
- **Batch 4 (Routing Consolidation & Dead Code Cleanup — 5 Issues)**:
  - `MOB-MED-001`, `MOB-MED-002`, `MOB-MED-003`, `MOB-MED-005`, `MOB-LOW-004`.
- **Batch 5 (Platform Maintenance & SDK Deprecation — 3 Issues)**:
  - `MOB-LOW-001`, `MOB-LOW-002`, `MOB-LOW-003`.

