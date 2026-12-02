import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/onboarding_flow.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/core/config/app_config.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({
    super.key,
    this.mobileNumber,
    this.isRegistration = false,
  });

  final String? mobileNumber;
  final bool isRegistration;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _otpController = TextEditingController();
  int _secondsRemaining = 30;
  Timer? _timer;
  String? _otpFieldError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.mobileNumber != null &&
          ref.read(authStateProvider).pendingMobile == null) {
        ref
            .read(authStateProvider.notifier)
            .setPendingMobile(widget.mobileNumber!);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  String _resolveResumeRoute(OnboardingWizardState obState) {
    final candidate = OnboardingFlow.resumeRoute(
      obState.draftData,
      obState.profile,
      remotePhotoUrl: obState.photoUrl,
      verificationStatus: obState.verificationStatus,
    );
    return AppRouter.resolveSupportedOnboardingRoute(candidate);
  }

  Future<void> _handleVerify() async {
    final authState = ref.read(authStateProvider);
    if (authState.status == AuthStatus.loading || _isSubmitting) return;

    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      setState(() {
        _otpFieldError = 'Please enter the complete 6-digit code.';
      });
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final success = await ref.read(authStateProvider.notifier).verifyOtp(otp);

      if (!mounted) return;

      if (success) {
        try {
          await ref.read(draftStorageProvider).setFirstLaunchCompleted();
        } catch (_) {}
        await ref.read(onboardingStateProvider.notifier).loadInitialProgress();
        final obState = ref.read(onboardingStateProvider);

        if (!mounted) return;

        if (obState.errorMessage != null &&
            obState.profile == null &&
            obState.verificationStatus == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(obState.errorMessage!),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }

        final session = ref.read(authStateProvider).session;
        final isNewUser = session?.isNewUser ?? false;

        final onboardingStatus = obState.profile?.onboardingStatus;
        final appStatus =
            obState.verificationStatus?.applicationStatus?.toUpperCase();
        final isVerified = appStatus == 'ACTIVE';

        // An unregistered worker who entered through Login is directed to the registration flow.
        if (!widget.isRegistration && (isNewUser || obState.profile == null)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'No registered account found for this number. Directing you to partner registration.',
              ),
              backgroundColor: AppColors.info,
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 4),
            ),
          );
        }

        // BUG-44: Registering with an already registered mobile number displays "Worker already exists" message
        final isExistingWorker = !isNewUser &&
            obState.profile != null &&
            (onboardingStatus == 'SUBMITTED' ||
                isVerified ||
                (obState.profile!.name.isNotEmpty &&
                    obState.profile!.name != 'Worker'));

        if (widget.isRegistration && isExistingWorker) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              key: Key('workerAlreadyExistsSnackBar'),
              content: Text(
                'Worker already exists with this mobile number. Please sign in to your account.',
              ),
              backgroundColor: AppColors.info,
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 4),
            ),
          );
          Navigator.of(context).pushNamedAndRemoveUntil(
            RouteNames.login,
            (route) => false,
          );
          return;
        }

        if (obState.profile == null) {
          // 1. New worker / no completed profile: Initialize profile and navigate to onboarding registration flow
          try {
            await ref
                .read(onboardingRepositoryProvider)
                .createProfile(name: 'Worker');
          } catch (e) {
            debugPrint('[AUTH] Create worker profile on OTP notice: $e');
          }
          if (!mounted) return;
          final resumeRoute = _resolveResumeRoute(obState);
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(resumeRoute, (route) => false);
        } else if (onboardingStatus == 'DRAFT') {
          // 2. DRAFT: Resume onboarding from correct saved step
          final resumeRoute = _resolveResumeRoute(obState);
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(resumeRoute, (route) => false);
        } else if (onboardingStatus == 'SUBMITTED') {
          // 3. SUBMITTED: Navigate to Verification Status screen awaiting review,
          // unless already verified and activated by admin operations
          if (isVerified) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(RouteNames.home, (route) => false);
          } else {
            Navigator.of(context).pushNamedAndRemoveUntil(
              RouteNames.verificationStatus,
              (route) => false,
            );
          }
        } else if (isVerified) {
          // 4. Verified/activated worker: Navigate to home screen
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(RouteNames.home, (route) => false);
        } else {
          // 5. Other / fallback: follow documented workflow
          if (obState.currentStep < 7) {
            final resumeRoute = _resolveResumeRoute(obState);
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(resumeRoute, (route) => false);
          } else {
            Navigator.of(context).pushNamedAndRemoveUntil(
              RouteNames.verificationStatus,
              (route) => false,
            );
          }
        }
      } else {
        final error = ref.read(authStateProvider).errorMessage;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error ?? 'Code verification failed. Please try again.',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0) return;
    final mobile =
        widget.mobileNumber ?? ref.read(authStateProvider).pendingMobile;
    if (mobile == null) return;

    final success = await ref.read(authStateProvider.notifier).sendOtp(mobile);
    if (!mounted) return;

    if (success) {
      _startResendTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A new OTP has been sent to your mobile.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final error = ref.read(authStateProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ?? 'Failed to resend code. Please try again later.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLoading = authState.status == AuthStatus.loading || _isSubmitting;
    final mobile = widget.mobileNumber ?? authState.pendingMobile ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textHeadline,
            size: 18,
          ),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacementNamed(RouteNames.login);
            }
          },
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/sevanest_icon.png',
              width: 24,
              height: 24,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: RichText(
                overflow: TextOverflow.ellipsis,
                text: const TextSpan(
                  children: [
                    TextSpan(
                      text: 'Seva',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textNavy,
                      ),
                    ),
                    TextSpan(
                      text: 'Nest',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.normal,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: ResponsiveLayout.horizontalPadding(context),
            vertical: 20,
          ),
          child: ResponsiveContentContainer(
            maxWidth: 520,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Security Pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 14,
                        color: AppColors.primaryDark,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'SECURE WORKER VERIFICATION',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Authentic Desk Phone Illustration (SevaNest-Worker-App)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Image.asset(
                      'assets/otp/otp-desk-phone.png',
                      height: 64,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),

                // Title & Supporting info
                const Text(
                  'Verify your mobile number',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textHeadline,
                    letterSpacing: -0.55,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.mobileNumber != null && widget.mobileNumber!.isNotEmpty
                      ? 'Enter the 6-digit verification code sent to +91 ${widget.mobileNumber}.'
                      : 'Enter the 6-digit verification code sent to your registered mobile number.',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textBody,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),

                // Staging Demo Guidance Banner (Visible in staging/dev mode)
                if (AppConfig.enableDemoOtp) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryAccentPill),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'STAGING DEMO MODE',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Any 6-digit code',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Backend staging environment accepts any valid 6-digit code. Enter any 6 digits to verify through the server and retrieve your session.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textHeadline,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Mobile Confirmation & Edit Pill
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(8),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.primarySurface,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.phone_android_rounded,
                                size: 18,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Code sent to',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textBody,
                                    ),
                                  ),
                                  Text(
                                    '+91 $mobile',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textHeadline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(Icons.edit_outlined, size: 14),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Enter 6-digit code label
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Flexible(
                      child: Text(
                        'Enter 6-Digit Code',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textBody,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${_otpController.text.length} of 6 digits',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // 6 Interactive Digits Side-by-Side (Figma Prototype)
                Stack(
                  children: [
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.02,
                        child: TextField(
                          key: const Key('otpInputField'),
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          autofocus: true,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          onChanged: (val) {
                            setState(() {
                              if (_otpFieldError != null) {
                                _otpFieldError = null;
                              }
                            });
                          },
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(6, (index) {
                        final text = _otpController.text;
                        final hasChar = index < text.length;
                        final isFocused =
                            index == text.length && text.length < 6;
                        final char = hasChar ? text[index] : '';

                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: index == 0 ? 0 : 3,
                              right: index == 5 ? 0 : 3,
                            ),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 54),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _otpFieldError != null
                                      ? AppColors.error
                                      : (isFocused
                                            ? AppColors.primary
                                            : (hasChar
                                                  ? AppColors.primary
                                                  : AppColors.borderLight)),
                                  width:
                                      (_otpFieldError != null ||
                                          isFocused ||
                                          hasChar)
                                      ? 1.8
                                      : 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(4),
                                    blurRadius: 3,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Text(
                                char,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textHeadline,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
                if (_otpFieldError != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 14,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _otpFieldError!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),

                // Verify Button
                ResponsiveButtonBox(
                  minHeight: 50,
                  child: ElevatedButton(
                    key: const Key('verifyButton'),
                    onPressed: isLoading ? null : _handleVerify,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(64, 50),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  'Verify and Continue',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded, size: 16),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                // Resend Timer / Action
                Center(
                  child: _secondsRemaining > 0
                      ? Text(
                          'Resend code in ${_secondsRemaining}s',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                      : TextButton(
                          onPressed: _handleResend,
                          child: const Text(
                            'Resend verification code',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
