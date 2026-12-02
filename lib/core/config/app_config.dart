import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  static const String appName = 'SevaNest Worker';
  static const String appVersion = '1.0.0';

  // Base URL provided from environment or fallback to production backend url
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://sevanest-backend.onrender.com',
  );

  /// Explicit flag to allow Demo OTP Fallback when SMS gateway is not configured (503 SMS_NOT_CONFIGURED).
  /// Defaults to `kDebugMode` (enabled in local debug/development builds, disabled in production release builds).
  /// Can be explicitly controlled via compile-time define: `--dart-define=ENABLE_DEMO_OTP=true/false`.
  static const bool enableDemoOtp = bool.fromEnvironment(
    'ENABLE_DEMO_OTP',
    defaultValue: kDebugMode,
  );

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration uploadTimeout = Duration(seconds: 60);
}
