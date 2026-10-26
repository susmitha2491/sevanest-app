import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrap();
    });
  }

  Future<void> _bootstrap() async {

    // 1. Check existing session
    await ref.read(authStateProvider.notifier).checkSession();
    final authState = ref.read(authStateProvider);

    if (!mounted) return;

    if (authState.status == AuthStatus.authenticated) {
      // Check onboarding and verification state
      await ref.read(onboardingStateProvider.notifier).loadInitialProgress();
      final obState = ref.read(onboardingStateProvider);

      if (!mounted) return;

      final isVerified =
          obState.verificationStatus?.isVerified == true ||
          obState.verificationStatus?.level == 'VERIFIED';
      final onboardingStatus = obState.profile?.onboardingStatus;

      if (obState.profile == null) {
        Navigator.of(context).pushReplacementNamed(RouteNames.onboarding);
      } else if (onboardingStatus == 'DRAFT') {
        Navigator.of(context).pushReplacementNamed(RouteNames.onboarding);
      } else if (onboardingStatus == 'SUBMITTED') {
        if (isVerified) {
          Navigator.of(context).pushReplacementNamed(RouteNames.home);
        } else {
          Navigator.of(
            context,
          ).pushReplacementNamed(RouteNames.verificationStatus);
        }
      } else if (isVerified) {
        Navigator.of(context).pushReplacementNamed(RouteNames.home);
      } else {
        Navigator.of(context).pushReplacementNamed(RouteNames.onboarding);
      }
    } else {
      // Unauthenticated -> Login
      Navigator.of(context).pushReplacementNamed(RouteNames.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            // Centered Branding & Illustration
            Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Brand Logo (Official SevaNest Artwork + Wordmark)
                      Image.asset(
                        'assets/images/sevanest_logo.png',
                        width: 280,
                        height: 185,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            children: [
                              TextSpan(
                                text: 'Seva',
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textNavy,
                                  letterSpacing: -0.85,
                                ),
                              ),
                              TextSpan(
                                text: 'Nest',
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.normal,
                                  color: AppColors.primary,
                                  letterSpacing: -0.85,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySurface,
                          borderRadius: BorderRadius.circular(9999),
                          border: Border.all(
                            color: AppColors.primaryAccentPill,
                          ),
                        ),
                        child: const Text(
                          'WORKER PARTNER PORTAL',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Connecting you to work opportunities.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 36),

                      // Loading indicator dots & copy
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _PulseDot(),
                          SizedBox(width: 8),
                          _PulseDot(),
                          SizedBox(width: 8),
                          _PulseDot(),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Preparing SevaNest for you...',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulseDot extends StatelessWidget {
  const _PulseDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
    );
  }
}
