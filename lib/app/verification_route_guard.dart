import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/onboarding_flow.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/app/router.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';

/// Route guard that restricts unverified workers from accessing work-related features,
/// job opportunities, active bookings, and profile work modifications until their
/// account is verified and activated by backend operations.
class VerificationRouteGuard extends ConsumerWidget {
  const VerificationRouteGuard({
    super.key,
    required this.child,
    this.featureName = 'this feature',
  });

  final Widget child;
  final String featureName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final obState = ref.watch(onboardingStateProvider);
    final status = obState.verificationStatus;
    final appStatus = status?.applicationStatus?.toUpperCase();

    // Active for work: ONLY applicationStatus == 'ACTIVE' grants access.
    // Fail-closed security rule: missing, null, invalid, or unverified status must never grant access.
    final isLiveForWork = appStatus == 'ACTIVE';

    if (isLiveForWork) {
      return child;
    }

    final isNewOrDraft =
        obState.profile?.onboardingStatus == 'DRAFT' ||
        (obState.profile == null &&
            (status == null || status.level == 'NOT_STARTED'));
    final isAwaitingActivation = appStatus == 'VERIFIED';
    final isActionNeeded =
        appStatus == 'ACTION_REQUIRED' ||
        (appStatus == null &&
            (status?.level == 'ACTION_REQUIRED' ||
                status?.level == 'REJECTED'));
    final isRejected = appStatus == 'REJECTED';

    final String displayLevel;
    if (isNewOrDraft) {
      displayLevel = 'Incomplete';
    } else if (isAwaitingActivation) {
      displayLevel = 'Awaiting Operations Activation';
    } else if (isActionNeeded) {
      displayLevel = appStatus == 'ACTION_REQUIRED'
          ? 'Needs Action'
          : (status?.level.toDisplayLabel() ?? 'Action Required');
    } else if (isRejected) {
      displayLevel = 'Rejected';
    } else {
      displayLevel = status?.level.toDisplayLabel() ?? 'Under Review';
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          isNewOrDraft
              ? 'Onboarding Incomplete'
              : (isAwaitingActivation
                    ? 'Awaiting Operations Activation'
                    : 'Verification Required'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textNavy,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textNavy),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else if (isNewOrDraft) {
              final resumeRoute = AppRouter.resolveSupportedOnboardingRoute(
                OnboardingFlow.resumeRoute(
                  obState.draftData,
                  obState.profile,
                  remotePhotoUrl: obState.photoUrl,
                  verificationStatus: obState.verificationStatus,
                ),
              );
              Navigator.of(context).pushReplacementNamed(resumeRoute);
            } else {
              Navigator.of(
                context,
              ).pushReplacementNamed(RouteNames.verificationStatus);
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: isActionNeeded
                        ? AppColors.errorLight
                        : (isAwaitingActivation
                              ? const Color(0xFFEFF4FF)
                              : AppColors.warningLight),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isActionNeeded
                        ? Icons.error_outline_rounded
                        : (isAwaitingActivation
                              ? Icons.verified_user_rounded
                              : (isNewOrDraft
                                    ? Icons.app_registration_rounded
                                    : Icons.lock_clock_rounded)),
                    size: 36,
                    color: isActionNeeded
                        ? AppColors.error
                        : (isAwaitingActivation
                              ? AppColors.primary
                              : AppColors.warning),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  isNewOrDraft
                      ? 'Onboarding Incomplete'
                      : (isAwaitingActivation
                            ? 'Verification Approved!'
                            : (isActionNeeded
                                  ? 'Document Resubmission Required'
                                  : 'Verification Pending')),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textHeadline,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isActionNeeded
                        ? AppColors.errorLight
                        : (isAwaitingActivation
                              ? const Color(0xFFEFF4FF)
                              : AppColors.warningLight),
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(
                      color: isActionNeeded
                          ? AppColors.error.withAlpha(80)
                          : (isAwaitingActivation
                                ? AppColors.primary.withAlpha(80)
                                : AppColors.warning.withAlpha(80)),
                    ),
                  ),
                  child: Text(
                    'Status: $displayLevel',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isActionNeeded
                          ? AppColors.error
                          : (isAwaitingActivation
                                ? AppColors.primary
                                : AppColors.warning),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isNewOrDraft
                      ? 'Please complete and submit your worker registration and onboarding profile before accessing $featureName.'
                      : (isAwaitingActivation
                            ? 'Your verification checks have all passed! Access to $featureName will unlock once SevaNest compliance operations activates your account for work matching.'
                            : (isActionNeeded
                                  ? 'One or more of your onboarding documents require correction before you can access $featureName. Please review the reviewer remarks and resubmit.'
                                  : 'Access to $featureName is restricted until your worker profile has been reviewed, approved, and activated by SevaNest compliance operations.')),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textBody,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: Icon(
                      isNewOrDraft
                          ? Icons.app_registration_rounded
                          : Icons.verified_user_outlined,
                      size: 18,
                    ),
                    label: Text(
                      isNewOrDraft
                          ? 'Resume Onboarding'
                          : 'Check Verification Status',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () {
                      if (isNewOrDraft) {
                        final resumeRoute =
                            AppRouter.resolveSupportedOnboardingRoute(
                              OnboardingFlow.resumeRoute(
                                obState.draftData,
                                obState.profile,
                                remotePhotoUrl: obState.photoUrl,
                                verificationStatus: obState.verificationStatus,
                              ),
                            );
                        Navigator.of(
                          context,
                        ).pushReplacementNamed(resumeRoute);
                      } else {
                        Navigator.of(
                          context,
                        ).pushReplacementNamed(RouteNames.verificationStatus);
                      }
                    },
                  ),
                ),
                if (isActionNeeded) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text(
                        'Resubmit Documents',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        Navigator.of(context).pushNamed(RouteNames.documents);
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pushNamed(RouteNames.support);
                  },
                  child: const Text('Contact Support for Help'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
