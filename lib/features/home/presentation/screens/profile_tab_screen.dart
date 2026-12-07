import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/charge_basis.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/auth/presentation/state/auth_state.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/state/notifications_state.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/about_screen.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/account_deletion_screen.dart';
import 'package:sevanest_worker_app/features/profile/presentation/screens/documents_verification_screen.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/screens/ratings_received_screen.dart';
import 'package:sevanest_worker_app/features/ratings/presentation/state/ratings_state.dart';
import 'package:sevanest_worker_app/features/safety/presentation/screens/safety_blocked_users_screen.dart';
import 'package:sevanest_worker_app/features/support/data/repositories/support_repository_impl.dart';
import 'package:sevanest_worker_app/features/work_profile/data/models/work_profile_model.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/screens/work_profile_screen.dart';
import 'package:sevanest_worker_app/features/work_profile/presentation/state/work_profile_state.dart';

class ProfileTabScreen extends ConsumerStatefulWidget {
  const ProfileTabScreen({super.key});

  @override
  ConsumerState<ProfileTabScreen> createState() => _ProfileTabScreenState();
}

class _ProfileTabScreenState extends ConsumerState<ProfileTabScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(workProfileStateProvider.notifier).loadData();
      ref.read(onboardingStateProvider.notifier).loadInitialProgress();
      ref.read(ratingsStateProvider.notifier).loadRatings();
      ref.read(workBookingStateProvider.notifier).loadBookings();
      ref.read(notificationsStateProvider.notifier).refreshUnreadCount();
    });
  }

  @override
  Widget build(BuildContext context) {
    final workProfileState = ref.watch(workProfileStateProvider);
    final workProfile = workProfileState.profile;
    final obState = ref.watch(onboardingStateProvider);
    final obProfile = obState.profile;
    final ratingsState = ref.watch(ratingsStateProvider);
    final summary = ratingsState.summary;
    final bookingState = ref.watch(workBookingStateProvider);
    final unreadNotifs = ref.watch(
      notificationsStateProvider.select((s) => s.unreadCount),
    );

    final displayName = workProfile.name.isNotEmpty
        ? workProfile.name
        : (obProfile?.name.isNotEmpty == true ? obProfile!.name : 'Worker');

    final refId = obProfile?.applicationReference?.isNotEmpty == true
        ? obProfile!.applicationReference!
        : DisplayFormatters.formatApplicationReference(obProfile?.id);

    String joinedDate = '2024';
    final dateStr = obProfile?.createdAt ?? workProfile.createdAt;
    if (dateStr != null && dateStr.isNotEmpty) {
      try {
        final dt = DateTime.parse(dateStr);
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        joinedDate = '${months[dt.month - 1]} ${dt.year}';
      } catch (_) {}
    }
    final workerSubtitle = '$refId • Joined $joinedDate';

    final appStatus = obState.verificationStatus?.applicationStatus
        ?.toUpperCase();
    final isExplicitlyActive = appStatus == 'ACTIVE';
    final reopenedChecks =
        obState.verificationStatus?.actionableReverificationChecks ?? const [];
    final isActionReq =
        appStatus == 'ACTION_REQUIRED' ||
        obProfile?.status == 'ACTION_REQUIRED' ||
        (!isExplicitlyActive &&
            (obState.verificationStatus?.hasActionableReverification ?? false));
    final isVerified =
        !isActionReq &&
        (isExplicitlyActive ||
            appStatus == 'VERIFIED' ||
            obProfile?.status == 'ACTIVE' ||
            obProfile?.status == 'VERIFIED');
    final isUnderReview =
        !isActionReq &&
        !isVerified &&
        (appStatus == 'UNDER_REVIEW' ||
            obProfile?.status == 'IN_REVIEW' ||
            obProfile?.status == 'UNDER_REVIEW');
    final verificationLabel = isActionReq
        ? 'Action Required'
        : (isVerified
              ? 'Verified'
              : (isUnderReview ? 'Under Review' : 'Pending'));

    final List<String> categoriesList = workProfile.categoryNames.isNotEmpty
        ? workProfile.categoryNames
        : (obProfile?.categoryIds.isNotEmpty == true
              ? obProfile!.categoryIds
              : []);

    final completedBookings = bookingState.bookings
        .where((b) => b.isCompleted)
        .length;
    final shiftsDoneStr = '$completedBookings';

    final ratingStr = summary.totalReviews > 0
        ? '${summary.overallScore.toStringAsFixed(1)} ★'
        : 'New ★';

    final onTimeStr =
        '${summary.punctualityPct > 0 ? summary.punctualityPct : (summary.totalReviews > 0 ? 99 : 100)}%';

    final ecName = obProfile?.emergencyContact?.name;
    final ecMobile = obProfile?.emergencyContact?.mobile;
    final String emergencyContactStr;
    if (ecName != null &&
        ecName.isNotEmpty &&
        ecMobile != null &&
        ecMobile.isNotEmpty) {
      emergencyContactStr = '$ecName • +91 $ecMobile';
    } else if (ecName != null && ecName.isNotEmpty) {
      emergencyContactStr = ecName;
    } else {
      emergencyContactStr = 'Not specified';
    }

    final ratingsSubtitle = summary.totalReviews > 0
        ? '${summary.overallScore.toStringAsFixed(1)} ★ (${summary.totalReviews} verified client reviews)'
        : 'No client reviews yet';

    final remotePhotoUrl = obState.photoUrl;
    final draftPhotoPath =
        (obState.draftData['profilePhotoPath'] as String?) ?? obState.photoPath;
    final hasLocalPhoto =
        draftPhotoPath != null &&
        draftPhotoPath.isNotEmpty &&
        File(draftPhotoPath).existsSync();

    Widget avatarImage;
    if (remotePhotoUrl != null && remotePhotoUrl.isNotEmpty) {
      avatarImage = Image.network(
        remotePhotoUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          if (hasLocalPhoto) {
            return Image.file(
              File(draftPhotoPath),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.person, size: 36, color: AppColors.primary),
            );
          }
          return const Icon(Icons.person, size: 36, color: AppColors.primary);
        },
      );
    } else if (hasLocalPhoto) {
      avatarImage = Image.file(
        File(draftPhotoPath),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.person, size: 36, color: AppColors.primary),
      );
    } else {
      avatarImage = const Icon(
        Icons.person,
        size: 36,
        color: AppColors.primary,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leading: (ModalRoute.of(context)?.canPop ?? false)
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: AppColors.textNavy,
                ),
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        titleSpacing: (ModalRoute.of(context)?.canPop ?? false) ? 0 : 8,
        title: Row(
          children: [
            Image.asset(
              'assets/images/sevanest_icon.png',
              width: 24,
              height: 24,
            ),
            const SizedBox(width: 6),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Worker Profile',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textNavy,
                    ),
                  ),
                  Text(
                    'Hyderabad Hub',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            child: TextButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Connecting to SevaNest Emergency Helpline (24x7)...',
                    ),
                    backgroundColor: AppColors.error,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(
                Icons.phone_in_talk_rounded,
                size: 13,
                color: Colors.white,
              ),
              label: Text(
                MediaQuery.sizeOf(context).width < 360 ? 'SOS' : 'SOS Help',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.error,
                minimumSize: const Size(44, 34),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9999),
                ),
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: Badge(
              isLabelVisible: unreadNotifs > 0,
              label: Text(
                unreadNotifs > 99 ? '99+' : '$unreadNotifs',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              backgroundColor: AppColors.error,
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.textNavy,
                size: 22,
              ),
            ),
            tooltip: 'Notifications',
            onPressed: () =>
                Navigator.of(context).pushNamed(RouteNames.notifications),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: const Icon(
              Icons.logout_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
            tooltip: 'Logout',
            onPressed: () => _confirmLogout(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Identity Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(6),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        InkWell(
                          key: const Key('profileAvatarTapTarget'),
                          onTap: () => _showPhotoOptionsDialog(
                            context,
                            remotePhotoUrl: remotePhotoUrl,
                            draftPhotoPath: draftPhotoPath,
                            hasLocalPhoto: hasLocalPhoto,
                          ),
                          borderRadius: BorderRadius.circular(32),
                          child: Container(
                            width: 64,
                            height: 64,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: AppColors.primarySurface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primaryAccentPill,
                                width: 2,
                              ),
                            ),
                            child: avatarImage,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    displayName,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textHeadline,
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(9999),
                                    onTap: () => Navigator.of(
                                      context,
                                    ).pushNamed(RouteNames.verificationStatus),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isVerified
                                            ? AppColors.primarySurface
                                            : AppColors.warningLight,
                                        borderRadius: BorderRadius.circular(
                                          9999,
                                        ),
                                        border: Border.all(
                                          color: isVerified
                                              ? AppColors.primaryAccentPill
                                              : AppColors.warning.withAlpha(80),
                                        ),
                                      ),
                                      child: Text(
                                        verificationLabel,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: isVerified
                                              ? AppColors.primary
                                              : AppColors.warningStrong,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                workerSubtitle,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              if (categoriesList.isNotEmpty)
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: categoriesList
                                      .map((cat) => _SkillPill(label: cat))
                                      .toList(),
                                )
                              else
                                const _SkillPill(
                                  label: 'Services Pending Setup',
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: AppColors.borderLight),
                    const SizedBox(height: 14),

                    // Metrics Strip
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Expanded(
                          child: _MetricCol(
                            title: 'Shifts Done',
                            value: shiftsDoneStr,
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => Navigator.of(
                              context,
                            ).pushNamed(RouteNames.ratings),
                            child: _MetricCol(title: 'Rating', value: ratingStr),
                          ),
                        ),
                        Expanded(
                          child: _MetricCol(
                            title: 'On-Time',
                            value: onTimeStr,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (reopenedChecks.isNotEmpty) ...[
                Builder(
                  builder: (context) {
                    final target = reopenedChecks.first;
                    final docTitle = target.displayCheckType;
                    final remarks = target.effectiveRemark.trim();
                    final reqDate = target.formattedRecheckDate;
                    return Container(
                      key: const Key('profileReverificationBanner'),
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFF59E0B)),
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
                                      ? 'Action Required – Re-verification: $docTitle'
                                      : 'Action Required – ${reopenedChecks.length} Documents',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (remarks.isNotEmpty || reqDate != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (remarks.isNotEmpty) remarks,
                                if (reqDate != null) 'Requested: $reqDate',
                              ].join(' • '),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF78350F),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFB45309),
                                foregroundColor: Colors.white,
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(
                                Icons.upload_file_rounded,
                                size: 15,
                              ),
                              label: Text(
                                reopenedChecks.length == 1
                                    ? 'Upload Updated $docTitle'
                                    : 'Review Documents',
                              ),
                              onPressed: () async {
                                if (reopenedChecks.length == 1) {
                                  await Navigator.of(context).pushNamed(
                                    RouteNames.resubmitDocument,
                                    arguments: {
                                      'checkType': target.checkType,
                                      'checkTitle': docTitle,
                                      'reviewerRemarks': target.effectiveRemark,
                                      'rejectionCode': target.rejectionCode,
                                      'isTerminal': target.terminal,
                                    },
                                  );
                                } else {
                                  await Navigator.of(context)
                                      .pushNamed(RouteNames.documents);
                                }
                                if (context.mounted) {
                                  await ref
                                      .read(onboardingStateProvider.notifier)
                                      .loadInitialProgress(silent: true);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],

              // Contact & Location Details Card (BUG-45)
              Builder(
                builder: (context) {
                  final contact = _resolveContactDetails(
                    authMobile: ref.watch(authStateProvider).session?.mobile,
                    obProfile: obProfile,
                    draft: obState.draftData,
                    workProfile: workProfile,
                  );
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(6),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Contact & Address Details',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textNavy,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              key: const Key('changeMobileButton'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: EdgeInsets.zero,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 14),
                              label: const Text(
                                'Change Mobile',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onPressed: () => _showAdminUpdateRequestDialog(
                                context,
                                currentMobile: contact.mobile,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _PreferenceRow(
                          label: 'Mobile Number',
                          value: contact.mobile,
                        ),
                        const SizedBox(height: 8),
                        _PreferenceRow(
                          label: 'Location',
                          value: contact.location,
                        ),
                        const SizedBox(height: 8),
                        _PreferenceRow(
                          label: 'Address',
                          value: contact.address,
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              // Work Profile Snapshot Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(6),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Work Preferences & Role',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textNavy,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 14),
                          label: const Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const WorkProfileScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _PreferenceRow(
                      label: 'Preferred Roles',
                      value: categoriesList.isNotEmpty
                          ? categoriesList.join(', ')
                          : 'Not specified',
                    ),
                    const SizedBox(height: 8),
                    _PreferenceRow(
                      label: 'Engagement & Timings',
                      value: workProfile.engagementPreference.isNotEmpty
                          ? workProfile.engagementPreference.toDisplayLabel()
                          : 'Not specified',
                    ),
                    const SizedBox(height: 8),
                    _PreferenceRow(
                      label: 'Service Clusters',
                      value: workProfile.areaNames.isNotEmpty
                          ? workProfile.areaNames.join(', ')
                          : 'Not specified',
                    ),
                    const SizedBox(height: 8),
                    Builder(
                      builder: (context) {
                        final resolvedBasis =
                            workProfile.chargeBasis ??
                            obProfile?.chargeBasis ??
                            workProfileState.localSelectedBasis ??
                            ChargeBasis.tryParse(
                              obState.draftData['salaryPeriod'] ??
                                  obState.draftData['salaryCadence'],
                            );
                        final resolvedSalary = workProfile.expectedSalary > 0
                            ? workProfile.expectedSalary
                            : (obProfile?.expectedSalary is num
                                  ? (obProfile!.expectedSalary as num).toInt()
                                  : 0);
                        return _PreferenceRow(
                          label: resolvedBasis?.expectedLabel ?? 'Expected Charge',
                          value: ChargeBasis.formatAmount(
                            amount: resolvedSalary,
                            basis: resolvedBasis,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Account & Verification Menu
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(6),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _MenuItemTile(
                      icon: Icons.question_answer_rounded,
                      title: 'Interview Requests & Trials',
                      subtitle:
                          'Client interviews, meeting links, and chat coordination',
                      onTap: () {
                        Navigator.of(context).pushNamed(RouteNames.interviews);
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.verified_user_rounded,
                      title: 'Trust & Verification Center',
                      subtitle:
                          '6-point credential vetting and background checks',
                      onTap: () {
                        Navigator.of(
                          context,
                        ).pushNamed(RouteNames.verificationStatus);
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.file_copy_outlined,
                      title: 'Documents & Certificates',
                      subtitle: reopenedChecks.isNotEmpty
                          ? 'Action Required – Re-verification (${reopenedChecks.first.displayCheckType})'
                          : 'Identity, address, and PCC verification records',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DocumentsVerificationScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.star_rate_rounded,
                      title: 'Ratings & Feedback',
                      subtitle: ratingsSubtitle,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => RatingsReceivedScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.contact_phone_rounded,
                      title: 'Emergency Contact & Nominee',
                      subtitle: emergencyContactStr,
                      onTap: () {
                        _showEmergencyContactDialog(context);
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.support_agent_rounded,
                      title: 'Help & Support Desk',
                      subtitle: 'Direct coordinator chat and ticket dispatch',
                      onTap: () {
                        Navigator.of(context).pushNamed(RouteNames.support);
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.shield_outlined,
                      title: 'Safety & Blocked Customers',
                      subtitle:
                          'Manage blocked customers and safety preferences',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SafetyBlockedUsersScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.badge_outlined,
                      title: 'Personal Details & Credentials',
                      subtitle:
                          'Registered contact, identity details & admin update requests',
                      onTap: () => _showPersonalDetailsDialog(context),
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.info_outline_rounded,
                      title: 'About SevaNest',
                      subtitle:
                          'Version 1.0.0 (Build 1) • Specifications & guidelines',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AboutScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    _MenuItemTile(
                      icon: Icons.person_remove_outlined,
                      title: 'Privacy & Account Deletion',
                      subtitle:
                          'DPDP compliance data erasure and deletion grace period',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AccountDeletionScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Logout Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmLogout(context, ref),
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                  ),
                  label: const Text(
                    'Logout from SevaNest',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmergencyContactDialog(BuildContext context) {
    final obState = ref.read(onboardingStateProvider);
    final authMobile = ref.read(authStateProvider).session?.mobile;
    final registeredMobile = authMobile ?? obState.profile?.mobile;
    final existingName = obState.profile?.emergencyContact?.name ??
        obState.draftData['emergencyName']?.toString() ??
        (obState.draftData['emergencyContact'] is Map
            ? (obState.draftData['emergencyContact'] as Map)['name']
                ?.toString()
            : null) ??
        '';
    final existingMobile = PhoneNumberUtils.normalize(
      obState.profile?.emergencyContact?.mobile ??
          obState.draftData['emergencyMobile']?.toString() ??
          (obState.draftData['emergencyContact'] is Map
              ? (obState.draftData['emergencyContact'] as Map)['mobile']
                  ?.toString()
              : null),
    );

    final nameController = TextEditingController(text: existingName);
    final mobileController = TextEditingController(text: existingMobile);
    String? validationError;
    bool isSaving = false;
    bool showSupportFallback = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Emergency Contact & Nominee'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Update your emergency contact person and mobile number directly. Use a trusted contact number other than your own registered number.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textBody),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('emergencyNameEditField'),
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Contact Person Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('emergencyMobileEditField'),
                  controller: mobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: const InputDecoration(
                    labelText: '10-digit Mobile Number',
                    prefixText: '+91 ',
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (validationError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    validationError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            if (showSupportFallback)
              TextButton(
                onPressed: isSaving
                    ? null
                    : () {
                        Navigator.of(ctx).pop();
                        _showAdminUpdateRequestDialog(
                          context,
                          currentMobile: registeredMobile,
                        );
                      },
                child: const Text('Request via Support'),
              ),
            ElevatedButton(
              key: const Key('saveEmergencyContactButton'),
              onPressed: isSaving
                  ? null
                  : () async {
                      final name = nameController.text.trim();
                      final mobile = mobileController.text.trim();
                      if (name.isEmpty ||
                          !RegExp(r"^[A-Za-z .'-]+$").hasMatch(name)) {
                        setDialogState(() {
                          validationError =
                              "Enter a valid contact name (letters, spaces, . ' - only).";
                        });
                        return;
                      }
                      if (!PhoneNumberUtils.isValidIndianMobile(mobile)) {
                        setDialogState(() {
                          validationError =
                              'Enter a valid 10-digit Indian mobile number starting with 6-9.';
                        });
                        return;
                      }
                      if (PhoneNumberUtils.areSame(mobile, registeredMobile)) {
                        setDialogState(() {
                          validationError =
                              'Emergency contact number cannot be the same as your registered mobile number.';
                        });
                        return;
                      }
                      setDialogState(() {
                        validationError = null;
                        isSaving = true;
                        showSupportFallback = false;
                      });
                      final ok = await ref
                          .read(onboardingStateProvider.notifier)
                          .updateEmergencyContact(name: name, mobile: mobile);
                      if (!ctx.mounted) return;
                      if (ok) {
                        Navigator.of(ctx).pop();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Emergency contact updated successfully.',
                                ),
                                backgroundColor: AppColors.success,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                        }
                      } else {
                        setDialogState(() {
                          isSaving = false;
                          showSupportFallback = true;
                          validationError =
                              ref.read(onboardingStateProvider).errorMessage ??
                              'Could not update emergency contact directly. You may submit a support request instead.';
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Contact'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPhotoOptionsDialog(
    BuildContext context, {
    String? remotePhotoUrl,
    String? draftPhotoPath,
    bool hasLocalPhoto = false,
  }) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Profile Photo',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textNavy,
                    ),
                  ),
                ),
              ),
              const Divider(height: 16),
              ListTile(
                leading: const Icon(Icons.visibility_outlined, color: AppColors.tealInk),
                title: const Text('View Full Size Photo'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _showFullScreenPhotoDialog(
                    context,
                    remotePhotoUrl: remotePhotoUrl,
                    draftPhotoPath: draftPhotoPath,
                    hasLocalPhoto: hasLocalPhoto,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined, color: AppColors.tealInk),
                title: const Text('Update Profile Photo'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pushNamed(RouteNames.profilePhoto);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullScreenPhotoDialog(
    BuildContext context, {
    String? remotePhotoUrl,
    String? draftPhotoPath,
    bool hasLocalPhoto = false,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 400),
                color: Colors.black,
                child: remotePhotoUrl != null && remotePhotoUrl.isNotEmpty
                    ? Image.network(remotePhotoUrl, fit: BoxFit.contain)
                    : (hasLocalPhoto && draftPhotoPath != null
                        ? Image.file(File(draftPhotoPath), fit: BoxFit.contain)
                        : const Icon(Icons.person_rounded, size: 100, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ({String mobile, String location, String address}) _resolveContactDetails({
    required String? authMobile,
    required WorkerProfileModel? obProfile,
    required Map<String, dynamic> draft,
    required WorkProfileModel workProfile,
  }) {
    final rawMobile =
        authMobile ??
        obProfile?.mobile ??
        draft['mobile']?.toString() ??
        draft['phone']?.toString();
    final digits = PhoneNumberUtils.normalize(rawMobile);
    final mobileStr = digits.length == 10
        ? '+91 $digits'
        : (rawMobile != null && rawMobile.trim().isNotEmpty
            ? rawMobile.trim()
            : 'Not provided');

    final draftAddress = draft['address'] is Map
        ? Map<String, dynamic>.from(draft['address'] as Map)
        : const <String, dynamic>{};

    final line = obProfile?.address?.line.trim().isNotEmpty == true
        ? obProfile!.address!.line.trim()
        : (draftAddress['line'] ?? draft['addressLine'] ?? '').toString().trim();
    final area = obProfile?.address?.area.trim().isNotEmpty == true
        ? obProfile!.address!.area.trim()
        : (draftAddress['area'] ?? draft['area'] ?? '').toString().trim();
    final city = obProfile?.address?.city.trim().isNotEmpty == true
        ? obProfile!.address!.city.trim()
        : (draftAddress['city'] ?? draft['city'] ?? '').toString().trim();
    final pincode = obProfile?.address?.pincode.trim().isNotEmpty == true
        ? obProfile!.address!.pincode.trim()
        : (draftAddress['pincode'] ?? draft['pincode'] ?? '').toString().trim();

    final locationParts = [area, city].where((s) => s.isNotEmpty).toList();
    final locationStr = locationParts.isNotEmpty
        ? locationParts.join(', ')
        : (workProfile.areaNames.isNotEmpty
            ? workProfile.areaNames.join(', ')
            : 'Not specified');

    final addressParts = [
      line,
      area,
      city,
      pincode,
    ].where((s) => s.isNotEmpty).toList();
    final addressStr = addressParts.isNotEmpty
        ? addressParts.join(', ')
        : 'Not specified';

    return (mobile: mobileStr, location: locationStr, address: addressStr);
  }

  void _showPersonalDetailsDialog(BuildContext context) {
    final authSession = ref.read(authStateProvider).session;
    final obProfile = ref.read(onboardingStateProvider).profile;
    final draft = ref.read(onboardingStateProvider).draftData;
    final workProfile = ref.read(workProfileStateProvider).profile;

    final contact = _resolveContactDetails(
      authMobile: authSession?.mobile,
      obProfile: obProfile,
      draft: draft,
      workProfile: workProfile,
    );
    final name = obProfile?.name.isNotEmpty == true
        ? obProfile!.name
        : (workProfile.name.isNotEmpty
            ? workProfile.name
            : (draft['fullName']?.toString() ?? 'Registered Worker'));
    final gender = obProfile?.gender ?? draft['gender']?.toString() ?? 'Not specified';
    final email = draft['email']?.toString() ?? 'None on file';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Personal Details & Credentials',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textNavy,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const Divider(height: 12),
              _PersonalDetailRow(label: 'Full Name', value: name),
              _PersonalDetailRow(label: 'Registered Mobile', value: contact.mobile),
              _PersonalDetailRow(label: 'Email', value: email),
              _PersonalDetailRow(label: 'Gender', value: gender),
              _PersonalDetailRow(label: 'Location', value: contact.location),
              _PersonalDetailRow(label: 'Address', value: contact.address),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _showAdminUpdateRequestDialog(
                      context,
                      currentMobile: contact.mobile,
                    );
                  },
                  icon: const Icon(Icons.edit_note_rounded, size: 20),
                  label: const Text('Request Mobile / Profile Update'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.tealInk,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAdminUpdateRequestDialog(
    BuildContext context, {
    String? currentMobile,
  }) {
    final newMobileController = TextEditingController();
    final noteController = TextEditingController();
    String? validationError;
    bool isSubmitting = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Mobile / Profile Update Request'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current mobile: ${currentMobile ?? 'Not provided'}\n'
                  'Your registered mobile number is linked to OTP login and requires verification by the operations team to update.',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textBody),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('newMobileRequestField'),
                  controller: newMobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: const InputDecoration(
                    labelText: 'New 10-digit Mobile Number (optional)',
                    prefixText: '+91 ',
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('updateRequestReasonField'),
                  controller: noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Reason / Details to Update',
                    hintText: 'Describe the mobile number or profile detail you need updated...',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (validationError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    validationError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('submitMobileUpdateRequestButton'),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final newMobile = newMobileController.text.trim();
                      final note = noteController.text.trim();
                      if (newMobile.isEmpty && note.isEmpty) {
                        setDialogState(() {
                          validationError =
                              'Enter a new mobile number or describe the update needed.';
                        });
                        return;
                      }
                      if (newMobile.isNotEmpty) {
                        if (!PhoneNumberUtils.isValidIndianMobile(newMobile)) {
                          setDialogState(() {
                            validationError =
                                'Enter a valid 10-digit Indian mobile number starting with 6-9.';
                          });
                          return;
                        }
                        if (PhoneNumberUtils.areSame(newMobile, currentMobile)) {
                          setDialogState(() {
                            validationError =
                                'New mobile number must be different from your current number.';
                          });
                          return;
                        }
                      }
                      setDialogState(() {
                        validationError = null;
                        isSubmitting = true;
                      });
                      try {
                        final descParts = <String>[
                          if (currentMobile != null && currentMobile.isNotEmpty)
                            'Current Mobile: $currentMobile',
                          if (newMobile.isNotEmpty)
                            'Requested New Mobile: +91 $newMobile',
                          if (note.isNotEmpty) 'Details: $note',
                        ];
                        final ticket = await ref
                            .read(supportRepositoryProvider)
                            .createTicket(
                              category: 'OTHER',
                              subject: newMobile.isNotEmpty
                                  ? 'Mobile Number Change Request'
                                  : 'Worker Profile Update Request',
                              description: descParts.join('\n'),
                            );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Update request submitted (Ticket ${ticket.id}). Operations will review and verify.',
                                ),
                                backgroundColor: AppColors.tealInk,
                              ),
                            );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isSubmitting = false;
                          validationError = PhoneNumberUtils.sanitizeErrorMessage(
                            e.toString(),
                            defaultMessage:
                                'Could not submit update request. Please try again.',
                          );
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.tealInk,
                foregroundColor: Colors.white,
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Submit Request'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout Confirmation'),
        content: const Text(
          'Are you sure you want to log out from SevaNest? Your active session credentials and temporary local drafts will be cleared from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(authStateProvider.notifier).logout();
              if (context.mounted) {
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil(RouteNames.login, (route) => false);
              }
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _MetricCol extends StatelessWidget {
  final String title;
  final String value;

  const _MetricCol({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  final String label;
  final String value;

  const _PreferenceRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textNavy,
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuItemTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuItemTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF4FF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textNavy,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.textMuted,
          size: 20,
        ),
        onTap: onTap,
      ),
    );
  }
}

class _SkillPill extends StatelessWidget {
  const _SkillPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _PersonalDetailRow extends StatelessWidget {
  const _PersonalDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
