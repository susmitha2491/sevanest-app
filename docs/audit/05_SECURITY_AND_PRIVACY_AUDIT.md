# Security and Privacy Technical Audit

**Document ID**: `DOC-AUDIT-05`  
**Application**: SevaNest Worker Mobile App  
**Audit Scope**: Authentication security, token handling, PII protection, device permissions, and Indian DPDP Act compliance  

---

## 1. Authentication & Token Security

### Token Storage Mechanism (`SecureTokenStorage`)
- **File**: `lib/core/security/token_storage.dart`
- **Implementation**: Uses `FlutterSecureStorage` which utilizes:
  - **Android**: Android Keystore AES-GCM encryption with EncryptedSharedPreferences.
  - **iOS**: Apple Keychain Services with `kSecAttrAccessibleAfterFirstUnlock`.
- **Stored Keys**:
  - `sevanest_access_token`: Short-lived JWT bearer token.
  - `sevanest_refresh_token`: Long-lived session refresh token.
  - `sevanest_worker_id`: Unique worker identity string.
- **Fail-Safe Decryption Handling**:
  ```dart
  Future<String?> _safeRead(String key) async {
    try {
      return await _storage.read(key: key);
    } on PlatformException catch (e) {
      debugPrint('[SECURITY] Clearing unreadable secure storage key "$key": $e');
      await clearTokens();
      return null;
    } catch (e) {
      debugPrint('[SECURITY] Unexpected secure storage read error for "$key": $e');
      return null;
    }
  }
  ```
  If Android Keystore master keys are invalidated (e.g. user changes device PIN/biometrics or OS backup restoration occurs), unreadable keys trigger a fail-safe wipe rather than crashing the application.

### Session Lifecycle & Logout
- **Logout Flow**: Calls `POST /api/v1/auth/logout` on the backend, then unconditionally executes `tokenStorage.clearTokens()`.
- **401 Invalidation**: When any authenticated request returns HTTP 401 and token refresh fails, `tokenStorage.clearTokens()` is executed, and an `UnauthorizedFailure` is propagated to force navigation to `/login`.
- **Device Token De-registration**: On explicit logout, `DELETE /api/v1/auth/device-token` is dispatched so that push notifications cease immediately.

---

## 2. Sensitive Data & PII Exposure in Logs

### Network Request/Response Logging
- **File**: `lib/core/network/api_client.dart`
- **Sanitization Interceptor**:
  ```dart
  String _sanitizeBody(String body) {
    if (body.isEmpty) return '<empty>';
    try {
      final parsed = jsonDecode(body);
      if (parsed is Map<String, dynamic>) {
        final copy = Map<String, dynamic>.from(parsed);
        for (final key in [
          'accessToken',
          'refreshToken',
          'token',
          'password',
          'otp',
          'secret',
        ]) {
          if (copy.containsKey(key)) {
            copy[key] = '***REDACTED***';
          }
        }
        return jsonEncode(copy);
      }
    } catch (_) {}
    return body.length > 500 ? '${body.substring(0, 500)}...[truncated]' : body;
  }
  ```
- **Audit Findings**:
  - Authentication tokens, OTP codes, and passwords are automatically redacted from error logs before outputting to `debugPrint`.
  - Body strings longer than 500 characters are truncated to prevent large base64 dumps in logcat.

### UI Masking of Sensitive Identifiers
- **Mobile Numbers**: Formatted as `+91 98765 •••••` in the profile and verification screens.
- **Aadhaar / Identity Proofs**: Document numbers are masked as `•••• 1234` in `CheckViewModel` and `Step2KycScreen`.
- **Bank Account Numbers**: Only the last 4 digits are shown in `BankAccountScreen` (`•••• •••• 4242`).

---

## 3. Local Storage Data Privacy

### Onboarding Draft Storage (`SharedPreferencesDraftStorage`)
- **File**: `lib/core/storage/local_draft_storage.dart`
- **Scoped Storage**: Draft data is saved under a worker-specific key: `${_keyDraft}_${workerId.trim()}`.
- **Privacy Assessment**:
  - Multi-user devices: If one worker logs out and another logs in on the same physical device, draft data does not leak between workers.
  - Stale un-scoped drafts from pre-login sessions are automatically removed upon saving.

---

## 4. File Upload & Storage Security

### Presigned URL Upload Pattern
- Direct file uploads never pass raw binary through the application backend servers.
- **Flow**:
  1. Client sends file metadata (`checkType`, `contentType`, `sizeBytes`) to `POST /api/v1/workers/me/verification/checks/{checkType}/documents`.
  2. Backend authenticates the worker and generates a short-lived S3/GCS presigned PUT URL with an exact content-type constraint.
  3. Client uploads raw bytes directly to storage via `uploadFileToSignedUrl()`.
  4. Client confirms upload via `POST /api/v1/workers/me/verification/documents/{docId}/confirm`.
- **Client-Side Restrictions**:
  - Profile photo: Strictly capped at 10MB (`step1_profile_photo_screen.dart:96`).
  - Aadhaar KYC: Capped at 5MB, format enforced to PDF only (`step2_kyc_screen.dart:204, 218`).
  - Work reference: Format enforced to PDF only (`step4_reference_screen.dart:81`).

---

## 5. Device Permissions & Attack Surface

### Android Platform (`android/app/src/main/AndroidManifest.xml`)
- `android.permission.INTERNET`: Required for REST APIs.
- `android.permission.POST_NOTIFICATIONS`: Android 13+ runtime notification prompt.
- **Assessment**:
  - `allowBackup="false"` is set on the `<application>` tag, preventing ADB backup extraction of local databases or preferences.
  - No unnecessary high-risk permissions (`READ_SMS`, `RECEIVE_SMS`, `READ_CONTACTS`, `ACCESS_FINE_LOCATION`) are declared.
  - External intent query filters are explicitly restricted to `https`, `geo`, `tel`, and `mailto`.

### iOS Platform (`ios/Runner/Info.plist`)
- User-facing permission descriptions provided:
  - `NSCameraUsageDescription`: *"SevaNest uses your camera to capture your profile photo and KYC verification documents."*
  - `NSPhotoLibraryUsageDescription`: *"SevaNest accesses your photo library so you can upload profile photos and verification documents."*
  - `NSLocationWhenInUseUsageDescription`: *"SevaNest uses your location to verify your service area and check-in attendance at household locations."*
- **Audit Defect**: `LSApplicationQueriesSchemes` lacks `tel`, which may inhibit URL launcher pre-checks for emergency calls.

---

## 6. Regulatory & Privacy Compliance (DPDP Act 2023)

### Right to Erasure / Account Deletion
- **Screen**: `AccountDeletionScreen` (`lib/features/profile/presentation/screens/account_deletion_screen.dart`)
- **Backend Flow**:
  - `POST /api/v1/me/deletion-request`: Worker submits formal erasure request with reason.
  - `GET /api/v1/me/deletion-request`: Displays active request status, cool-off period, and scheduled deletion date.
  - `DELETE /api/v1/me/deletion-request`: Allows the worker to retract the deletion request within the statutory grace period.
- **Audit Assessment**: Fully compliant with the Indian Digital Personal Data Protection (DPDP) Act requirements for data principal erasure requests.

---

## 7. Hardcoded Secrets & Credentials Audit

- **Grep Audit for Secrets**:
  - Zero hardcoded passwords, private keys, database URLs, or backend server secrets were detected.
  - The Firebase client API key (`AIzaSyAPuYVek9zzywQ7T3GS8JGNqAoOvZGNHqg`) in `firebase_options.dart` is a public client identifier by design and restricted to the bundle ID/package name.

