import 'package:flutter/material.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/theme/app_theme.dart';
import 'package:sevanest_worker_app/shared/widgets/responsive_layout.dart';

/// Shared Worker-App primitives, ported from the SevaNest-Worker-App design
/// system (`src/index.css` primitives and `src/components`).

const List<String> kOnboardingStepIds = <String>[
  'login',
  'otp',
  'profile-photo',
  'personal-details',
  'address',
  'work-profile',
  'work-experience',
  'work-preferences',
  'availability',
  'kyc',
];

const Map<String, String> kOnboardingStepNames = <String, String>{
  'login': 'Mobile number',
  'otp': 'Phone verification',
  'profile-photo': 'Profile photo',
  'personal-details': 'Personal details',
  'address': 'Home address',
  'work-profile': 'Services',
  'work-experience': 'Experience & languages',
  'work-preferences': 'Work preferences',
  'availability': 'Availability & pay',
  'kyc': 'Identity documents',
};

int onboardingStepNumber(String stepId) {
  final index = kOnboardingStepIds.indexOf(stepId);
  return index == -1 ? 1 : index + 1;
}

/// Segmented progress track shared by every onboarding screen.
class OnboardingProgressBar extends StatelessWidget {
  const OnboardingProgressBar({super.key, required this.stepId});

  final String stepId;

  @override
  Widget build(BuildContext context) {
    final current = onboardingStepNumber(stepId);
    return Semantics(
      label: 'Onboarding step $current of ${kOnboardingStepIds.length}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                kOnboardingStepNames[stepId] ?? '',
                style: const TextStyle(
                  fontFamily: AppTheme.sans,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              Text(
                'Step $current of ${kOnboardingStepIds.length}',
                style: const TextStyle(
                  fontFamily: AppTheme.sans,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List<Widget>.generate(kOnboardingStepIds.length, (i) {
              final active = i + 1 <= current;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: i == kOnboardingStepIds.length - 1 ? 0 : 5,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 4,
                    decoration: BoxDecoration(
                      color: active ? AppColors.teal : AppColors.borderLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// The single top bar used across onboarding: round back button, centred
/// compact brand lockup and a language slot.
class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({
    super.key,
    this.onBack,
    this.stepId,
    this.rightContent,
    this.showBrand = true,
  });

  final VoidCallback? onBack;
  final String? stepId;
  final Widget? rightContent;
  final bool showBrand;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: (onBack != null || Navigator.of(context).canPop())
                    ? IconButton(
                        key: const Key('onboardingHeaderBackButton'),
                        onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                        tooltip: 'Back',
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surfaceSoft,
                          foregroundColor: AppColors.navy,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.chevron_left_rounded, size: 26),
                      )
                    : const SizedBox(width: 48, height: 48),
              ),
              if (showBrand)
                IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 52),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxHeight: 34,
                        maxWidth: 180,
                      ),
                      child: Image.asset(
                        'assets/welcome/sevanest-perfect-logo.png',
                        height: 32,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Text(
                          'SevaNest',
                          style: TextStyle(
                            fontFamily: AppTheme.serif,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (rightContent != null)
                Align(alignment: Alignment.centerRight, child: rightContent!),
            ],
          ),
        ),
        if (stepId != null) ...[
          const SizedBox(height: 10),
          OnboardingProgressBar(stepId: stepId!),
        ],
      ],
    );
  }
}

/// Full onboarding scaffold with a sticky bottom action area.
class OnboardingShell extends StatelessWidget {
  const OnboardingShell({
    super.key,
    this.stepId,
    this.onBack,
    this.title,
    this.subtitle,
    required this.body,
    this.footer,
    this.showBrand = true,
    this.scrollable = true,
  });

  final String? stepId;
  final VoidCallback? onBack;
  final String? title;
  final String? subtitle;
  final Widget body;
  final Widget? footer;
  final bool showBrand;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final horizontalPad = ResponsiveLayout.horizontalPadding(context);
    final scaffold = Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            ResponsiveContentContainer(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  8,
                  horizontalPad,
                  0,
                ),
                child: OnboardingHeader(
                  stepId: stepId,
                  onBack: onBack,
                  showBrand: showBrand,
                ),
              ),
            ),
            Expanded(
              child: scrollable
                  ? SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPad,
                        20,
                        horizontalPad,
                        24,
                      ),
                      child: ResponsiveContentContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (title != null)
                              Text(
                                title!,
                                style: const TextStyle(
                                  fontFamily: AppTheme.sans,
                                  fontSize: 29,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                  height: 1.12,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                subtitle!,
                                style: const TextStyle(
                                  fontFamily: AppTheme.sans,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ],
                            if (title != null || subtitle != null)
                              const SizedBox(height: 22),
                            body,
                          ],
                        ),
                      ),
                    )
                  : Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPad,
                        20,
                        horizontalPad,
                        24,
                      ),
                      child: ResponsiveContentContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (title != null)
                              Text(
                                title!,
                                style: const TextStyle(
                                  fontFamily: AppTheme.sans,
                                  fontSize: 29,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                  height: 1.12,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                subtitle!,
                                style: const TextStyle(
                                  fontFamily: AppTheme.sans,
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ],
                            if (title != null || subtitle != null)
                              const SizedBox(height: 18),
                            Expanded(child: body),
                          ],
                        ),
                      ),
                    ),
            ),
            if (footer != null)
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  12,
                  horizontalPad,
                  16,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.borderLight)),
                ),
                child: SafeArea(
                  top: false,
                  child: ResponsiveContentContainer(child: footer!),
                ),
              ),
          ],
        ),
      ),
    );

    if (onBack != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            onBack!();
          }
        },
        child: scaffold,
      );
    }

    return scaffold;
  }
}

/// Primary navy action button with optional loading state.
class SnPrimaryButton extends StatelessWidget {
  const SnPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final canPress = enabled && !isLoading;
    return ResponsiveButtonBox(
      minHeight: 54,
      child: ElevatedButton(
        onPressed: canPress ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.borderLight,
          disabledForegroundColor: AppColors.textMuted,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon ?? Icons.arrow_forward_rounded, size: 19),
                ],
              ),
      ),
    );
  }
}

class SnCard extends StatelessWidget {
  const SnCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = Colors.white,
    this.borderColor = AppColors.borderLight,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

class SnSelectionCard extends StatelessWidget {
  const SnSelectionCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.leading,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.navy : AppColors.borderLight,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: 10),
              ] else if (icon != null) ...[
                Icon(
                  icon,
                  size: 20,
                  color: selected ? Colors.white : AppColors.navy,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: AppTheme.sans,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.navy,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontFamily: AppTheme.sans,
                          fontSize: 11.5,
                          color: selected
                              ? Colors.white.withAlpha(210)
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? Colors.white : AppColors.borderLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SnChip extends StatelessWidget {
  const SnChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.navy : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.navy : AppColors.borderLight,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTheme.sans,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.navy,
          ),
        ),
      ),
    );
  }
}

class SnSectionLabel extends StatelessWidget {
  const SnSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppTheme.sans,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.navy,
      ),
    );
  }
}

class SnFieldLabel extends StatelessWidget {
  const SnFieldLabel(this.text, {super.key, this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontFamily: AppTheme.sans,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
          children: [
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.danger),
              ),
          ],
        ),
      ),
    );
  }
}
