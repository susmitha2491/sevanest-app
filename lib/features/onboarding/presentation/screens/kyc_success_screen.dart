import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/shared/widgets/sn_ui.dart';

/// Worker onboarding step 10, screen 4: documents ready / verification submitted.
/// Ported from `SevaNest-Worker-App/src/screens/KycVerificationScreen.tsx`.
class KycSuccessScreen extends ConsumerStatefulWidget {
  const KycSuccessScreen({super.key});

  @override
  ConsumerState<KycSuccessScreen> createState() => _KycSuccessScreenState();
}

class _KycSuccessScreenState extends ConsumerState<KycSuccessScreen> {
  bool _submitting = false;

  Future<void> _continue() async {
    setState(() => _submitting = true);
    final notifier = ref.read(onboardingStateProvider.notifier);
    final success = await notifier.submitVerification();
    if (!mounted) return;
    setState(() => _submitting = false);

    if (!success) {
      final err = ref.read(onboardingStateProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err ??
                'Verification submission failed. Please check your documents and try again.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      await notifier.loadInitialProgress();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      RouteNames.verificationStatus,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      stepId: 'kyc',
      onBack: () =>
          Navigator.of(context).pushReplacementNamed(RouteNames.kycUpload),
      showBrand: false,
      title: 'Documents ready',
      subtitle:
          'Your identity documents are uploaded and queued for verification.',
      footer: SnPrimaryButton(
        label: 'Review verification status',
        isLoading: _submitting,
        onPressed: _continue,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 132,
              height: 132,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.successLight,
              ),
              child: const Icon(
                Icons.verified_rounded,
                size: 62,
                color: AppColors.success,
              ),
            ),
          ),
          const SizedBox(height: 22),
          const _TimelineStep(
            title: 'Documents uploaded',
            subtitle: 'Front and back sides received securely',
            done: true,
          ),
          const _TimelineStep(
            title: 'Verification in progress',
            subtitle: 'Our team usually reviews within 24-48 hours',
            done: false,
            active: true,
          ),
          const _TimelineStep(
            title: 'Profile activation',
            subtitle: 'You can start receiving job requests once approved',
            done: false,
            last: true,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.infoTint,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.sms_outlined,
                  size: 20,
                  color: AppColors.navy,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'You will receive SMS alerts and in-app updates as soon as your documents are reviewed.',
                    style: TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 12.5,
                      color: AppColors.textBody,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.done,
    this.active = false,
    this.last = false,
  });

  final String title;
  final String subtitle;
  final bool done;
  final bool active;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? AppColors.success
                      : active
                      ? AppColors.infoTint
                      : AppColors.surfaceSoft,
                  border: Border.all(
                    color: done
                        ? AppColors.success
                        : active
                        ? AppColors.teal
                        : AppColors.borderLight,
                  ),
                ),
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : active
                    ? const Padding(
                        padding: EdgeInsets.all(6),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.teal,
                        ),
                      )
                    : null,
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    color: AppColors.borderLight,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
