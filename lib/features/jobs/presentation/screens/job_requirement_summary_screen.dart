import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/screens/booking_decision_result_screen.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/state/jobs_state.dart';

class JobRequirementSummaryScreen extends ConsumerStatefulWidget {
  const JobRequirementSummaryScreen({super.key, required this.job});

  final JobOpportunityModel job;

  @override
  ConsumerState<JobRequirementSummaryScreen> createState() =>
      _JobRequirementSummaryScreenState();
}

class _JobRequirementSummaryScreenState
    extends ConsumerState<JobRequirementSummaryScreen> {
  late JobOpportunityModel _currentJob;
  bool _isLoadingDetails = true;
  String? _loadError;

  bool get _isCancelled => _currentJob.status.toUpperCase() == 'CANCELLED';
  bool get _isUnavailable =>
      _isCancelled || _currentJob.status.toUpperCase() == 'DECLINED';
  bool get _canRespond => _currentJob.canWorkerAccept;
  bool get _isMatchedAccepted =>
      _currentJob.status.toUpperCase() == 'MATCHED' &&
      _currentJob.hasWorkerResponded;

  String? get _responseDeadline {
    final raw = _currentJob.respondBy;
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return raw;
    final hour = parsed.hour.toString().padLeft(2, '0');
    final minute = parsed.minute.toString().padLeft(2, '0');
    return '${parsed.day}/${parsed.month}/${parsed.year} $hour:$minute';
  }

  @override
  void initState() {
    super.initState();
    _currentJob = widget.job;
    _fetchFreshDetails();
  }

  Future<void> _fetchFreshDetails() async {
    setState(() {
      _isLoadingDetails = true;
      _loadError = null;
    });

    try {
      final fresh = await ref
          .read(jobsRepositoryProvider)
          .getJobDetails(widget.job.id);
      if (!mounted) return;
      if (fresh != null) {
        setState(() {
          _currentJob = fresh;
          _isLoadingDetails = false;
        });
      } else {
        setState(() {
          _isLoadingDetails = false;
          _loadError =
              'This booking offer is no longer available or was not found.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingDetails = false;
        _loadError = 'Failed to load booking details: $e';
      });
    }
  }

  void _confirmDecline() {
    final reasonController = TextEditingController();
    String? reasonError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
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
              const Text(
                'Declining will remove this booking request from your queue and assign it to another verified partner.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textBody,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Reason for declining (Recommended):',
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
                    borderSide: BorderSide(
                      color: reasonError != null
                          ? AppColors.error
                          : Colors.grey.shade400,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: reasonError != null
                          ? AppColors.error
                          : Colors.grey.shade400,
                    ),
                  ),
                ),
                onChanged: (_) {
                  if (reasonError != null) {
                    setDialogState(() => reasonError = null);
                  }
                },
              ),
              if (reasonError != null) ...[
                const SizedBox(height: 4),
                Text(
                  reasonError!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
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
                      _currentJob.id,
                      reason: reason.isNotEmpty ? reason : null,
                    );
                if (mounted) {
                  if (success) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BookingDecisionResultScreen(
                          job: _currentJob,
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
                          error ??
                              'Failed to decline booking. Please try again.',
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Confirm Decline'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmAccept() {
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
        content: const Text(
          'Accepting confirms that you are available for this job. The customer '
          'will then schedule an interview or trial before the booking is '
          'confirmed.',
          style: TextStyle(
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
                  .acceptJob(_currentJob.id);
              if (mounted) {
                if (updated != null) {
                  Navigator.pushReplacement(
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
              backgroundColor: AppColors.primary,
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

  @override
  Widget build(BuildContext context) {
    final isProcessing = ref.watch(jobsStateProvider).isProcessingAction;
    final job = _currentJob;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textNavy,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Image.asset(
              'assets/images/sevanest_icon.png',
              width: 24,
              height: 24,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Booking Details',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textHeadline,
                    ),
                  ),
                  Text(
                    'Booking ${DisplayFormatters.formatBookingReference(job.id, backendRef: job.bookingNumber)}',
                    overflow: TextOverflow.ellipsis,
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
      ),
      body: SafeArea(
        child: _isLoadingDetails
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16),
                    Text(
                      'Loading booking details...',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 12.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isUnavailable) ...[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.errorLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.error.withAlpha(80),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.cancel_outlined,
                                    color: AppColors.error,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _isCancelled
                                              ? 'Booking Offer Cancelled'
                                              : 'Offer No Longer Available',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.error,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _isCancelled
                                              ? 'This request was cancelled by the customer or has expired.'
                                              : 'This booking offer has been declined or assigned to another partner.',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textBody,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          if (_isMatchedAccepted) ...[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.primarySurface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.primaryAccentPill,
                                ),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: AppColors.primaryDark,
                                    size: 24,
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Your acceptance is recorded',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primaryDark,
                                          ),
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          'Waiting for the customer to schedule '
                                          'an interview or trial. You will see '
                                          'the request in Interview Requests.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textBody,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          if (_loadError != null && !_isUnavailable) ...[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.amber.shade300,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    color: Colors.amber.shade800,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _loadError!,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.amber.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // Urgency Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBgTint,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primarySurface,
                                          borderRadius: BorderRadius.circular(
                                            9999,
                                          ),
                                        ),
                                        child: Text(
                                          _isCancelled
                                              ? 'CANCELLED'
                                              : _canRespond
                                              ? 'PENDING DIRECT REQUEST'
                                              : _currentJob.status
                                                    .toUpperCase(),
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: _isCancelled
                                                ? AppColors.error
                                                : AppColors.primaryDark,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_canRespond &&
                                        _responseDeadline != null) ...[
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          'Respond by $_responseDeadline',
                                          textAlign: TextAlign.end,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Customer requested verified domestic partner for ${job.serviceTitle}.',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textHeadline,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySurface,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            job.rateTitle,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textBody,
                                            ),
                                          ),
                                          const Text(
                                            'Guaranteed Escrow',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: AppColors.primaryDark,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        job.formattedRate,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Requirement Summary Card
                          Container(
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
                                  'Requirement Summary',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textHeadline,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _DetailRow(
                                  icon: Icons.cleaning_services_outlined,
                                  label: 'Service',
                                  value: job.serviceTitle,
                                ),
                                const SizedBox(height: 10),
                                _DetailRow(
                                  icon: Icons.access_time_rounded,
                                  label: 'Timings',
                                  value: job.timings,
                                ),
                                const SizedBox(height: 10),
                                _DetailRow(
                                  icon: Icons.calendar_today_rounded,
                                  label: 'Engagement',
                                  value: job.engagementType,
                                ),
                                const SizedBox(height: 10),
                                _DetailRow(
                                  icon: Icons.location_on_outlined,
                                  label: 'Location',
                                  value: '${job.areaName}, ${job.city}',
                                ),
                                const SizedBox(height: 14),
                                const Divider(
                                  color: AppColors.borderLight,
                                  height: 1,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Customer Note',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  job.requirementNote,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textHeadline,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // SevaNest Assurance Card
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.primarySurface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.shield_rounded,
                                  color: AppColors.primaryDark,
                                  size: 22,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'SevaNest Assurance & Escrow',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Guaranteed on-time monthly payment escrow with in-app emergency support helpline.',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textBody,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  // Fixed Bottom Decision Bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(8),
                          blurRadius: 8,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: !_canRespond
                        ? SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.textNavy,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'Return to Opportunities',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          )
                        : Row(
                            children: [
                              Expanded(
                                flex: 1,
                                child: SizedBox(
                                  height: 48,
                                  child: OutlinedButton(
                                    onPressed: isProcessing
                                        ? null
                                        : _confirmDecline,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.error,
                                      side: const BorderSide(
                                        color: AppColors.error,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Decline',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: isProcessing
                                        ? null
                                        : _confirmAccept,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: isProcessing
                                        ? const CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          )
                                        : const Text(
                                            'Accept Job',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textHeadline,
            ),
          ),
        ),
      ],
    );
  }
}
