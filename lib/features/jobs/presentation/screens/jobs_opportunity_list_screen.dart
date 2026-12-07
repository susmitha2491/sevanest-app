import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/config/support_contact_config.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/booking_decision_result_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/interview_schedule_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/job_requirement_summary_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/state/jobs_state.dart';
import 'package:sevanest_worker_app/features/notifications/presentation/state/notifications_state.dart';
import 'package:sevanest_worker_app/features/onboarding/presentation/state/onboarding_state.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

class JobsOpportunityListScreen extends ConsumerStatefulWidget {
  const JobsOpportunityListScreen({super.key});

  @override
  ConsumerState<JobsOpportunityListScreen> createState() =>
      _JobsOpportunityListScreenState();
}

class _JobsOpportunityListScreenState
    extends ConsumerState<JobsOpportunityListScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshDashboardData();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshDashboardData(silentVerification: true);
    }
  }

  Future<void> _refreshDashboardData({bool silentVerification = true}) async {
    await Future.wait([
      ref.read(jobsStateProvider.notifier).loadOpportunities(),
      ref
          .read(onboardingStateProvider.notifier)
          .loadInitialProgress(silent: silentVerification),
      ref.read(notificationsStateProvider.notifier).refreshUnreadCount(),
    ]);
  }

  Future<void> _openCheckResubmission(CheckViewModel check) async {
    await Navigator.of(context).pushNamed(
      RouteNames.resubmitDocument,
      arguments: <String, dynamic>{
        'checkType': check.checkType,
        'checkTitle': check.displayCheckType,
        'reviewerRemarks': check.effectiveRemark,
        'rejectionCode': check.rejectionCode,
        'isTerminal': check.terminal,
      },
    );
    if (mounted) {
      await Future.wait([
        ref
            .read(onboardingStateProvider.notifier)
            .loadInitialProgress(silent: true),
        ref.read(notificationsStateProvider.notifier).refreshUnreadCount(),
      ]);
    }
  }

  Future<void> _handleBookingAssistanceCall() async {
    final contact = await ref
        .read(supportContactRepositoryProvider)
        .getSupportContact();
    if (!mounted) return;

    final phone = contact.sanitizedPhone;
    if (phone == null || phone.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.phone_disabled_rounded, color: AppColors.textMuted),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Support Phone Unavailable',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: const Text(
            'A helpline phone number is not configured right now. You can raise a support ticket from the Support tab if you need assistance.',
            style: TextStyle(fontSize: 13, color: AppColors.textBody),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pushNamed(RouteNames.support);
              },
              child: const Text('Open Support Desk'),
            ),
          ],
        ),
      );
      return;
    }

    final uri = Uri(scheme: 'tel', path: phone);
    final launched = await ref.read(phoneCallLauncherProvider)(uri);
    if (!mounted) return;
    if (!launched) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Call Support',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Unable to open the phone dialer automatically. Please call our support desk at $phone.',
            style: const TextStyle(fontSize: 13, color: AppColors.textBody),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  void _onOpenJob(JobOpportunityModel job) {
    ref.read(jobsStateProvider.notifier).selectJob(job);
    final status = job.status.toUpperCase();
    if (status == 'INTERVIEW_SET' ||
        status == 'INTERVIEW_TRIAL_SCHEDULED' ||
        status == 'TRIAL_SCHEDULED' ||
        status == 'INTERVIEW_SCHEDULED') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => InterviewScheduleScreen(job: job)),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => JobRequirementSummaryScreen(job: job),
        ),
      );
    }
  }

  void _onApproveJob(JobOpportunityModel job) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Accept Job Booking?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textHeadline,
          ),
        ),
        content: Text(
          'Accept this ${job.serviceTitle} job offer? The customer will then '
          'schedule an interview or trial before the booking is confirmed.',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textBody,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Review Again',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final updated = await ref
                  .read(jobsStateProvider.notifier)
                  .acceptJob(job.id);
              if (mounted) {
                if (updated != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookingDecisionResultScreen(
                        job: updated,
                        resultType: DecisionResultType.approved,
                      ),
                    ),
                  );
                } else {
                  final error = ref.read(jobsStateProvider).errorMessage;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        error ?? 'Failed to accept booking. Please try again.',
                      ),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Confirm & Accept'),
          ),
        ],
      ),
    );
  }

  void _onRejectJob(JobOpportunityModel job) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Decline This Booking?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textHeadline,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Declining will close this ${job.serviceTitle} offer and remove '
              'it from your queue.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textBody,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Reason for declining (Optional):',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textHeadline,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: reasonController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'e.g. Schedule clash or location too far',
                hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade400),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final reason = reasonController.text.trim();
              Navigator.pop(ctx);
              final success = await ref
                  .read(jobsStateProvider.notifier)
                  .declineJob(
                    job.id,
                    reason: reason.isNotEmpty ? reason : null,
                  );
              if (mounted) {
                if (success) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookingDecisionResultScreen(
                        job: job,
                        resultType: DecisionResultType.declined,
                        reason: reason.isNotEmpty ? reason : null,
                      ),
                    ),
                  );
                } else {
                  final error = ref.read(jobsStateProvider).errorMessage;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        error ?? 'Failed to decline booking. Please try again.',
                      ),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Confirm Decline'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jobsState = ref.watch(jobsStateProvider);
    final obState = ref.watch(onboardingStateProvider);
    final rawName = obState.profile?.name;
    final workerName = (rawName != null && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : 'Partner';
    final items = jobsState.filteredOpportunities;

    final cityArea = obState.profile?.address?.city.trim();
    final locationLabel = (cityArea != null && cityArea.isNotEmpty)
        ? '$cityArea • ${items.length} active requests'
        : 'Hyderabad • ${items.length} active requests';

    final unreadCount = ref.watch(
      notificationsStateProvider.select((s) => s.unreadCount),
    );
    final reopenedChecks =
        obState.verificationStatus?.actionableReverificationChecks ?? const [];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _refreshDashboardData(silentVerification: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top Figma Partner Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.asset(
                                  'assets/images/sevanest_icon.png',
                                  width: 38,
                                  height: 38,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: RichText(
                                  overflow: TextOverflow.ellipsis,
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Seva',
                                        style: TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textNavy,
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'Nest',
                                        style: TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.normal,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' Partner',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySurface,
                              borderRadius: BorderRadius.circular(9999),
                              border: Border.all(
                                color: AppColors.primaryAccentPill,
                              ),
                            ),
                            child: const Text(
                              'Hyderabad Hub',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Badge(
                        isLabelVisible: unreadCount > 0,
                        label: Text(
                          unreadCount > 99 ? '99+' : unreadCount.toString(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: AppColors.teal,
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: AppColors.textHeadline,
                        ),
                      ),
                      tooltip: 'Notifications',
                      onPressed: () async {
                        await Navigator.of(
                          context,
                        ).pushNamed(RouteNames.notifications);
                        if (mounted) {
                          unawaited(_refreshDashboardData(silentVerification: true));
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Greeting & Location
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Namaskaram, $workerName 👋',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textHeadline,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 13,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  locationLabel,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (reopenedChecks.isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      final primary = reopenedChecks.first;
                      final docTitle = primary.displayCheckType;
                      final remarks = primary.effectiveRemark.trim();
                      final reqDate = primary.formattedRecheckDate;
                      return Container(
                        key: const Key('jobsReverificationBanner'),
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF59E0B)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.assignment_late_outlined,
                                  color: Color(0xFFB45309),
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Expanded(
                                            child: Text(
                                              'Document Re-verification Required',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF92400E),
                                              ),
                                            ),
                                          ),
                                          if (reopenedChecks.length > 1)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFEF3C7),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '${reopenedChecks.length} Documents',
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF92400E),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        reopenedChecks.length == 1
                                            ? 'Your $docTitle requires an updated submission.'
                                            : '${reopenedChecks.length} documents require an updated submission.',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF78350F),
                                        ),
                                      ),
                                      if (remarks.isNotEmpty &&
                                          reopenedChecks.length == 1) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          'Remarks: $remarks',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: Color(0xFF78350F),
                                          ),
                                        ),
                                      ],
                                      if (reqDate != null &&
                                          reqDate.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          'Requested: $reqDate',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF92400E),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (reopenedChecks.length == 1)
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  key: Key(
                                    'jobsReverifyAction_${primary.checkType}',
                                  ),
                                  onPressed: () =>
                                      _openCheckResubmission(primary),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFB45309),
                                    foregroundColor: Colors.white,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(
                                    Icons.upload_file_rounded,
                                    size: 16,
                                  ),
                                  label: Text('Upload / Resubmit $docTitle'),
                                ),
                              )
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: reopenedChecks.map((chk) {
                                  return OutlinedButton.icon(
                                    key: Key(
                                      'jobsReverifyAction_${chk.checkType}',
                                    ),
                                    onPressed: () =>
                                        _openCheckResubmission(chk),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF92400E),
                                      side: const BorderSide(
                                        color: Color(0xFFF59E0B),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    icon: const Icon(
                                      Icons.upload_file_rounded,
                                      size: 14,
                                    ),
                                    label: Text(chk.displayCheckType),
                                  );
                                }).toList(),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ],

                // Category Filter Tabs (Real Dynamic Record Driven Counts)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'All Requests (${jobsState.allCount})',
                        isSelected: jobsState.activeFilter == 'ALL',
                        onTap: () => ref
                            .read(jobsStateProvider.notifier)
                            .setFilter('ALL'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'New (${jobsState.newCount})',
                        isSelected: jobsState.activeFilter == 'NEW',
                        onTap: () => ref
                            .read(jobsStateProvider.notifier)
                            .setFilter('NEW'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Scheduled Trial (${jobsState.scheduledCount})',
                        isSelected: jobsState.activeFilter == 'SCHEDULED',
                        onTap: () => ref
                            .read(jobsStateProvider.notifier)
                            .setFilter('SCHEDULED'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'History (${jobsState.historyCount})',
                        isSelected: jobsState.activeFilter == 'HISTORY',
                        onTap: () => ref
                            .read(jobsStateProvider.notifier)
                            .setFilter('HISTORY'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Error Banner with Retry
                if (jobsState.errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.error.withAlpha(60)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.error,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            jobsState.errorMessage!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => ref
                              .read(jobsStateProvider.notifier)
                              .loadOpportunities(),
                          child: const Text(
                            'Retry',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // 4. Opportunities List
                if (jobsState.isLoading) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ] else if (items.isEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 48,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.inbox_rounded,
                          size: 48,
                          color: AppColors.primary.withAlpha(120),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No booking requests right now',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textHeadline,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'New matched jobs will appear here automatically as customers request services.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  ...items.map(
                    (job) => _JobOpportunityCard(
                      job: job,
                      onTap: () => _onOpenJob(job),
                      onApprove: () => _onApproveJob(job),
                      onReject: () => _onRejectJob(job),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // 5. Booking Assistance Callout (Figma)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderLight),
                  ),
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
                          Icons.phone_in_talk_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Need booking assistance?',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textHeadline,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Partner Manager: Suresh K. • Hyderabad Hub',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        key: const Key('bookingAssistanceCallButton'),
                        onPressed: _handleBookingAssistanceCall,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                        ),
                        child: const Text(
                          'Call',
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
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F766E) : Colors.white,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: isSelected ? const Color(0xFF0F766E) : AppColors.borderLight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(4),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textHeadline,
          ),
        ),
      ),
    );
  }
}

