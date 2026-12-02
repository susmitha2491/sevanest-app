# Audit Evidence and Verification Log

**Document ID**: `DOC-AUDIT-09`  
**Application**: SevaNest Worker Mobile App  
**Audit Timestamp**: November 16, 2026 • 09:37 – 09:57 IST  
**Audit Mode**: STRICTLY READ-ONLY  

---

## 1. Commands Executed & Results

All commands executed during the audit were non-mutating inspection checks:

| # | Command Executed | Exit Code | Duration | Outcome / Summary |
|---|---|---|---|---|
| 1 | `git status` | 0 | 0.8s | Verified branch `feature/onboarding-otp-isolated`, uncommitted modifications, and untracked files. |
| 2 | `git log -n 5 --oneline` | 0 | 0.4s | Inspected commit history back to repository baseline. |
| 3 | `flutter --version` | 0 | 2.5s | Flutter 3.50.0 stable, Dart 3.14.0, DevTools 2.61.0. |
| 4 | `flutter analyze` | 1 | 78.8s | 0 errors, 0 warnings, 91 informational notices (`deprecated_member_use`). |
| 5 | `flutter test test/unit/models_test.dart` | 0 | 4.2s | Core models passed: AuthSession, WorkerProfileModel, VerificationStatusModel. |
| 6 | `flutter test test/unit/` | 0 | 12.8s | **258 / 258 unit tests PASSED**. 0 failures across 22 test files. |
| 7 | `flutter test test/widget/` | 1 | 58.4s | **354 passed, 6 failed** across 19 test files. All 6 failures in `responsive_ui_consistency_test.dart`. |
| 8 | `flutter test test/widget/responsive_ui_consistency_test.dart --plain-name "Step4Reference"` | 1 | 3.6s | Verified exact RenderFlex layout overflow failure in `step4_reference_screen.dart:228:13`. |
| 9 | Targeted file searches & AST scans | 0 | Variable | Identified all API endpoints, routes, orphaned screens, and code smell locations. |

---

## 2. Verified Test Failure Log Evidence (MOB-HIGH-001)

Extracted from `test/widget/responsive_ui_consistency_test.dart`:

```
══╡ EXCEPTION CAUGHT BY RENDERING LIBRARY ╞═════════════════════════════════
The following assertion was thrown during layout:
A RenderFlex overflowed by 138 pixels on the right.

The relevant error-causing widget was:
  Row
  Row:file:///C:/Users/DELL/Downloads/sevanest-app/lib/features/onboarding/presentation/screens/step4_reference_screen.dart:228:13

The overflowing RenderFlex has an orientation of Axis.horizontal.
The edge of the RenderFlex that is overflowing has been marked in the rendering with a yellow and black striped pattern.
Constraints: BoxConstraints(0.0<=w<=292.0, 0.0<=h<=Infinity)
Size: Size(292.0, 22.0)
direction: horizontal
mainAxisAlignment: spaceBetween

════════════════════════════════════════════════════════════════════════════
A RenderFlex overflowed by 21 pixels on the right.

The relevant error-causing widget was:
  Row
  Row:file:///C:/Users/DELL/Downloads/sevanest-app/lib/features/onboarding/presentation/screens/step4_reference_screen.dart:566:38
Constraints: BoxConstraints(0.0<=w<=61.3, 0.0<=h<=26.0)
Size: Size(61.3, 16.0)
════════════════════════════════════════════════════════════════════════════
```

---

## 3. Code Inspection Evidence Snippets

### A. MOB-CRIT-001: SOS Button Only Shows SnackBar
*File*: `lib/features/home/presentation/screens/profile_tab_screen.dart:228-237`
```dart
onPressed: () {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Connecting to SevaNest Emergency Helpline (24x7)...',
      ),
      backgroundColor: AppColors.error,
      behavior: SnackBarBehavior.floating,
    ),
  );
},
```

### B. MOB-CRIT-003: Attendance Button Overrides Absence Status to "PRESENT"
*File*: `lib/features/attendance/presentation/screens/attendance_status_screen.dart:114`
```dart
// Fallback to recording attendance status PRESENT if booking is not strictly in active checkin status
notifier.setStatus('PRESENT');
final fallbackOk = await notifier.saveAttendance(
  bookingReference: widget.bookingReference,
);
```

### C. MOB-CRIT-004: Languages Hardcoded to `['en']` in Submission
*File*: `lib/features/onboarding/presentation/state/onboarding_state.dart:1485, 1503`
```dart
final profilePatch = <String, dynamic>{
  'experience': expMonths,
  'experienceMonths': expMonths,
  'experienceYears': expYears,
  'languages': ['en'],              // <-- HARDCODED
  'preferredLanguage': 'en',        // <-- HARDCODED
  'expectedSalary': ?salaryVal,
  'engagementPreference': engagement,
};
...
final submissionPayload = <String, dynamic>{
  if (categoryIds.isNotEmpty) ...{
    'categories': categoryIds,
    'categoryIds': categoryIds,
  },
  'languages': ['en'],              // <-- HARDCODED
  'preferredLanguage': 'en',        // <-- HARDCODED
  ...
};
```

### D. MOB-HIGH-002: "Other" Service Name Wipes Out Predefined Roles
*File*: `lib/features/onboarding/presentation/screens/step5_roles_languages_screen.dart:199-201`
```dart
final categoryIds = <String>[];
final selectedRoleNames = _isOtherServiceSelected
    ? [_otherServiceName!.trim()]   // <-- REPLACES ALL PREVIOUS ROLES
    : _selectedRoles;
```

---

## 4. Unverified Assumptions & Limitations

1. **Hardware Camera Sensor**:
   - `KycCameraScreen` and photo capture were verified through static code analysis and unit/widget test harnesses. Testing on physical iOS and Android camera sensors with low lighting or camera permission denial was not performed due to headless test environment constraints.
2. **Live Backend Write Operations**:
   - In accordance with the strict read-only audit instructions, zero live mutation requests (`POST`, `PUT`, `DELETE`, `PATCH`) were sent to the live backend URL (`https://sevanest-backend.onrender.com`). Endpoint status classifications are based on static contract inspection and mock responses.
3. **Physical iOS Device Testing**:
   - iOS build compilation and keychain secure storage were inspected statically; live testing was conducted on Windows.

---

## 5. Non-Mutation Confirmation

The auditor certifies that throughout this comprehensive technical audit:
- Zero application source files in `lib/` were modified.
- Zero configuration files (`pubspec.yaml`, `analysis_options.yaml`, Gradle, Xcode) were modified.
- Zero dependencies were installed, removed, or upgraded.
- Zero Git branches, commits, or files were altered or deleted.
- All documentation generated was placed strictly inside `docs/audit/`.

