# Security and Performance Audit

## Security Issues

### CRITICAL Vulnerabilities

| ID | Issue | Module/Screen | Severity | Details |
|----|-------|---------------|----------|---------|
| SEC-01 | Non-functional SOS emergency buttons | Attendance screen (line 635-654), Profile Tab screen (line 228-237) | CRITICAL | Two SOS/emergency help buttons exist in the application but provide no actual emergency functionality. The Attendance screen shows an AlertDialog with safety information only, and the Profile Tab shows a Snackbar with "Connecting to SevaNest Emergency Helpline (24x7)..." but neither connects to emergency services nor takes any action to protect the user. In a safety-critical application, non-functional emergency buttons create a false sense of security. |
| SEC-02 | Default block on incident report | Safety Blocked Users screen (line 166) | HIGH | The "Report Incident / Block" dialog initializes `alsoBlock` to `true`, meaning users always opt to block the customer when reporting an incident. This should be an explicit user choice; defaulting to true may not be appropriate for all incident types and could violate user consent principles. |

### HIGH Vulnerabilities

| ID | Issue | Module/Screen | Severity | Details |
|----|-------|---------------|----------|---------|
| SEC-03 | Raw exception messages in UI | JobDetailsLoaderScreen (line 105-106), multiple API error handlers | MEDIUM (listed as HIGH due to potential information leakage) | Error messages in UI may expose internal implementation details. For example, `JobDetailsLoaderScreen` shows `_error ?? 'Unable to load booking details.'` which may include raw exception text. Several API error handlers log/sanitize response bodies but some may expose field names or backend structure. |
| SEC-04 | Session token storage | Token storage via flutter_secure_storage | POTENTIAL | Tokens stored using `flutter_secure_storage` platform interface. While secure storage is appropriate, there's no additional encryption beyond platform native secure storage. If device is compromised (rooted/jailbroken), tokens may be accessible. No PIN/code-based re-authentication before sensitive operations. |
| SEC-05 | Debug logs in production | Various files (ApiClient, FcmService, onboarding_notifier) | LOW | Debug print statements (`debugPrint`) present in source code. While current logs mostly show operation metadata, they may inadvertently contain patterns that aid attackers in understanding the app's internal structure. Some logs include masked tokens but the masking may not be sufficient. |

### MEDIUM Vulnerabilities

| ID | Issue | Module/Screen | Severity | Details |
|----|-------|---------------|----------|---------|
| SEC-06 | No session re-authentication | Authentication flow throughout | MEDIUM | Once authenticated via OTP, no further re-authentication required until explicit logout. Token refresh occurs silently on 401. No user-initiated session refresh or re-login required for extended use. |
| SEC-07 | Device token registration dependency | FcmService, registerDeviceToken | POTENTIAL | Device token registration (`PUT /api/v1/auth/device-token`) requires authenticated session. If session expires and token is not refreshed before background service runs, FCM registration may fail silently. No fallback if backend rejects token registration. |
| SEC-08 | Notification acknowledgment may fail silently | FcmService, acknowledgePushNotification | POTENTIAL | Notification ack/read endpoints called but errors caught and logged silently. If backend cannot process ack, user may have inconsistent read state without any indication. |

## Performance Issues

### Performance Problems

| ID | Issue | Module/Screen | Severity | Details |
|----|-------|---------------|----------|---------|
| PERF-01 | Unnecessary API calls on profile save | Work profile edit screens | MEDIUM | `_EditDetailsBottomSheetState._handleSave()` always calls `updateProfileDetails` when `expectedSalary > 0`, even if the user didn't actually change the salary value. This causes unnecessary network requests that could overwrite backend data with unchanged values. |
| PERF-02 | Complex document state synchronization | Onboarding state management | MEDIUM | `_executeLoadInitialProgress()` synchronizes document state from 3+ data sources (local draft, backend verification status, profile). This complex migration logic runs on every app start and may cause unnecessary delays or API calls. |
| PERF-03 | Timer runs in background | Attendance status screen | LOW | `_shiftTimer` periodic timer continues running via `setState` calls even when app is in background. While `mounted` check prevents crashes, unnecessary `setState` calls may impact battery life on older devices. |
| PERF-04 | Font asset loading | Theme configuration | LOW | Multiple font families (Inter 500-800, Source Serif 4 600-700 italic) are declared and loaded. Source Serif 4 is a large serif font; if not all variants are used, this increases APK/IPA size without benefit. |
| PERF-05 | Large dependency versions | pubspec.yaml dependencies | POTENTIAL | Several packages at older versions: `http: ^1.6.0`, `firebase_messaging: ^16.7.0`, `flutter_riverpod: ^3.4.3`, `flutter_secure_storage: ^11.2.0`. Older versions may have performance issues, memory leaks, or missing security fixes available in newer releases. |

### Resource Usage

- **Memory**: Riverpod notifiers properly dispose of controllers (_notesController in AttendanceScreen, _shiftTimer). No obvious memory leaks detected.
- **Network**: 30s connect/receive timeout, 60s upload timeout. Reasonable defaults but may appear slow on very slow connections.
- **Battery**: Shift timer may impact battery if app remains open during long shifts; no app lifecycle awareness to pause timer.
- **Storage**: `SharedPreferences` for draft data, `flutter_secure_storage` for tokens. Both are lightweight storage mechanisms.

## Risk Assessment

| Risk Level | Issue | Likelihood | Impact | Mitigation |
|------------|-------|------------|--------|------------|
| CRITICAL | Non-functional SOS emergency buttons | Likely (buttons exist in release build) | Severe (user safety risk) | Implement actual emergency functionality or remove buttons; add safety disclaimer if not implemented |
| HIGH | Default `alsoBlock = true` in incident report | Likely (hardcoded default) | High (user consent issue) | Change default to `false`; make blocking an explicit choice |
| MEDIUM | Unnecessary API calls on profile save | Likely (code path exists) | Moderate (network waste, possible data overwrite) | Add value-comparison before API calls; track if form was modified |
| MEDIUM | Complex document state sync | Likely (3+ data sources) | Moderate (potential inconsistency, startup delay) | Simplify sync logic; add single source of truth; add tests |
| LOW | Debug logs in production | Likely (code inspected) | Low (information leakage, performance) | Gate debug logs behind `!kReleaseMode`; remove or reduce logging |
| LOW | Old dependency versions | Likely (pubspec inspection) | Moderate (security, performance) | Update dependencies to latest stable versions; run `flutter pub upgrade` |

## Recommendations

### Immediate (Critical Security)
1. **Fix SOS emergency buttons** - Either implement actual emergency service integration or remove the buttons with clear disclosure that emergency services are not available through the app
2. **Fix default block behavior** - Change `alsoBlock` default to `false` or remove the default, making blocking an explicit user choice

### Short-term (High Priority)
3. **Add value comparison before API calls** - In work profile save functions, compare new values with existing before making backend calls
4. **Simplify document state sync** - Reduce complexity of migrating documents from draft, backend, and profile; establish single source of truth
5. **Gather backend contract clarity** - Especially for test-push endpoint, verification status structure, and document upload workflow

### Medium-term (Performance and Quality)
6. **Update dependency versions** - Check for newer stable versions of `http`, `firebase_messaging`, `flutter_secure_storage`, `flutter_riverpod`
7. **Gate debug logs behind release mode** - Remove or conditionally enable `debugPrint` statements for production builds
8. **Improve SOS button UX** - If emergency functionality cannot be fully implemented, add clear disclaimer and alternative help pathways (e.g., direct call to emergency services via URL launcher)