class _JobOpportunityCard extends StatelessWidget {
  const _JobOpportunityCard({
    required this.job,
    required this.onTap,
    required this.onApprove,
    required this.onReject,
  });

  final JobOpportunityModel job;
  final VoidCallback onTap;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final status = job.status.toUpperCase();
    final isTrial =
        status == 'INTERVIEW_SET' ||
        status == 'INTERVIEW_TRIAL_SCHEDULED' ||
        status == 'TRIAL_SCHEDULED' ||
        status == 'INTERVIEW_SCHEDULED';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(6),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status and Price Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isTrial
                              ? AppColors.primarySurface
                              : AppColors.warningLight,
                          borderRadius: BorderRadius.circular(9999),
                          border: Border.all(
                            color: isTrial
                                ? AppColors.primaryAccentPill
                                : AppColors.warning.withAlpha(60),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isTrial
                                  ? Icons.event_available
                                  : Icons.timer_outlined,
                              size: 12,
                              color: isTrial
                                  ? AppColors.primaryDark
                                  : AppColors.warning,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                job.displayStatusLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isTrial
                                      ? AppColors.primaryDark
                                      : AppColors.warning,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(9999),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Text(
                          job.engagementType.toDisplayLabel(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: job.monthlyRate > 0 ? '₹${job.monthlyRate}' : 'Not specified',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      if (job.monthlyRate > 0 && job.rateShortUnit.isNotEmpty)
                        TextSpan(
                          text: ' ${job.rateShortUnit}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Service Title
            Text(
              job.serviceTitle,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textHeadline,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),

            // Customer Name & Booking ID
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        job.customerName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textHeadline,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  '• Booking ${job.bookingNumber.startsWith('#') ? job.bookingNumber : '#${job.bookingNumber}'}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Area, Distance & Timings
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        [
                          job.areaName,
                          job.city,
                        ].where((value) => value.trim().isNotEmpty).join(', '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textBody,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        job.timings,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textBody,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Real booking attributes from the backend snapshot.
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (job.serviceCategory.trim().isNotEmpty)
                  _TagPill(label: job.serviceCategory.toDisplayLabel()),
                if (job.engagementType.trim().isNotEmpty)
                  _TagPill(label: job.engagementType.toDisplayLabel()),
                if (job.timings.trim().isNotEmpty) _TagPill(label: job.timings),
              ],
            ),
            const SizedBox(height: 14),

            if (job.canWorkerAccept) ...[
              // Only unresponded MATCHED offers can be accepted or declined.
              const Divider(color: Color(0xFFF1F5F9), height: 20, thickness: 1),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: onReject,
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text(
                          'Decline',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xFFB91C1C)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: onApprove,
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text(
                          'Accept Job',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xFF15803D)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],
            SizedBox(
              width: double.infinity,
              height: 40,
              child: TextButton.icon(
                onPressed: onTap,
                icon: const Icon(
                  Icons.visibility_outlined,
                  size: 16,
                  color: Color(0xFF0F766E),
                ),
                label: const Text(
                  'View Request Details',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F766E),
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

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label});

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
