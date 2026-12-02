import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';
import 'package:sevanest_worker_app/features/interviews/data/models/interview_model.dart';
import 'package:sevanest_worker_app/features/interviews/data/repositories/interviews_repository_impl.dart';
import 'package:sevanest_worker_app/features/interviews/presentation/state/interviews_state.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';
import 'package:sevanest_worker_app/features/jobs/presentation/state/jobs_state.dart';

class InterviewDetailsScreen extends ConsumerStatefulWidget {
  const InterviewDetailsScreen({super.key, this.interview, this.interviewId})
    : assert(
        interview != null || interviewId != null,
        'An interview or interviewId is required',
      );

  final InterviewModel? interview;
  final String? interviewId;

  @override
  ConsumerState<InterviewDetailsScreen> createState() =>
      _InterviewDetailsScreenState();
}

class _InterviewDetailsScreenState
    extends ConsumerState<InterviewDetailsScreen> {
  InterviewModel? _interview;
  JobOpportunityModel? _booking;
  bool _isLoading = true;
  bool _isProcessing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _interview = widget.interview;
    _loadLatest();
  }

  String? get _interviewId => widget.interviewId ?? widget.interview?.id;

  bool get _hasProviderScope {
    try {
      ProviderScope.containerOf(context, listen: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _loadLatest() async {
    final id = _interviewId;
    if (id == null || id.trim().isEmpty) {
      setState(() {
        _isLoading = false;
        _error = 'No interview was selected.';
      });
      return;
    }

    if (!_hasProviderScope) {
      setState(() {
        _isLoading = false;
        _error = null;
      });
      return;
    }

    if (_interview == null) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final latest = await ref
          .read(interviewsRepositoryProvider)
          .getInterviewById(id);

      JobOpportunityModel? booking;
      if (latest != null && latest.bookingId.isNotEmpty) {
        try {
          booking = await ref
              .read(jobsRepositoryProvider)
              .getJobDetails(latest.bookingId);
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (latest != null) {
          _interview = latest;
          _booking = booking;
          _error = null;
        } else {
          _error = 'This interview request could not be found.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error =
            'Unable to refresh interview details: ${PhoneNumberUtils.sanitizeErrorMessage(e.toString())}';
      });
    }
  }

  Future<List<InterviewModel>> _loadExistingInterviewsForConflictCheck() async {
    if (!_hasProviderScope) return const [];
    final cached = ref.read(interviewsListProvider).asData?.value;
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    try {
      return await ref.read(interviewsListProvider.future);
    } catch (_) {
      return cached ?? const [];
    }
  }

  Future<void> _acceptInterview() async {
    final interview = _interview;
    if (interview == null || !interview.canAccept || _isProcessing) return;

    final existingInterviews = await _loadExistingInterviewsForConflictCheck();
    if (!mounted) return;
    final conflict = interview.findOverlapWith(existingInterviews);
    if (conflict != null) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Schedule Conflict Detected'),
          content: Text(
            'This ${interview.type == 'TRIAL' ? 'trial' : 'interview'} overlaps with your already confirmed ${conflict.type == 'TRIAL' ? 'trial' : 'interview'} at ${_formatTime(conflict.displayTime)}. Decline this slot or propose a non-overlapping time.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Accept Interview?'),
        content: const Text(
          'This confirms your availability for the scheduled interview or '
          'trial. The customer confirms the final booking after it is '
          'completed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Back'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm Accept'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      final updated = await ref
          .read(interviewsRepositoryProvider)
          .acceptInterview(interview.id);
      if (!mounted) return;
      setState(() {
        _interview = updated;
        _isProcessing = false;
      });
      ref.invalidate(interviewsListProvider);
      await ref.read(jobsStateProvider.notifier).loadOpportunities();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Interview accepted. The customer will confirm the booking after '
            'the interview or trial.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ref.invalidate(interviewsListProvider);
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to accept interview: ${PhoneNumberUtils.sanitizeErrorMessage(e.toString())}',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _proposeAlternateTime() async {
    final interview = _interview;
    if (interview == null || !interview.canPropose || _isProcessing) return;

    final now = DateTime.now();
    final baseDate =
        interview.effectiveStartTime?.toLocal() ?? now.add(const Duration(days: 1));
    final initialDate = baseDate.isAfter(now)
        ? baseDate
        : now.add(const Duration(days: 1));

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (pickedTime == null || !mounted) return;

    final proposedLocal = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (!proposedLocal.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please choose a future date and time.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final existingInterviews = await _loadExistingInterviewsForConflictCheck();
    if (!mounted) return;
    final conflict = InterviewModel.findOverlapForWindow(
      start: proposedLocal,
      existing: existingInterviews,
      excludeInterviewId: interview.id,
      defaultDurationMinutes: interview.durationMinutes,
    );
    if (conflict != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cannot propose this time: overlaps with confirmed interview at ${_formatTime(conflict.displayTime)}.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final updated = await ref
          .read(interviewsRepositoryProvider)
          .proposeInterviewSlot(
            interview.id,
            proposedAt: proposedLocal.toUtc().toIso8601String(),
          );
      if (!mounted) return;
      setState(() {
        _interview = updated;
        _isProcessing = false;
      });
      ref.invalidate(interviewsListProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alternate interview time proposed to the customer.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to propose time: ${PhoneNumberUtils.sanitizeErrorMessage(e.toString())}',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _declineInterview() async {
    final interview = _interview;
    if (interview == null || !interview.canDecline || _isProcessing) return;

    final reasonController = TextEditingController();
    String? validationError;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Decline Interview'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Please state the reason for declining:'),
              const SizedBox(height: 8),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'e.g. Schedule conflict',
                  border: const OutlineInputBorder(),
                  errorText: validationError,
                ),
                onChanged: (_) {
                  if (validationError != null) {
                    setDialogState(() => validationError = null);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Back'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                if (reasonController.text.trim().isEmpty) {
                  setDialogState(
                    () => validationError =
                        'Please state the reason for declining.',
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Confirm Decline'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      final updated = await ref
          .read(interviewsRepositoryProvider)
          .declineInterview(interview.id, reason: reasonController.text.trim());
      if (!mounted) return;
      setState(() {
        _interview = updated;
        _isProcessing = false;
      });
      ref.invalidate(interviewsListProvider);
      await ref.read(jobsStateProvider.notifier).loadOpportunities();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Interview request declined.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to decline interview: ${_message(e)}'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  String _message(Object error) {
    return PhoneNumberUtils.sanitizeErrorMessage(error.toString());
  }

  String _formatTime(String raw, {String? state, String? fallback}) {
    final effectiveRaw = raw.trim().isNotEmpty ? raw : (fallback ?? '');
    if (effectiveRaw.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(effectiveRaw)?.toLocal();
      if (parsed != null) {
        const months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];
        final monthStr = months[parsed.month - 1];
        final hour = parsed.hour > 12
            ? parsed.hour - 12
            : (parsed.hour == 0 ? 12 : parsed.hour);
        final ampm = parsed.hour >= 12 ? 'PM' : 'AM';
        final minute = parsed.minute.toString().padLeft(2, '0');
        return '${parsed.day} $monthStr ${parsed.year}, $hour:$minute $ampm';
      }
      return effectiveRaw;
    }

    if (state != null && state.trim().isNotEmpty) {
      switch (state.toLowerCase()) {
        case 'upcoming':
          return 'Upcoming';
        case 'current':
          return 'In Progress';
        case 'failed':
          return 'Declined / Cancelled';
        case 'done':
          return 'Completed';
      }
    }
    return 'Schedule pending';
  }

  String? _resolveTimelineFallback(
    InterviewTimelineEntry entry,
    InterviewModel interview,
  ) {
    final label = entry.label.toLowerCase();
    if (label.contains('request') || label.contains('creat')) {
      return interview.createdAt;
    } else if (label.contains('schedul') || label.contains('confirm')) {
      return interview.scheduledAt ?? interview.preferredAt;
    } else if (label.contains('propos') || label.contains('reschedul')) {
      return interview.proposedAt;
    } else if (label.contains('complet')) {
      return interview.completedAt;
    } else if (label.contains('cancel') || label.contains('declin')) {
      return interview.cancelledAt ?? interview.updatedAt;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final interview = _interview;
    final allInterviews = _hasProviderScope
        ? (ref.watch(interviewsListProvider).asData?.value ??
              const <InterviewModel>[])
        : const <InterviewModel>[];
    final conflictingInterview = (interview != null && interview.canAccept)
        ? interview.findOverlapWith(allInterviews)
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textNavy,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Interview Details',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.textNavy,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.textNavy),
            onPressed: _isProcessing ? null : _loadLatest,
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading && interview == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : interview == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: AppColors.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _error ?? 'Unable to load interview details.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textBody),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadLatest,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.amber.shade300),
                        ),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _HeroCard(interview: interview),
                    const SizedBox(height: 14),
                    _DetailsCard(interview: interview, formatTime: _formatTime),
                    const SizedBox(height: 14),
                    _ShiftScheduleCard(
                      interview: interview,
                      booking: _booking,
                    ),
                    if (interview.note != null &&
                        interview.note!.trim().isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _ContentCard(
                        title: 'Customer Note',
                        child: Text(
                          interview.note!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textBody,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                    if (interview.declineReason != null &&
                        interview.declineReason!.trim().isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _ContentCard(
                        title: 'Decline Reason',
                        child: Text(
                          interview.declineReason!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textBody,
                          ),
                        ),
                      ),
                    ],
                    if (interview.cancelReason != null &&
                        interview.cancelReason!.trim().isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _ContentCard(
                        title: 'Cancellation Reason',
                        child: Text(
                          interview.cancelReason!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textBody,
                          ),
                        ),
                      ),
                    ],
                    if (interview.timeline.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _ContentCard(
                        title: 'Timeline',
                        child: Column(
                          children: interview.timeline
                              .map(
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.circle,
                                        size: 7,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          entry.label,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textBody,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _formatTime(
                                          entry.time,
                                          state: entry.state,
                                          fallback: _resolveTimelineFallback(
                                            entry,
                                            interview,
                                          ),
                                        ),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                    if (conflictingInterview != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        key: const Key('interviewConflictBanner'),
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEF4444)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.event_busy_rounded,
                              color: Color(0xFFDC2626),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Schedule Conflict: Overlaps with your confirmed ${conflictingInterview.type == 'TRIAL' ? 'trial' : 'interview'} at ${_formatTime(conflictingInterview.displayTime)}.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF991B1B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (interview.canAccept || interview.canDecline)
                      Row(
                        children: [
                          if (interview.canDecline)
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: OutlinedButton(
                                  onPressed: _isProcessing
                                      ? null
                                      : _declineInterview,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(
                                      color: AppColors.error,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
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
                          if (interview.canDecline && interview.canAccept)
                            const SizedBox(width: 12),
                          if (interview.canAccept)
                            Expanded(
                              flex: 2,
                              child: SizedBox(
                                height: 48,
                                child: ElevatedButton(
                                  key: const Key('acceptInterviewButton'),
                                  onPressed: (_isProcessing ||
                                          conflictingInterview != null)
                                      ? null
                                      : _acceptInterview,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _isProcessing
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(
                                          conflictingInterview != null
                                              ? 'Time Conflict'
                                              : 'Accept Interview',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    if (interview.canPropose) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton.icon(
                          key: const Key('proposeAlternateTimeButton'),
                          onPressed: _isProcessing ? null : _proposeAlternateTime,
                          icon: const Icon(Icons.schedule_rounded, size: 18),
                          label: const Text(
                            'Propose New Time',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (!interview.canAccept &&
                        !interview.canDecline &&
                        interview.isPending) ...[
                      const Text(
                        'This request is waiting for the next scheduling step.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.interview});

  final InterviewModel interview;

  @override
  Widget build(BuildContext context) {
    final isConfirmed = interview.status == 'CONFIRMED';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF4FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  interview.type == 'TRIAL' ? 'Trial' : 'Interview',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A5F),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isConfirmed
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  interview.statusLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: isConfirmed
                        ? const Color(0xFF15803D)
                        : const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Booking ${DisplayFormatters.formatBookingReference(interview.bookingId)}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textNavy,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Verified Household',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.interview, required this.formatTime});

  final InterviewModel interview;
  final String Function(String) formatTime;

  @override
  Widget build(BuildContext context) {
    return _ContentCard(
      title: 'Schedule & Format',
      child: Column(
        children: [
          _DetailRow(
            icon: Icons.calendar_today_rounded,
            label: 'Preferred',
            value: formatTime(interview.preferredAt),
          ),
          if (interview.scheduledAt != null) ...[
            const SizedBox(height: 12),
            _DetailRow(
              icon: Icons.event_available_rounded,
              label: 'Scheduled',
              value: formatTime(interview.scheduledAt!),
            ),
          ],
          if (interview.proposedAt != null) ...[
            const SizedBox(height: 12),
            _DetailRow(
              icon: Icons.update_rounded,
              label: 'Proposed',
              value: formatTime(interview.proposedAt!),
            ),
          ],
          const SizedBox(height: 12),
          _DetailRow(
            icon: Icons.info_outline_rounded,
            label: 'Requested By',
            value: interview.requestedBy.toDisplayLabel(),
          ),
        ],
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
        Icon(icon, size: 18, color: AppColors.primaryDark),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textNavy,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ShiftScheduleCard extends StatelessWidget {
  const _ShiftScheduleCard({
    required this.interview,
    this.booking,
  });

  final InterviewModel interview;
  final JobOpportunityModel? booking;

  @override
  Widget build(BuildContext context) {
    final startDate = booking?.startDate ?? 'To be confirmed upon booking hire';
    final timings = booking?.timings ?? '08:00 AM - 12:00 PM';
    final engagement = booking?.engagementType ?? 'Daily Shift';
    final area = booking?.areaName ?? 'Customer Locality';

    return _ContentCard(
      title: 'Shift Schedule & Service Scope',
      child: Column(
        children: [
          _DetailRow(
            icon: Icons.calendar_month_rounded,
            label: 'Shift Start Date',
            value: startDate,
          ),
          const SizedBox(height: 12),
          _DetailRow(
            icon: Icons.access_time_rounded,
            label: 'Shift Timings',
            value: '$timings (IST)',
          ),
          const SizedBox(height: 12),
          _DetailRow(
            icon: Icons.work_outline_rounded,
            label: 'Engagement Format',
            value: engagement,
          ),
          const SizedBox(height: 12),
          _DetailRow(
            icon: Icons.location_on_outlined,
            label: 'Service Location',
            value: area,
          ),
        ],
      ),
    );
  }
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textNavy,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
