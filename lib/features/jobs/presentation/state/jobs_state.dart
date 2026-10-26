import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  List<JobOpportunityModel> get filteredOpportunities {
    switch (activeFilter) {
      case 'NEW':
        return opportunities
            .where((j) => j.status == 'NEW' || j.status == 'PENDING_REVIEW')
            .toList();
      case 'SCHEDULED':
        return opportunities.where((j) => j.status == 'INTERVIEW_SET').toList();
      case 'HISTORY':
        return opportunities
            .where((j) => j.status == 'CONFIRMED' || j.status == 'DECLINED')
            .toList();
      default:
        return opportunities.where((j) => j.status != 'DECLINED').toList();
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
      state = state.copyWith(isLoading: false, opportunities: list);
    } catch (e) {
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
    state = state.copyWith(isProcessingAction: true, clearErrors: true);
    final repository = ref.read(jobsRepositoryProvider);
    try {
      final updated = await repository.acceptJob(jobId);
      final updatedList = state.opportunities.map((j) {
        return j.id == jobId ? updated : j;
      }).toList();
      state = state.copyWith(
        isProcessingAction: false,
        opportunities: updatedList,
        selectedJob: updated,
        successMessage: 'Opportunity accepted! Interview scheduled.',
      );
      return updated;
    } catch (e) {
      state = state.copyWith(
        isProcessingAction: false,
        errorMessage: 'Failed to accept booking: $e',
      );
      return null;
    }
  }

  Future<bool> declineJob(String jobId, {String? reason}) async {
    state = state.copyWith(isProcessingAction: true, clearErrors: true);
    final repository = ref.read(jobsRepositoryProvider);
    try {
      await repository.declineJob(jobId, reason: reason);
      final updatedList = state.opportunities.map((j) {
        return j.id == jobId ? j.copyWith(status: 'DECLINED') : j;
      }).toList();
      state = state.copyWith(
        isProcessingAction: false,
        opportunities: updatedList,
        successMessage: 'Job opportunity declined.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessingAction: false,
        errorMessage: 'Failed to decline booking: $e',
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(clearErrors: true);
  }
}

final jobsStateProvider = NotifierProvider<JobsNotifier, JobsState>(
  JobsNotifier.new,
);
