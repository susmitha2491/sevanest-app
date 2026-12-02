import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/services/fcm_service.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/auth/data/repositories/auth_repository.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/state/work_profile_state.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/state/ratings_state.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/state/jobs_state.dart';
import 'package:sevanest_worker_app/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:sevanest_worker_app/features/attendance/presentation/state/attendance_state.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/state/notifications_state.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/support/presentation/state/support_state.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  return AuthRepositoryImpl(apiClient: apiClient, tokenStorage: tokenStorage);
});

enum AuthStatus { initial, unauthenticated, authenticated, loading }

class AuthState {
  const AuthState({
    this.status = AuthStatus.initial,
    this.session,
    this.pendingMobile,
    this.errorMessage,
    this.rateLimitSeconds,
    this.isDemoMode = false,
    this.activeDemoOtp,
    this.demoOtpVerified = false,
  });

  final AuthStatus status;
  final AuthSession? session;
  final String? pendingMobile;
  final String? errorMessage;
  final int? rateLimitSeconds;
  final bool isDemoMode;
  final String? activeDemoOtp;
  final bool demoOtpVerified;

  AuthState copyWith({
    AuthStatus? status,
    AuthSession? session,
    String? pendingMobile,
    String? errorMessage,
    int? rateLimitSeconds,
    bool? isDemoMode,
    String? activeDemoOtp,
    bool? demoOtpVerified,
    bool clearError = false,
    bool clearDemoOtp = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: session ?? this.session,
      pendingMobile: pendingMobile ?? this.pendingMobile,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      rateLimitSeconds: rateLimitSeconds ?? this.rateLimitSeconds,
      isDemoMode: isDemoMode ?? this.isDemoMode,
      activeDemoOtp: clearDemoOtp
          ? null
          : (activeDemoOtp ?? this.activeDemoOtp),
      demoOtpVerified: demoOtpVerified ?? this.demoOtpVerified,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  bool isReleaseBuild = kReleaseMode;

  @visibleForTesting
  void setReleaseBuildForTesting(bool isRelease) {
    isReleaseBuild = isRelease;
  }

  @override
  AuthState build() {
    return const AuthState();
  }

  Future<void> checkSession() async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    final repo = ref.read(authRepositoryProvider);
    try {
      final session = await repo.restoreSession();
      if (session != null) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          session: session,
        );
        unawaited(ref.read(fcmServiceProvider).syncToken());
      } else {
        state = state.copyWith(status: AuthStatus.unauthenticated);
      }
    } catch (_) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  /// Requests OTP from backend.
  /// If backend specifically returns 503 SMS_NOT_CONFIGURED:
  /// Displays a clear recoverable error explaining that staging demo OTP is not yet enabled or deployed.
  Future<bool> sendOtp(String mobile) async {
    state = state.copyWith(
      status: AuthStatus.loading,
      clearError: true,
      clearDemoOtp: true,
      demoOtpVerified: false,
    );
    final repo = ref.read(authRepositoryProvider);

    try {
      await repo.requestOtp(mobile: mobile);
      // OTP requested successfully from backend
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        pendingMobile: mobile,
        isDemoMode: false,
        demoOtpVerified: false,
      );
      return true;
    } on ServerFailure catch (e) {
      if (e.statusCode == 503 && e.code == 'SMS_NOT_CONFIGURED') {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage:
              'SMS service is not configured and staging demo OTP is not yet enabled on the backend. Please check staging deployment.',
        );
        return false;
      }

      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: PhoneNumberUtils.sanitizeErrorMessage(
          e.message,
          defaultMessage: 'Failed to send OTP. Please try again.',
        ),
      );
      return false;
    } on Failure catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: PhoneNumberUtils.sanitizeErrorMessage(
          e.message,
          defaultMessage: 'Failed to send OTP. Please try again.',
        ),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: PhoneNumberUtils.sanitizeErrorMessage(
          e.toString().replaceFirst('Exception: ', ''),
          defaultMessage: 'Failed to send OTP. Please try again.',
        ),
      );
      return false;
    }
  }

  /// Verifies entered OTP code via backend POST /api/v1/auth/otp/verify.
  /// Accepts any OTP during staging when backend has DEMO_OTP_ACCEPT_ANY=true.
  /// Always calls backend verification and persists real session tokens upon success.
  Future<bool> verifyOtp(String otp) async {
    final mobile = state.pendingMobile;
    if (mobile == null || mobile.trim().isEmpty) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Mobile number not found. Please log in again.',
      );
      return false;
    }

    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    final repo = ref.read(authRepositoryProvider);

    try {
      final session = await repo.verifyOtp(
        mobile: mobile.trim(),
        otp: otp.trim(),
      );
      if (session.accessToken.trim().isEmpty ||
          session.refreshToken.trim().isEmpty) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage:
              'Authentication failed: missing tokens in server response.',
        );
        return false;
      }

      _resetWorkerScopedState();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        session: session,
        clearError: true,
      );
      unawaited(ref.read(fcmServiceProvider).syncToken());
      return true;
    } on Failure catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      await ref.read(fcmServiceProvider).onLogout();
    } catch (_) {}
    final repo = ref.read(authRepositoryProvider);
    await repo.logout();
    try {
      final draftStorage = ref.read(draftStorageProvider);
      await draftStorage.clearOnboardingDraft();
      _resetWorkerScopedState();
      try {
        ref.read(workBookingRepositoryProvider).clearCache();
      } catch (_) {}
    } catch (_) {}
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void _resetWorkerScopedState() {
    try {
      ref.read(onboardingStateProvider.notifier).reset();
    } catch (_) {}
    try {
      ref.read(workProfileStateProvider.notifier).reset();
    } catch (_) {}
    try {
      ref.read(ratingsStateProvider.notifier).reset();
    } catch (_) {}
    try {
      ref.read(workBookingStateProvider.notifier).reset();
    } catch (_) {}
    try {
      ref.read(workBookingRepositoryProvider).clearCache();
    } catch (_) {}
    try {
      ref.read(jobsStateProvider.notifier).reset();
    } catch (_) {}
    try {
      final jobsRepo = ref.read(jobsRepositoryProvider);
      if (jobsRepo is JobsRepositoryImpl) jobsRepo.clearCache();
    } catch (_) {}
    try {
      ref.read(attendanceStateProvider.notifier).reset();
    } catch (_) {}
    try {
      final attendanceRepo = ref.read(attendanceRepositoryProvider);
      if (attendanceRepo is AttendanceRepositoryImpl) attendanceRepo.clearCache();
    } catch (_) {}
    try {
      ref.read(supportStateProvider.notifier).reset();
    } catch (_) {}
    try {
      final supportRepo = ref.read(supportRepositoryProvider);
      if (supportRepo is SupportRepositoryImpl) supportRepo.clearCache();
    } catch (_) {}
    try {
      ref.read(notificationsStateProvider.notifier).reset();
    } catch (_) {}
    try {
      final notifsRepo = ref.read(notificationsRepositoryProvider);
      if (notifsRepo is NotificationsRepositoryImpl) notifsRepo.clearCache();
    } catch (_) {}
  }

  void setPendingMobile(String mobile) {
    state = state.copyWith(pendingMobile: mobile);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// Exits an uncompleted registration flow back to the Login screen.
  /// Clears active authentication tokens so app reopens to Login,
  /// but preserves the local onboarding draft on device so user data is never lost.
  Future<void> exitRegistrationToLogin() async {
    try {
      final tokenStorage = ref.read(tokenStorageProvider);
      await tokenStorage.clearTokens();
    } catch (_) {}
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authStateProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
