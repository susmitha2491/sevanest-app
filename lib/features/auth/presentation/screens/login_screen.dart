import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _mobileController = TextEditingController();
  final _mobileFocusNode = FocusNode();
  final _formKey = GlobalKey<FormState>();
  String? _mobileError;

  @override
  void initState() {
    super.initState();
    _mobileFocusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _mobileFocusNode.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    final raw = _mobileController.text.trim();
    if (raw.isEmpty) {
      setState(() => _mobileError = 'Please enter your mobile number');
      return;
    }
    if (raw.length != 10 || !PhoneNumberUtils.isValidIndianMobile(raw)) {
      setState(() => _mobileError = 'Please enter a valid Indian mobile number.');
      return;
    }
    setState(() => _mobileError = null);

    final success = await ref.read(authStateProvider.notifier).sendOtp(raw);

    if (!mounted) return;

    if (success) {
      Navigator.of(
        context,
      ).pushNamed(RouteNames.otpVerification, arguments: {
        'mobile': raw,
        'isRegistration': false,
      });
    } else {
      final rawError = ref.read(authStateProvider).errorMessage;
      final error = PhoneNumberUtils.sanitizeErrorMessage(
        rawError,
        defaultMessage: 'Failed to send OTP. Please try again.',
      );
      if (rawError != null &&
          (rawError.toLowerCase().contains('mobile') ||
              rawError.toLowerCase().contains('phone') ||
              rawError.toLowerCase().contains('invalid mobile'))) {
        setState(() => _mobileError = 'Please enter a valid Indian mobile number.');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleRegister() async {
    final raw = _mobileController.text.trim();
    Navigator.of(context).pushNamed(RouteNames.register, arguments: raw);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLoading = authState.status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background.withAlpha(200),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.textNavy,
                  size: 20,
                ),
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/sevanest_icon.png',
              width: 28,
              height: 28,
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
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textNavy,
                      ),
                    ),
                    TextSpan(
                      text: 'Nest',
                      style: TextStyle(
                        fontSize: 22,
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
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: ResponsiveLayout.horizontalPadding(context),
            vertical: 20,
          ),
          child: ResponsiveContentContainer(
            maxWidth: 520,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Brand Hero Logo
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxHeight: 115,
                          maxWidth: 260,
                        ),
                        child: Image.asset(
                          'assets/images/sevanest_logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),

                  // Worker Portal Badge
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: AppColors.borderSubtle,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.engineering_rounded,
                          size: 16,
                          color: AppColors.textNavy,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'WORKER PORTAL',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Headline & Subtitle
                  const Text(
                    'Welcome to SevaNest',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textHeadline,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sign in or register to find and manage your work opportunities.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textBody,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Mobile Number Label
                  const Text(
                    'Mobile number',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Mobile Input Field with +91 Prefix
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _mobileError != null
                            ? AppColors.error
                            : (_mobileFocusNode.hasFocus
                                ? AppColors.navy
                                : AppColors.borderLight),
                        width: _mobileError != null
                            ? 1.5
                            : (_mobileFocusNode.hasFocus ? 1.6 : 1.0),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(8),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.primaryBgTint,
                            borderRadius: BorderRadius.horizontal(
                              left: Radius.circular(7),
                            ),
                          ),
                          child: const Text(
                            '+91',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        Expanded(
                          child: TextFormField(
                            controller: _mobileController,
                            focusNode: _mobileFocusNode,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            onChanged: (val) {
                              if (_mobileError != null) {
                                setState(() => _mobileError = null);
                              }
                            },
                            decoration: const InputDecoration(
                              hintText: 'Enter your 10-digit number',
                              hintStyle: TextStyle(
                                color: AppColors.textPlaceholder,
                                fontSize: 15,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_mobileError != null) ...[
                    const SizedBox(height: 6),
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
                            _mobileError!,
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
                  const SizedBox(height: 12),

                  // SMS Notification Disclaimer
                  const Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'We will send an SMS with a one-time verification code.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Continue Button
                  ResponsiveButtonBox(
                    minHeight: 50,
                    child: ElevatedButton(
                      key: const Key('continueButton'),
                      onPressed: isLoading ? null : _handleContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(64, 50),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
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
                                    'Continue',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward_rounded, size: 16),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Register Button
                  ResponsiveButtonBox(
                    minHeight: 50,
                    child: OutlinedButton(
                      key: const Key('registerButton'),
                      onPressed: isLoading ? null : _handleRegister,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(64, 50),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        side: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.person_add_alt_1_rounded, size: 18),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Register',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Need Help Box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBgTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Need help logging in?',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textHeadline,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Ensure your phone is reachable to receive your one-time passcode promptly.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textBody,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Terms & Privacy Note
                  const Center(
                    child: Text(
                      "By continuing, you agree to SevaNest's Terms of Service and Privacy Policy.",
                      style: TextStyle(fontSize: 12, color: AppColors.textBody),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
