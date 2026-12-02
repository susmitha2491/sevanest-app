import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/features/active_work/presentation/state/work_booking_state.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/data/repositories/jobs_repository_impl.dart';

class JobsState {
  const JobsState({
    this.opportunities = const [],
    this.selectedJob,
    this.activeFilter = 'ALL',
    this.isLoading = false,
    this.isProcessingAction = false,
    this.errorMessage,
    this.successMessage,
  });

  final List<JobOpportunityModel> opportunities;
  final JobOpportunityModel? selectedJob;
  final String activeFilter; // 'ALL', 'NEW', 'SCHEDULED', 'HISTORY'
  final bool isLoading;
  final bool isProcessingAction;
  final String? errorMessage;
  final String? successMessage;

  int get allCount =>
      opportunities.where((j) => j.status.toUpperCase() != 'DECLINED').length;

  int get newCount => opportunities.where((j) => j.isPendingMatch).length;

  int get scheduledCount => opportunities.where((j) {
    final s = j.status.toUpperCase();
    return s == 'INTERVIEW_SET' ||
        s == 'INTERVIEW_TRIAL_SCHEDULED' ||
        s == 'TRIAL_SCHEDULED' ||
        s == 'INTERVIEW_SCHEDULED' ||
        (s == 'MATCHED' && j.hasWorkerResponded);
  }).length;

  int get historyCount => opportunities.where((j) {
    final s = j.status.toUpperCase();
    return s == 'CONFIRMED' ||
        s == 'ACTIVE' ||
        s == 'COMPLETED' ||
        s == 'FINISHED' ||
        s == 'CANCELLED' ||
        s == 'DECLINED' ||
        s == 'REPLACED' ||
        s == 'INTERVIEW_TRIAL_COMPLETED';
  }).length;

  List<JobOpportunityModel> get filteredOpportunities {
    switch (activeFilter) {
      case 'NEW':
        return opportunities.where((j) => j.isPendingMatch).toList();
      case 'SCHEDULED':
        return opportunities.where((j) {
          final s = j.status.toUpperCase();
          return s == 'INTERVIEW_SET' ||
              s == 'INTERVIEW_TRIAL_SCHEDULED' ||
              s == 'TRIAL_SCHEDULED' ||
              s == 'INTERVIEW_SCHEDULED' ||
              (s == 'MATCHED' && j.hasWorkerResponded);
        }).toList();
      case 'HISTORY':
        return opportunities.where((j) {
          final s = j.status.toUpperCase();
          return s == 'CONFIRMED' ||
              s == 'ACTIVE' ||
              s == 'COMPLETED' ||
              s == 'FINISHED' ||
              s == 'CANCELLED' ||
              s == 'DECLINED' ||
              s == 'REPLACED' ||
              s == 'INTERVIEW_TRIAL_COMPLETED';
        }).toList();
      default:
        return opportunities
            .where((j) => j.status.toUpperCase() != 'DECLINED')
            .toList();
    }
  }

  JobsState copyWith({
    List<JobOpportunityModel>? opportunities,
    JobOpportunityModel? selectedJob,
    String? activeFilter,
    bool? isLoading,
    bool? isProcessingAction,
    String? errorMessage,
    String? successMessage,
    bool clearErrors = false,
  }) {
    return JobsState(
      opportunities: opportunities ?? this.opportunities,
      selectedJob: selectedJob ?? this.selectedJob,
      activeFilter: activeFilter ?? this.activeFilter,
      isLoading: isLoading ?? this.isLoading,
      isProcessingAction: isProcessingAction ?? this.isProcessingAction,
      errorMessage: clearErrors ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearErrors
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}

class JobsNotifier extends Notifier<JobsState> {
  @override
  JobsState build() {
    return const JobsState();
  }

  Future<void> loadOpportunities() async {
    state = state.copyWith(isLoading: true, clearErrors: true);
    final repository = ref.read(jobsRepositoryProvider);
    try {
      final list = await repository.getOpportunities();
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, opportunities: list);
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load booking requests: $e',
      );
    }
  }

  void setFilter(String filter) {
    state = state.copyWith(activeFilter: filter);
  }

  void selectJob(JobOpportunityModel job) {
    state = state.copyWith(selectedJob: job);
  }

  Future<JobOpportunityModel?> acceptJob(String jobId) async {
    if (state.isProcessingAction) return null;
    state = state.copyWith(isProcessingAction: true, clearErrors: true);
    final repository = ref.read(jobsRepositoryProvider);
    try {
      final accepted = await repository.acceptJob(jobId);
      final refreshedList = await repository.getOpportunities();
      if (!ref.mounted) return null;
      JobOpportunityModel latest = accepted;
      for (final job in refreshedList) {
        if (job.id == accepted.id) {
          latest = job;
          break;
        }
      }
      state = state.copyWith(
        isProcessingAction: false,
        opportunities: refreshedList,
        selectedJob: latest,
        successMessage:
            'Job accepted. Waiting for the customer to schedule an interview.',
      );
      try {
        await ref.read(workBookingStateProvider.notifier).loadBookings();
      } catch (_) {}
      return latest;
    } catch (e) {
      if (!ref.mounted) return null;
      final message = e is Failure ? e.message : 'Failed to accept booking: $e';
      state = state.copyWith(isProcessingAction: false, errorMessage: message);
      return null;
    }
  }

  Future<bool> declineJob(String jobId, {String? reason}) async {
    state = state.copyWith(isProcessingAction: true, clearErrors: true);
    final repository = ref.read(jobsRepositoryProvider);
    try {
      await repository.declineJob(jobId, reason: reason);
      final refreshedList = await repository.getOpportunities();
      if (!ref.mounted) return false;
      state = state.copyWith(
        isProcessingAction: false,
        opportunities: refreshedList,
        successMessage: 'Job opportunity declined.',
      );
      try {
        await ref.read(workBookingStateProvider.notifier).loadBookings();
      } catch (_) {}
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      final message = e is Failure
          ? e.message
          : 'Failed to decline booking: $e';
      state = state.copyWith(isProcessingAction: false, errorMessage: message);
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(clearErrors: true);
  }

  void reset() {
    state = const JobsState();
  }
}

final jobsStateProvider = NotifierProvider<JobsNotifier, JobsState>(
  JobsNotifier.new,
);
