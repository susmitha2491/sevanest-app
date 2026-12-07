import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:sevanest_worker_app/features/verification/presentation/screens/resubmit_document_screen.dart';
import 'package:sevanest_worker_app/features/verification/presentation/widgets/document_preview_helper.dart';

class VerificationStatusScreen extends ConsumerStatefulWidget {
  const VerificationStatusScreen({super.key});

  @override
  ConsumerState<VerificationStatusScreen> createState() =>
      _VerificationStatusScreenState();
}

class _VerificationStatusScreenState
    extends ConsumerState<VerificationStatusScreen> {
  bool _isRefreshing = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(onboardingStateProvider.notifier).loadInitialProgress();
      if (mounted) _startActivationPolling();
    });
  }

  void _startActivationPolling() {
    final currentAppStatus = ref
        .read(onboardingStateProvider)
        .verificationStatus
        ?.applicationStatus
        ?.toUpperCase();
    if (currentAppStatus == 'ACTIVE' || currentAppStatus == 'REJECTED') {
      _pollTimer?.cancel();
      return;
    }
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      if (!mounted) return;
      final status = ref
          .read(onboardingStateProvider)
          .verificationStatus
          ?.applicationStatus
          ?.toUpperCase();
      if (status == 'ACTIVE' || status == 'REJECTED') {
        _pollTimer?.cancel();
        return;
      }
      try {
        await ref
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress(silent: true);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await ref.read(onboardingStateProvider.notifier).loadInitialProgress();
      if (!mounted) return;
      final err = ref.read(onboardingStateProvider).errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not refresh status: $err. Showing last saved data.',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Verification status refreshed from server'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Refresh failed: $e. Showing last saved data.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  static String _titleForCheck(String type) {
    switch (type.toUpperCase()) {
      case 'MOBILE_OTP':
      case 'OTP':
      case 'PHONE_OTP':
        return '1. Mobile OTP Pre-Check';
      case 'IDENTITY':
      case 'AADHAAR':
      case 'GOVERNMENT_ID':
        return '2. Identity Proof (Aadhaar)';
      case 'ADDRESS':
      case 'RESIDENTIAL_ADDRESS':
        return '3. Residential Address Proof';
      case 'POLICE_VERIFICATION':
      case 'POLICE':
      case 'CRIMINAL_DECLARATION':
        return '4. Criminal Self-Declaration';
      case 'SKILL_CERTIFICATE':
      case 'SKILL':
      case 'LICENSE':
        return '5. Skill Certificate / License';
      case 'PREVIOUS_EMPLOYMENT':
      case 'EMPLOYMENT':
      case 'REFERENCE':
      case 'REFERENCES':
      case 'PRIOR_REFERENCE':
      case 'EXPERIENCE_LETTER':
        return '6. Prior Employee Reference';
      case 'EMERGENCY_CONTACT':
        return 'Emergency Contact';
      default:
        return type.toDisplayLabel();
    }
  }

  static String _subtitleForCheck(
    CheckViewModel? chk, {
    String? defaultSubtitle,
  }) {
    if (chk == null) {
      return defaultSubtitle ?? 'Not submitted. Tap to upload document.';
    }
    final norm = chk.status.toUpperCase();
    final latestDoc = chk.latestDocument;
    final docFileName = latestDoc?.fileName?.trim();
    final docSuffix = (docFileName != null && docFileName.isNotEmpty)
        ? ' • $docFileName'
        : '';
    if (chk.isApproved) {
      final docNum = chk.maskedDocumentNumber;
      final exp = chk.documentExpiresOn;
      final parts = <String>[];
      if (docNum != null && docNum.trim().isNotEmpty) {
        parts.add('ID: $docNum');
      }
      if (exp != null && exp.trim().isNotEmpty) {
        parts.add('Exp: $exp');
      }
      if (parts.isNotEmpty) {
        return 'Verified by operations (${parts.join(' • ')})$docSuffix';
      }
      return 'Verified by SevaNest operations$docSuffix';
    } else if (chk.isRejected) {
      final rem = chk.effectiveRemark.trim();
      final termSuffix = chk.terminal ? ' (Disqualified — Final Decision)' : '';
      if (rem.isNotEmpty) {
        return '$rem$termSuffix';
      }
      return chk.terminal
          ? 'Check permanently disqualified by operations.$termSuffix'
          : 'Needs correction. Tap to view remarks and resubmit.';
    } else if (chk.isReverificationRequested || chk.isExplicitRecheckInReview) {
      final rem = chk.effectiveRemark.trim();
      final reqDate = chk.formattedRecheckDate;
      final dateSuffix = (reqDate != null && reqDate.isNotEmpty)
          ? ' • Requested: $reqDate'
          : '';
      if (rem.isNotEmpty) {
        return '$rem$dateSuffix';
      }
      return (norm == 'RECHECK_DUE'
              ? 'Periodic re-verification due. Tap to update.'
              : 'Re-verification requested. Tap to upload updated document.') +
          docSuffix +
          dateSuffix;
    } else if (norm == 'NOT_SUBMITTED') {
      return 'Not submitted. Tap to upload document.';
    } else if (norm == 'SUBMITTED') {
      return 'Submitted — Pending admin review$docSuffix';
    } else if (norm == 'IN_REVIEW' || norm == 'PENDING') {
      return 'Under Review by SevaNest operations$docSuffix';
    } else {
      return defaultSubtitle ?? 'Status unavailable';
    }
  }

  List<_CheckDisplayItem> _buildAllVerificationChecks({
    required VerificationStatusModel? status,
    required WorkerProfileModel? profile,
    required Map<String, dynamic>? draft,
  }) {
    final serverChecks = status?.checks ?? [];

    CheckViewModel? findServerCheck(List<String> types) {
      for (final t in types) {
        final match = serverChecks
            .where((c) => c.checkType.toUpperCase() == t.toUpperCase())
            .firstOrNull;
        if (match != null) return match;
      }
      return null;
    }

    final items = <_CheckDisplayItem>[];
    final handledCheckTypes = <String>{};

    // 1. Mobile OTP Pre-Check
    final otpCheck = findServerCheck(['MOBILE_OTP', 'OTP', 'PHONE_OTP']);
    handledCheckTypes.addAll(['MOBILE_OTP', 'OTP', 'PHONE_OTP']);
    if (otpCheck != null) {
      items.add(
        _CheckDisplayItem(
          checkType: otpCheck.checkType,
          title: '1. Mobile OTP Pre-Check',
          status: otpCheck.status,
          subtitle: _subtitleForCheck(
            otpCheck,
            defaultSubtitle: 'Verified via SMS OTP',
          ),
          remarks: otpCheck.effectiveRemark,
          rejectionCode: otpCheck.rejectionCode,
          recheckRequestedAt: otpCheck.formattedRecheckDate,
          isTerminal: otpCheck.terminal,
          isReverificationRequested:
              otpCheck.isReverificationRequested ||
              otpCheck.isExplicitRecheckInReview,
          canResubmit: otpCheck.isActionable,
          latestDocument: otpCheck.latestDocument,
        ),
      );
    } else {
      final pMob = profile?.mobile;
      final mobileText = (pMob != null && pMob.isNotEmpty)
          ? '+91 $pMob'
          : 'Worker Mobile';
      items.add(
        _CheckDisplayItem(
          checkType: 'MOBILE_OTP',
          title: '1. Mobile OTP Pre-Check',
          status: 'VERIFIED',
          subtitle: 'Verified via SMS OTP ($mobileText)',
          canResubmit: false,
        ),
      );
    }

    // 2. Identity Proof (Aadhaar)
    final idCheck = findServerCheck(['IDENTITY', 'AADHAAR', 'GOVERNMENT_ID']);
    handledCheckTypes.addAll(['IDENTITY', 'AADHAAR', 'GOVERNMENT_ID']);
    if (idCheck != null) {
      items.add(
        _CheckDisplayItem(
          checkType: idCheck.checkType,
          title: '2. Identity Proof (Aadhaar)',
          status: idCheck.status,
          subtitle: _subtitleForCheck(idCheck),
          remarks: idCheck.effectiveRemark,
          rejectionCode: idCheck.rejectionCode,
          recheckRequestedAt: idCheck.formattedRecheckDate,
          isTerminal: idCheck.terminal,
          isReverificationRequested:
              idCheck.isReverificationRequested ||
              idCheck.isExplicitRecheckInReview,
          canResubmit: idCheck.isActionable,
          latestDocument: idCheck.latestDocument,
        ),
      );
    } else {
      items.add(
        const _CheckDisplayItem(
          checkType: 'IDENTITY',
          title: '2. Identity Proof (Aadhaar)',
          status: 'NOT_SUBMITTED',
          subtitle: 'Not submitted. Tap to upload document.',
          canResubmit: true,
        ),
      );
    }

    // 3. Residential Address Proof
    final addrCheck = findServerCheck(['ADDRESS', 'RESIDENTIAL_ADDRESS']);
    handledCheckTypes.addAll(['ADDRESS', 'RESIDENTIAL_ADDRESS']);
    if (addrCheck != null) {
      items.add(
        _CheckDisplayItem(
          checkType: addrCheck.checkType,
          title: '3. Residential Address Proof',
          status: addrCheck.status,
          subtitle: _subtitleForCheck(addrCheck),
          remarks: addrCheck.effectiveRemark,
          rejectionCode: addrCheck.rejectionCode,
          recheckRequestedAt: addrCheck.formattedRecheckDate,
          isTerminal: addrCheck.terminal,
          isReverificationRequested:
              addrCheck.isReverificationRequested ||
              addrCheck.isExplicitRecheckInReview,
          canResubmit: addrCheck.isActionable,
          latestDocument: addrCheck.latestDocument,
        ),
      );
    } else {
      items.add(
        const _CheckDisplayItem(
          checkType: 'ADDRESS',
          title: '3. Residential Address Proof',
          status: 'NOT_SUBMITTED',
          subtitle: 'Not submitted. Tap to upload document.',
          canResubmit: true,
        ),
      );
    }

    // 4. Criminal Self-Declaration
    final crimCheck = findServerCheck([
      'POLICE_VERIFICATION',
      'POLICE',
      'CRIMINAL_DECLARATION',
    ]);
    handledCheckTypes.addAll([
      'POLICE_VERIFICATION',
      'POLICE',
      'CRIMINAL_DECLARATION',
    ]);
    if (crimCheck != null) {
      items.add(
        _CheckDisplayItem(
          checkType: crimCheck.checkType,
          title: '4. Criminal Self-Declaration',
          status: crimCheck.status,
          subtitle: _subtitleForCheck(crimCheck),
          remarks: crimCheck.effectiveRemark,
          rejectionCode: crimCheck.rejectionCode,
          recheckRequestedAt: crimCheck.formattedRecheckDate,
          isTerminal: crimCheck.terminal,
          isReverificationRequested:
              crimCheck.isReverificationRequested ||
              crimCheck.isExplicitRecheckInReview,
          canResubmit: crimCheck.isActionable,
          latestDocument: crimCheck.latestDocument,
        ),
      );
    } else {
      items.add(
        const _CheckDisplayItem(
          checkType: 'POLICE_VERIFICATION',
          title: '4. Criminal Self-Declaration',
          status: 'NOT_SUBMITTED',
          subtitle: 'Self-declaration & clearance document not submitted.',
          canResubmit: true,
        ),
      );
    }

    // 5. Skill Certificate / License (Single Consolidated Item)
    final skillCheck = findServerCheck([
      'SKILL_CERTIFICATE',
      'SKILL',
      'LICENSE',
    ]);
    handledCheckTypes.addAll([
      'SKILL_CERTIFICATE',
      'SKILL',
      'LICENSE',
    ]);
    if (skillCheck != null) {
      items.add(
        _CheckDisplayItem(
          checkType: skillCheck.checkType,
          title: '5. Skill Certificate / License',
          status: skillCheck.status,
          subtitle: _subtitleForCheck(skillCheck),
          remarks: skillCheck.effectiveRemark,
          rejectionCode: skillCheck.rejectionCode,
          recheckRequestedAt: skillCheck.formattedRecheckDate,
          isTerminal: skillCheck.terminal,
          isReverificationRequested:
              skillCheck.isReverificationRequested ||
              skillCheck.isExplicitRecheckInReview,
          canResubmit: skillCheck.isActionable,
          latestDocument: skillCheck.latestDocument,
        ),
      );
    } else {
      final hasSkillDocInDraft =
          draft?['skillCertificateBytes'] != null ||
          draft?['skillCertificateMeta'] != null ||
          draft?['isSkillUploaded'] == true ||
          draft?['skillCertPath'] != null;
      items.add(
        _CheckDisplayItem(
          checkType: 'SKILL_CERTIFICATE',
          title: '5. Skill Certificate / License',
          status: hasSkillDocInDraft ? 'PENDING_BACKEND' : 'NOT_SUBMITTED',
          subtitle: hasSkillDocInDraft
              ? 'Submitted in onboarding — Pending backend verification queue support'
              : 'Optional supporting certificate — Not required for initial matching',
          isNeutralUnavailable: true,
          canResubmit: !hasSkillDocInDraft,
        ),
      );
    }

    // 6. Prior Employee Reference
    final refCheck = findServerCheck([
      'PREVIOUS_EMPLOYMENT',
      'EMPLOYMENT',
      'REFERENCE',
      'REFERENCES',
      'PRIOR_REFERENCE',
      'EXPERIENCE_LETTER',
    ]);
    handledCheckTypes.addAll([
      'PREVIOUS_EMPLOYMENT',
      'EMPLOYMENT',
      'REFERENCE',
      'REFERENCES',
      'PRIOR_REFERENCE',
      'EXPERIENCE_LETTER',
    ]);
    if (refCheck != null) {
      items.add(
        _CheckDisplayItem(
          checkType: refCheck.checkType,
          title: '6. Prior Employee Reference',
          status: refCheck.status,
          subtitle: _subtitleForCheck(refCheck),
          remarks: refCheck.effectiveRemark,
          rejectionCode: refCheck.rejectionCode,
          recheckRequestedAt: refCheck.formattedRecheckDate,
          isTerminal: refCheck.terminal,
          isReverificationRequested:
              refCheck.isReverificationRequested ||
              refCheck.isExplicitRecheckInReview,
          canResubmit: refCheck.isActionable,
          latestDocument: refCheck.latestDocument,
        ),
      );
    } else {
      final prevEmp = profile?.previousEmployer;
      final hasEmployer = prevEmp != null &&
          (prevEmp.name.trim().isNotEmpty || prevEmp.mobile.trim().isNotEmpty);
      final hasDraftRef = draft?['isExperienceLetterUploaded'] == true ||
          draft?['isReferenceUploaded'] == true ||
          draft?['referenceLetterPath'] != null;
      final isSubmittedRef = hasEmployer || hasDraftRef;
      items.add(
        _CheckDisplayItem(
          checkType: 'PREVIOUS_EMPLOYMENT',
          title: '6. Prior Employee Reference',
          status: isSubmittedRef ? 'SUBMITTED' : 'NOT_SUBMITTED',
          subtitle: isSubmittedRef
              ? 'Reference document submitted — Pending verification review'
              : 'Not submitted. Tap to provide reference details.',
          canResubmit: !isSubmittedRef,
        ),
      );
    }

    // Additional backend checks (e.g. EMERGENCY_CONTACT)
    for (final c in serverChecks) {
      final normType = c.checkType.toUpperCase();
      if (!handledCheckTypes.contains(normType)) {
        handledCheckTypes.add(normType);
        items.add(
          _CheckDisplayItem(
            checkType: c.checkType,
            title: _titleForCheck(c.checkType),
            status: c.status,
            subtitle: _subtitleForCheck(c),
            remarks: c.effectiveRemark,
            rejectionCode: c.rejectionCode,
            recheckRequestedAt: c.formattedRecheckDate,
            isTerminal: c.terminal,
            isReverificationRequested:
                c.isReverificationRequested || c.isExplicitRecheckInReview,
            canResubmit: c.isActionable,
            latestDocument: c.latestDocument,
          ),
        );
      }
    }

    // Deduplicate any items by title so no check is ever rendered twice
    final uniqueItems = <_CheckDisplayItem>[];
    final seenTitles = <String>{};
    for (final item in items) {
      if (seenTitles.add(item.title.trim().toLowerCase())) {
        uniqueItems.add(item);
      }
    }

    return uniqueItems;
  }

  @override
  Widget build(BuildContext context) {
    final obState = ref.watch(onboardingStateProvider);
    final status = obState.verificationStatus;
    final appStatus = status?.applicationStatus?.toUpperCase();
    final isLive = appStatus == 'ACTIVE';
    final isAwaitingActivation = appStatus == 'VERIFIED';
    final isActionRequired = appStatus == 'ACTION_REQUIRED';
    final isRejectedOverall = appStatus == 'REJECTED';
    final isVerifiedFallback = status?.isVerified ?? false;

    final rawAppRef =
        status?.applicationReference ?? obState.profile?.applicationReference;
    final bool isSubmitted = obState.profile?.onboardingStatus == 'SUBMITTED';
    final String workerRef;
    final bool hasAppRef;

    if (rawAppRef != null && rawAppRef.trim().isNotEmpty) {
      workerRef = DisplayFormatters.formatApplicationReference(rawAppRef);
      hasAppRef = true;
    } else if (isSubmitted && obState.profile?.id != null) {
      workerRef = DisplayFormatters.formatApplicationReference(
        obState.profile!.id,
      );
      hasAppRef = true;
    } else {
      workerRef = 'Pending Submission';
      hasAppRef = false;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textNavy,
          ),
          tooltip: 'Back',
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).maybePop();
            } else if (isLive) {
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil(RouteNames.home, (r) => false);
            } else {
              Navigator.of(
                context,
              ).pushReplacementNamed(RouteNames.kycSuccess);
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
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: RichText(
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
                      TextSpan(
                        text: ' Partner',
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
        actions: [
          IconButton(
            key: const Key('appBarRefreshButton'),
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  )
                : const Icon(Icons.refresh_rounded, color: AppColors.primary),
            tooltip: 'Refresh Status',
            onPressed: _isRefreshing ? null : _handleRefresh,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.textMuted),
            tooltip: 'Log Out',
            onPressed: () async {
              await ref.read(authStateProvider.notifier).logout();
              if (context.mounted) {
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil(RouteNames.login, (r) => false);
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Status Badge (Figma: CHECKING / VERIFIED / ACTION REQUIRED / LIVE FOR WORK)
              Builder(
                builder: (context) {
                  final anyRejected =
                      status?.actionableReverificationChecks.isNotEmpty ??
                      false;
                  final isActionNeeded = isActionRequired || anyRejected;

                  final Color badgeBg;
                  final Color badgeBorder;
                  final Color badgeColor;
                  final String badgeText;
                  final IconData badgeIcon;

                  if (isLive) {
                    badgeBg = AppColors.successLight;
                    badgeBorder = AppColors.success.withAlpha(80);
                    badgeColor = AppColors.success;
                    badgeText = 'LIVE FOR WORK';
                    badgeIcon = Icons.check_circle_rounded;
                  } else if (isAwaitingActivation) {
                    badgeBg = const Color(0xFFEFF4FF);
                    badgeBorder = AppColors.primary.withAlpha(80);
                    badgeColor = AppColors.primary;
                    badgeText = 'VERIFIED • AWAITING ACTIVATION';
                    badgeIcon = Icons.hourglass_top_rounded;
                  } else if (isRejectedOverall) {
                    badgeBg = AppColors.errorLight;
                    badgeBorder = AppColors.error.withAlpha(80);
                    badgeColor = AppColors.error;
                    badgeText = 'APPLICATION REJECTED';
                    badgeIcon = Icons.cancel_outlined;
                  } else if (isActionNeeded) {
                    badgeBg = AppColors.errorLight;
                    badgeBorder = AppColors.error.withAlpha(80);
                    badgeColor = AppColors.error;
                    badgeText = 'NEEDS ACTION';
                    badgeIcon = Icons.error_outline_rounded;
                  } else if (isVerifiedFallback) {
                    badgeBg = AppColors.successLight;
                    badgeBorder = AppColors.success.withAlpha(80);
                    badgeColor = AppColors.success;
                    badgeText = 'VERIFIED PARTNER';
                    badgeIcon = Icons.check_circle_rounded;
                  } else {
                    badgeBg = AppColors.warningLight;
                    badgeBorder = AppColors.warning.withAlpha(80);
                    badgeColor = AppColors.warning;
                    badgeText = 'UNDER REVIEW';
                    badgeIcon = Icons.hourglass_top_rounded;
                  }

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(color: badgeBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(badgeIcon, size: 14, color: badgeColor),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            badgeText,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: badgeColor,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // Title & Subtitle
              Builder(
                builder: (context) {
                  final anyRejected =
                      status?.actionableReverificationChecks.isNotEmpty ??
                      false;
                  final isActionNeeded = isActionRequired || anyRejected;

                  final String titleText;
                  final String subtitleText;

                  if (isLive) {
                    titleText = 'Profile Live for Work!';
                    subtitleText =
                        'Congratulations! Your profile is activated and live for household bookings across Hyderabad.';
                  } else if (isAwaitingActivation) {
                    titleText = 'Verification Completed!';
                    subtitleText =
                        'All documents and vetting checks are approved. Operations is conducting final sign-off to activate your profile.';
                  } else if (isRejectedOverall) {
                    titleText = 'Application Rejected';
                    subtitleText =
                        'Your application has been reviewed and rejected. Please contact support if you have questions.';
                  } else if (isActionNeeded) {
                    titleText = 'Action Required on Documents';
                    subtitleText =
                        'One or more submitted documents require correction. Please review reviewer remarks and resubmit.';
                  } else if (isVerifiedFallback) {
                    titleText = 'Verification Approved!';
                    subtitleText =
                        'Your verification checks have been approved. You are ready to start receiving work.';
                  } else {
                    titleText = 'Verification Status';
                    subtitleText =
                        'Your submitted details and documents are currently being checked by the SevaNest team.';
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titleText,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textHeadline,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitleText,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textBody,
                          height: 1.4,
                        ),
                      ),
                      if (isLive && isActionNeeded) ...[
                        const SizedBox(height: 12),
                        Builder(
                          builder: (context) {
                            final reopenedChecks =
                                status?.actionableReverificationChecks ??
                                const [];
                            final primaryCheck = reopenedChecks.firstOrNull;
                            final docTitle = primaryCheck?.displayCheckType ??
                                'Verification Document';
                            final reqDate = primaryCheck?.formattedRecheckDate;
                            final remarks =
                                primaryCheck?.effectiveRemark.trim() ?? '';
                            return Container(
                              key: const Key('activeReverificationCallout'),
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFF59E0B),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.assignment_late_outlined,
                                        color: Color(0xFFB45309),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          reopenedChecks.length == 1
                                              ? 'Action Required – Re-verification ($docTitle)'
                                              : 'Action Required – Document Re-verification',
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF92400E),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    remarks.isNotEmpty
                                        ? remarks
                                        : 'Your account remains active while Operations requested an updated document submission.',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF78350F),
                                      height: 1.35,
                                    ),
                                  ),
                                  if (reqDate != null && reqDate.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Requested on: $reqDate',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      key: const Key(
                                        'activeReverificationUploadBtn',
                                      ),
                                      onPressed: () async {
                                        if (reopenedChecks.length == 1 &&
                                            primaryCheck != null) {
                                          await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  ResubmitDocumentScreen(
                                                checkType:
                                                    primaryCheck.checkType,
                                                checkTitle: primaryCheck
                                                    .displayCheckType,
                                                reviewerRemarks:
                                                    primaryCheck.effectiveRemark,
                                                rejectionCode:
                                                    primaryCheck.rejectionCode,
                                                isTerminal:
                                                    primaryCheck.terminal,
                                              ),
                                            ),
                                          );
                                          if (context.mounted) {
                                            await ref
                                                .read(
                                                  onboardingStateProvider
                                                      .notifier,
                                                )
                                                .loadInitialProgress(
                                                  silent: true,
                                                );
                                          }
                                        } else {
                                          await Navigator.of(
                                            context,
                                          ).pushNamed(RouteNames.documents);
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFFB45309,
                                        ),
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: const Icon(
                                        Icons.upload_file_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        reopenedChecks.length == 1
                                            ? 'Upload $docTitle'
                                            : 'View Documents Requiring Action',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),

              // Info Notification Banner (Figma)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryBgTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryAccentPill),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Submissions are checked in the order received. Uploaded does not mean verified. You will receive an SMS text message and app notification once the check is finished.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textHeadline,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Application Reference Card (Figma) - Responsive without overflow
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(5),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Flexible(
                          child: Text(
                            'APPLICATION REFERENCE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                              letterSpacing: 0.6,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: hasAppRef
                                ? AppColors.primarySurface
                                : AppColors.borderLight.withAlpha(120),
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                hasAppRef
                                    ? Icons.lock_outline
                                    : Icons.pending_outlined,
                                size: 11,
                                color: hasAppRef
                                    ? AppColors.primaryDark
                                    : AppColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                hasAppRef ? 'Secured' : 'Draft',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: hasAppRef
                                      ? AppColors.primaryDark
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              workerRef,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: hasAppRef
                                    ? AppColors.textHeadline
                                    : AppColors.textMuted,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        if (hasAppRef) ...[
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: workerRef));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Reference copied to clipboard',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 14),
                            label: const Text('Copy'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Matching Eligibility Card (Admin Portal Mirror)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isLive
                      ? AppColors.successLight
                      : (isAwaitingActivation
                            ? const Color(0xFFEFF4FF)
                            : (isRejectedOverall
                                  ? AppColors.errorLight
                                  : const Color(0xFFFFFBEB))),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isLive
                        ? AppColors.success.withAlpha(80)
                        : (isAwaitingActivation
                              ? AppColors.primary.withAlpha(80)
                              : (isRejectedOverall
                                    ? AppColors.error.withAlpha(80)
                                    : const Color(0xFFFDE68A))),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isLive
                          ? Icons.verified_user_rounded
                          : (isAwaitingActivation
                                ? Icons.hourglass_top_rounded
                                : (isRejectedOverall
                                      ? Icons.cancel_outlined
                                      : Icons.access_time_rounded)),
                      size: 20,
                      color: isLive
                          ? AppColors.success
                          : (isAwaitingActivation
                                ? AppColors.primary
                                : (isRejectedOverall
                                      ? AppColors.error
                                      : const Color(0xFFB45309))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: isLive
                                  ? 'Matching Eligibility: ELIGIBLE (Live for Work) • '
                                  : (isAwaitingActivation
                                        ? 'Matching Eligibility: PENDING ACTIVATION • '
                                        : (isRejectedOverall
                                              ? 'Matching Eligibility: DISQUALIFIED / REJECTED • '
                                              : 'Matching Eligibility: NOT ELIGIBLE (Pending Verification) • ')),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isLive
                                    ? AppColors.textNavy
                                    : (isAwaitingActivation
                                          ? AppColors.primaryDark
                                          : (isRejectedOverall
                                                ? AppColors.error
                                                : const Color(0xFF92400E))),
                              ),
                            ),
                            TextSpan(
                              text: isLive
                                  ? 'All required checks and operations sign-off completed. Your profile is live for household matching across Hyderabad.'
                                  : (isAwaitingActivation
                                        ? 'All checks approved. Account is awaiting Operations sign-off and activation before appearing in household searches.'
                                        : (isRejectedOverall
                                              ? ((status?.applicationRejection?.reason ?? '').isNotEmpty
                                                    ? 'Application rejected by compliance operations: ${status!.applicationRejection!.reason} You are not eligible for matching.'
                                                    : 'Application has been rejected by compliance operations. You are not eligible for matching.')
                                              : 'A worker must not be considered fully verified or eligible for matching until every required verification check is approved by an authorized Verification Executive.')),
                              style: TextStyle(
                                fontSize: 12,
                                color: isLive
                                    ? AppColors.textBody
                                    : (isAwaitingActivation
                                          ? AppColors.textBody
                                          : (isRejectedOverall
                                                ? AppColors.error
                                                : const Color(0xFF92400E))),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 6-Point Trust & Verification Status Header (Admin Portal Mirror)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    '6-Point Trust & Verification Status',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '1 Onboarding Pre-Check + 5 Operations Vetting Checks',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Builder(
                builder: (context) {
                  if ((obState.isLoading || _isRefreshing) && status == null) {
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }

                  final displayChecks = _buildAllVerificationChecks(
                    status: status,
                    profile: obState.profile,
                    draft: obState.draftData,
                  );

                  return Column(
                    children: displayChecks.map((item) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _CheckItemTile(
                          title: item.title,
                          subtitle: item.subtitle,
                          status: item.status,
                          isTerminal: item.isTerminal,
                          isReverificationRequested:
                              item.isReverificationRequested,
                          isNeutralUnavailable: item.isNeutralUnavailable,
                          onViewDocument: (item.latestDocument?.fileUrl != null &&
                                  item.latestDocument!.fileUrl!.trim().isNotEmpty)
                              ? () => DocumentPreviewHelper.openPreview(
                                    context,
                                    title: item.title,
                                    doc: item.latestDocument!,
                                  )
                              : null,
                          onTap: item.canResubmit
                              ? () async {
                                  if (item.checkType == 'SKILL_CERTIFICATE' &&
                                      item.status == 'PENDING_BACKEND') {
                                    await showDialog(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Row(
                                          children: [
                                            Icon(
                                              Icons.workspace_premium_rounded,
                                              color: AppColors.primary,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              'Skill Certificate / License',
                                              style: TextStyle(fontSize: 16),
                                            ),
                                          ],
                                        ),
                                        content: const Text(
                                          'Your skill certificate has been recorded. Formal license verification queue integration is being rolled out by the operations team. It will update automatically once reviewed.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            height: 1.4,
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text('OK'),
                                          ),
                                        ],
                                      ),
                                    );
                                  } else {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ResubmitDocumentScreen(
                                          checkType: item.checkType,
                                          checkTitle: item.title,
                                          reviewerRemarks: item.remarks,
                                          rejectionCode: item.rejectionCode,
                                          isTerminal: item.isTerminal,
                                        ),
                                      ),
                                    );
                                    if (mounted) {
                                      await ref
                                          .read(
                                            onboardingStateProvider.notifier,
                                          )
                                          .loadInitialProgress(silent: true);
                                    }
                                  }
                                }
                              : null,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 24),

              // What Happens Next Tracker (Figma - Dynamic Status Driven)
              Builder(
                builder: (context) {
                  final checks = status?.checks ?? [];
                  final hasChecks = checks.isNotEmpty;
                  final allApproved =
                      hasChecks && checks.every((c) => c.isApproved);
                  final anyRejected = checks.any(
                    (c) => c.requiresWorkerReverification,
                  );
                  final anyNotSubmitted = checks.any(
                    (c) => c.status.toUpperCase() == 'NOT_SUBMITTED',
                  );

                  final step1Done =
                      (isLive ||
                          isAwaitingActivation ||
                          isVerifiedFallback ||
                          allApproved) &&
                      !anyRejected &&
                      !anyNotSubmitted;
                  final step1ActionReq =
                      !step1Done && (isActionRequired || anyRejected);
                  final step1Active = !step1Done && !step1ActionReq;

                  final step1Desc = step1Done
                      ? 'Completed and verified by operations'
                      : (anyRejected
                            ? (isLive
                                  ? 'Action required: post-approval document re-verification requested. Tap to upload.'
                                  : 'Action required: 1 or more documents need attention. Tap to resubmit.')
                            : (anyNotSubmitted
                                  ? 'Action required: please submit missing documents.'
                                  : 'In progress (typically 24-48 hrs)'));

                  final step2Done =
                      isLive || (isVerifiedFallback && !isAwaitingActivation);
                  final step2Active =
                      !step2Done && (isAwaitingActivation || step1Done);
                  final step2Desc = step2Done
                      ? 'Profile activated for Hyderabad bookings'
                      : (step2Active
                            ? 'Operations sign-off & activation in progress'
                            : 'Pending document check completion');

                  final step3Done =
                      isLive || (isVerifiedFallback && !isAwaitingActivation);
                  final step3Active = step3Done;
                  final step3Desc = step3Done
                      ? 'Direct matches active in your preferred Hyderabad clusters'
                      : 'Available once profile is activated';

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'What happens next?',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textHeadline,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _TimelineStep(
                          stepNumber: 1,
                          title: 'Document Check',
                          description: step1Desc,
                          isCompleted: step1Done,
                          isActive: step1Active,
                          isActionRequired: step1ActionReq,
                        ),
                        _TimelineStep(
                          stepNumber: 2,
                          title: 'Profile Activation',
                          description: step2Desc,
                          isCompleted: step2Done,
                          isActive: step2Active,
                        ),
                        _TimelineStep(
                          stepNumber: 3,
                          title: 'Start Receiving Work',
                          description: step3Desc,
                          isCompleted: step3Done,
                          isActive: step3Active,
                          isLast: true,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              // Primary Actions
              if (isLive || (isVerifiedFallback && !isAwaitingActivation))
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(
                        context,
                      ).pushNamedAndRemoveUntil(RouteNames.home, (r) => false);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Go to Jobs & Home',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 16),
                      ],
                    ),
                  ),
                )
              else ...[
                Builder(
                  builder: (context) {
                    final anyRejected =
                        status?.checks.any(
                          (c) => c.requiresWorkerReverification,
                        ) ??
                        false;
                    final anyNotSubmitted =
                        status?.checks.any(
                          (c) => c.status.toUpperCase() == 'NOT_SUBMITTED',
                        ) ??
                        false;
                    final isActionNeeded = isActionRequired || anyRejected;
                    final hasDisqualifiedOnly =
                        (status?.checks.any(
                              (c) => c.terminal,
                            ) ??
                            false) &&
                        !anyRejected;

                    return Column(
                      children: [
                        if (isAwaitingActivation)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF4FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.primary.withAlpha(80),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Prerequisites verified: Criminal self-declaration, service category, and service area saved. Operations sign-off is underway.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textHeadline,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            key: const Key('checkStatusAgainButton'),
                            onPressed: _isRefreshing ? null : _handleRefresh,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: _isRefreshing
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
                                      Icon(Icons.refresh_rounded, size: 18),
                                      SizedBox(width: 8),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            'Check status again',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        if (!hasDisqualifiedOnly &&
                            (isActionNeeded || anyNotSubmitted)) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(
                                  context,
                                ).pushNamed(RouteNames.documents);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(
                                  color: AppColors.primary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(
                                Icons.upload_file_rounded,
                                size: 18,
                              ),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  anyRejected
                                      ? 'Resubmit Rejected Documents'
                                      : 'Submit Pending Documents',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
              const SizedBox(height: 24),

              // Need Help / Support Callout (Figma)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryBgTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryAccentPill),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.support_agent_rounded,
                      size: 24,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Need help? Contact SevaNest Support',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textHeadline,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Available in Telugu, Hindi & English (9 AM - 7 PM)',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed(RouteNames.support);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text(
                        'Help',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.stepNumber,
    required this.title,
    required this.description,
    required this.isCompleted,
    required this.isActive,
    this.isActionRequired = false,
    this.isLast = false,
  });

  final int stepNumber;
  final String title;
  final String description;
  final bool isCompleted;
  final bool isActive;
  final bool isActionRequired;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final circleColor = isActionRequired
        ? AppColors.error
        : (isCompleted
              ? AppColors.success
              : (isActive ? AppColors.primary : AppColors.borderLight));

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: circleColor,
                ),
                child: Center(
                  child: isActionRequired
                      ? const Icon(
                          Icons.priority_high,
                          size: 14,
                          color: Colors.white,
                        )
                      : (isCompleted
                            ? const Icon(
                                Icons.check,
                                size: 14,
                                color: Colors.white,
                              )
                            : Text(
                                '$stepNumber',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: (isActive || isActionRequired)
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                              )),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isCompleted
                        ? AppColors.success
                        : AppColors.borderLight,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isActionRequired
                          ? AppColors.error
                          : (isCompleted || isActive
                                ? AppColors.textHeadline
                                : AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11,
                      color: isActionRequired
                          ? AppColors.error
                          : AppColors.textSecondary,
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

class _CheckDisplayItem {
  final String checkType;
  final String title;
  final String status;
  final String subtitle;
  final String? remarks;
  final String? rejectionCode;
  final String? recheckRequestedAt;
  final bool isTerminal;
  final bool isReverificationRequested;
  final bool canResubmit;
  final bool isNeutralUnavailable;
  final DocumentViewModel? latestDocument;

  const _CheckDisplayItem({
    required this.checkType,
    required this.title,
    required this.status,
    required this.subtitle,
    this.remarks,
    this.rejectionCode,
    this.recheckRequestedAt,
    this.isTerminal = false,
    this.isReverificationRequested = false,
    this.canResubmit = false,
    this.isNeutralUnavailable = false,
    this.latestDocument,
  });
}

class _CheckItemTile extends StatelessWidget {
  const _CheckItemTile({
    required this.title,
    required this.subtitle,
    required this.status,
    this.isTerminal = false,
    this.isReverificationRequested = false,
    this.isNeutralUnavailable = false,
    this.onTap,
    this.onViewDocument,
  });

  final String title;
  final String subtitle;
  final String status;
  final bool isTerminal;
  final bool isReverificationRequested;
  final bool isNeutralUnavailable;
  final VoidCallback? onTap;
  final VoidCallback? onViewDocument;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toUpperCase();
    final isDone = normalized == 'APPROVED' || normalized == 'VERIFIED';
    final isFailed = normalized == 'FAILED';
    final isRejected =
        normalized == 'REJECTED' || normalized == 'ACTION_REQUIRED' || isFailed;
    final isNotSubmitted = normalized == 'NOT_SUBMITTED';
    final isSubmitted = normalized == 'SUBMITTED';
    final isPending = normalized == 'PENDING';
    final isRecheck =
        isReverificationRequested ||
        normalized == 'RECHECK_DUE' ||
        normalized == 'REVERIFICATION_REQUESTED' ||
        normalized == 'RESUBMISSION_REQUIRED' ||
        normalized == 'CHANGES_REQUESTED' ||
        normalized == 'CORRECTION_REQUIRED' ||
        normalized == 'REOPENED';
    final isUnderReview = normalized == 'IN_REVIEW' && !isRecheck;
    final isPendingBackend =
        normalized == 'PENDING_BACKEND' || isNeutralUnavailable;

    final Color chipColor;
    final Color chipBg;
    final IconData statusIcon;
    final String displayLabel;

    if (isTerminal) {
      chipColor = AppColors.error;
      chipBg = AppColors.errorLight;
      statusIcon = Icons.block_rounded;
      displayLabel = 'Disqualified';
    } else if (isDone) {
      chipColor = AppColors.success;
      chipBg = AppColors.successLight;
      statusIcon = Icons.check_circle_rounded;
      displayLabel = (normalized == 'VERIFIED') ? 'Verified' : 'Approved';
    } else if (isFailed) {
      chipColor = AppColors.error;
      chipBg = AppColors.errorLight;
      statusIcon = Icons.cancel_outlined;
      displayLabel = 'Failed';
    } else if (isRejected) {
      chipColor = AppColors.error;
      chipBg = AppColors.errorLight;
      statusIcon = Icons.error_outline_rounded;
      displayLabel = 'Action Required';
    } else if (isPending) {
      chipColor = const Color(0xFFB45309);
      chipBg = const Color(0xFFFEF3C7);
      statusIcon = Icons.hourglass_top_rounded;
      displayLabel = 'Pending';
    } else if (isUnderReview) {
      chipColor = const Color(0xFFB45309);
      chipBg = const Color(0xFFFEF3C7);
      statusIcon = Icons.pending_actions_rounded;
      displayLabel = 'Under Review';
    } else if (isSubmitted) {
      chipColor = AppColors.info;
      chipBg = AppColors.infoLight;
      statusIcon = Icons.hourglass_top_rounded;
      displayLabel = 'Submitted';
    } else if (isPendingBackend) {
      chipColor = const Color(0xFF475569);
      chipBg = const Color(0xFFF1F5F9);
      statusIcon = Icons.schedule_rounded;
      displayLabel = 'Pending Queue';
    } else if (isNotSubmitted) {
      chipColor = AppColors.warning;
      chipBg = AppColors.warningLight;
      statusIcon = Icons.schedule_rounded;
      displayLabel = 'Not Submitted';
    } else if (isRecheck) {
      chipColor = const Color(0xFF93000A);
      chipBg = const Color(0xFFFFDAD6);
      statusIcon = Icons.update_rounded;
      displayLabel = 'Action Required – Re-verification';
    } else {
      chipColor = AppColors.textMuted;
      chipBg = AppColors.borderLight;
      statusIcon = Icons.help_outline_rounded;
      displayLabel = 'Status Unavailable';
    }

    return InkWell(
      onTap: isTerminal ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: (isRejected || isTerminal)
                ? AppColors.error.withAlpha(80)
                : AppColors.borderLight,
          ),
        ),
        child: Row(
          children: [
            Icon(statusIcon, size: 20, color: chipColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: (isRejected || isTerminal)
                          ? AppColors.error
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 116),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  displayLabel,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: chipColor,
                  ),
                ),
              ),
            ),
            if (onViewDocument != null) ...[
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(
                  Icons.visibility_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                tooltip: 'View Document',
                visualDensity: VisualDensity.compact,
                onPressed: onViewDocument,
              ),
            ],
            if (onTap != null && !isDone && !isTerminal) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: AppColors.textMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
