import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step1_profile_photo_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step2_kyc_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step3_address_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step4_reference_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step5_roles_languages_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/screens/step6_preferences_screen.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

class OnboardingWizardScreen extends ConsumerWidget {
  const OnboardingWizardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    if (authState.status == AuthStatus.unauthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(RouteNames.login);
        }
      });
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final obState = ref.watch(onboardingStateProvider);
    final currentStep = obState.currentStep;

    return PopScope(
      canPop: currentStep <= 1,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && currentStep > 1) {
          ref.read(onboardingStateProvider.notifier).goToStep(currentStep - 1);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: currentStep > 1
              ? IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: AppColors.textNavy,
                    size: 20,
                  ),
                  tooltip: 'Back to previous step',
                  onPressed: () {
                    ref
                        .read(onboardingStateProvider.notifier)
                        .goToStep(currentStep - 1);
                  },
                )
              : null,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/sevanest_icon.png',
                width: 26,
                height: 26,
              ),
              const SizedBox(width: 8),
              RichText(
                text: const TextSpan(
                  children: [
                    TextSpan(
                      text: 'Seva',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textNavy,
                      ),
                    ),
                    TextSpan(
                      text: 'Nest',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.normal,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(
                Icons.logout_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
              onPressed: () => _confirmLogout(context, ref),
            ),
          ],
        ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _buildCurrentStepView(context, ref, currentStep),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStepView(BuildContext context, WidgetRef ref, int step) {
    switch (step) {
      case 1:
        return OnboardingStep1ProfilePhotoScreen(
          key: const ValueKey(1),
          onNext: () => ref.read(onboardingStateProvider.notifier).goToStep(2),
        );
      case 2:
        return OnboardingStep2KycScreen(
          key: const ValueKey(2),
          onNext: () => ref.read(onboardingStateProvider.notifier).goToStep(3),
          onBack: () => ref.read(onboardingStateProvider.notifier).goToStep(1),
        );
      case 3:
        return OnboardingStep3AddressScreen(
          key: const ValueKey(3),
          onNext: () => ref.read(onboardingStateProvider.notifier).goToStep(4),
          onBack: () => ref.read(onboardingStateProvider.notifier).goToStep(2),
        );
      case 4:
        return OnboardingStep4ReferenceScreen(
          key: const ValueKey(4),
          onNext: () => ref.read(onboardingStateProvider.notifier).goToStep(5),
          onBack: () => ref.read(onboardingStateProvider.notifier).goToStep(3),
        );
      case 5:
        return OnboardingStep5RolesLanguagesScreen(
          key: const ValueKey(5),
          onNext: () => ref.read(onboardingStateProvider.notifier).goToStep(6),
          onBack: () => ref.read(onboardingStateProvider.notifier).goToStep(4),
        );
      case 6:
      default:
        return OnboardingStep6PreferencesScreen(
          key: const ValueKey(6),
          onBack: () => ref.read(onboardingStateProvider.notifier).goToStep(5),
          onSubmit: () {
            Navigator.of(
              context,
            ).pushReplacementNamed(RouteNames.verificationStatus);
          },
        );
    }
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Log out of SevaNest?'),
        content: const Text(
          'Your saved onboarding drafts will be kept on this device so you can resume later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(authStateProvider.notifier).logout();
              if (context.mounted) {
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil(RouteNames.login, (r) => false);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Log Out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
