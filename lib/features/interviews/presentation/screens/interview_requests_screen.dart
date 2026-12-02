import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/app/route_names.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/display_formatters.dart';
import 'package:sevanest_worker_app/features/interviews/data/models/interview_model.dart';
import 'package:sevanest_worker_app/features/interviews/presentation/state/interviews_state.dart';

class InterviewRequestsScreen extends ConsumerStatefulWidget {
  const InterviewRequestsScreen({super.key});

  @override
  ConsumerState<InterviewRequestsScreen> createState() =>
      _InterviewRequestsScreenState();
}

class _InterviewRequestsScreenState
    extends ConsumerState<InterviewRequestsScreen> {
  String _activeTab = 'all';

  List<InterviewModel> _filtered(List<InterviewModel> interviews) {
    switch (_activeTab) {
      case 'pending':
        return interviews
            .where(
              (item) =>
                  item.isPending || item.allowedActions.contains('accept'),
            )
            .toList();
      case 'confirmed':
        return interviews.where((item) => item.status == 'CONFIRMED').toList();
      case 'completed':
        return interviews.where((item) => item.status == 'COMPLETED').toList();
      default:
        return interviews;
    }
  }

  String _formatTime(String raw) {
    if (raw.trim().isEmpty) return 'Schedule pending';
    final parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return raw;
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

  void _openDetails(InterviewModel interview) {
    Navigator.pushNamed(
      context,
      RouteNames.interviewDetail,
      arguments: interview,
    );
  }

  @override
  Widget build(BuildContext context) {
    final interviewsAsync = ref.watch(interviewsListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: AppColors.textNavy,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Interview Requests',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textNavy,
              ),
            ),
            Text(
              'Two-Way Coordination',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: interviewsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (error, _) => _ErrorState(
            message: 'Unable to load interview requests: $error',
            onRetry: () => ref.invalidate(interviewsListProvider),
          ),
          data: (interviews) {
            final filtered = _filtered(interviews);
            return Column(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _TabChip(
                          label: 'All (${interviews.length})',
                          value: 'all',
                          selectedValue: _activeTab,
                          onSelected: (value) =>
                              setState(() => _activeTab = value),
                        ),
                        const SizedBox(width: 8),
                        _TabChip(
                          label: 'Action Required',
                          value: 'pending',
                          selectedValue: _activeTab,
                          onSelected: (value) =>
                              setState(() => _activeTab = value),
                        ),
                        const SizedBox(width: 8),
                        _TabChip(
                          label: 'Confirmed',
                          value: 'confirmed',
                          selectedValue: _activeTab,
                          onSelected: (value) =>
                              setState(() => _activeTab = value),
                        ),
                        const SizedBox(width: 8),
                        _TabChip(
                          label: 'Completed',
                          value: 'completed',
                          selectedValue: _activeTab,
                          onSelected: (value) =>
                              setState(() => _activeTab = value),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async =>
                        ref.invalidate(interviewsListProvider),
                    child: filtered.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 100),
                              Icon(
                                Icons.event_note_outlined,
                                size: 48,
                                color: AppColors.primary.withAlpha(120),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                interviews.isEmpty
                                    ? 'No interview requests yet'
                                    : 'No interview requests in this category',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textHeadline,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 32),
                                child: Text(
                                  'When a customer schedules an interview or '
                                  'trial for your accepted job, it will appear '
                                  'here.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              final conflict = item.isPending
                                  ? item.findOverlapWith(interviews)
                                  : null;
                              return _InterviewCard(
                                interview: item,
                                formattedTime: _formatTime(item.displayTime),
                                hasScheduleConflict: conflict != null,
                                onTap: () => _openDetails(item),
                              );
                            },
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.value,
    required this.selectedValue,
    required this.onSelected,
  });

  final String label;
  final String value;
  final String selectedValue;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = selectedValue == value;
    return GestureDetector(
      onTap: () => onSelected(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.textNavy : AppColors.background,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textBody,
          ),
        ),
      ),
    );
  }
}

class _InterviewCard extends StatelessWidget {
  const _InterviewCard({
    required this.interview,
    required this.formattedTime,
    this.hasScheduleConflict = false,
    required this.onTap,
  });

  final InterviewModel interview;
  final String formattedTime;
  final bool hasScheduleConflict;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final needsAction = interview.canAccept;
    final isConfirmed = interview.status == 'CONFIRMED';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: needsAction ? const Color(0xFFF59E0B) : AppColors.borderLight,
          width: needsAction ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  interview.type == 'TRIAL' ? 'Trial Session' : 'Interview',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textNavy,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: needsAction
                      ? const Color(0xFFFEF3C7)
                      : isConfirmed
                      ? const Color(0xFFDCFCE7)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  interview.statusLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: needsAction
                        ? const Color(0xFF92400E)
                        : isConfirmed
                        ? const Color(0xFF15803D)
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Booking ${DisplayFormatters.formatBookingReference(interview.bookingId)}',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  formattedTime,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          if (interview.note != null && interview.note!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              interview.note!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.textBody),
            ),
          ],
          if (hasScheduleConflict) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.event_busy_rounded,
                    size: 14,
                    color: Color(0xFFB91C1C),
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Time conflict with another confirmed interview',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textNavy,
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                needsAction ? 'Review & Accept' : 'View Details',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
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
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textBody),
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
