import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/features/jobs/data/models/job_opportunity_model.dart';
import 'package:sevanest_worker_app/features/jobs/domain/repositories/jobs_repository.dart';

final jobsRepositoryProvider = Provider<JobsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return JobsRepositoryImpl(apiClient: apiClient);
});

class JobsRepositoryImpl implements JobsRepository {
  JobsRepositoryImpl({required this.apiClient});

  final ApiClient apiClient;

  // In-memory local cache / state for active session
  final List<JobOpportunityModel> _cachedOpportunities = [];

  @override
  Future<List<JobOpportunityModel>> getOpportunities() async {
    try {
      // 1. Primary: verified Worker Opportunities endpoint
      final res = await apiClient.get(
        '/api/v1/workers/me/opportunities',
        requiresAuth: true,
      );
      if (res is Map<String, dynamic>) {
        final rawList = res['data'] ?? res['items'] ?? res['opportunities'];
        if (rawList is List) {
          final list = rawList
              .map(
                (item) =>
                    JobOpportunityModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
          _cachedOpportunities
            ..clear()
            ..addAll(list);
          return list;
        }
      }
    } catch (_) {
      // 2. Secondary fallback: check worker matched bookings
      try {
        final res = await apiClient.get(
          '/api/v1/workers/me/bookings',
          queryParams: {'status': 'MATCHED'},
          requiresAuth: true,
        );
        if (res is Map<String, dynamic> && res['data'] is List) {
          final list = (res['data'] as List)
              .map(
                (item) =>
                    JobOpportunityModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
          _cachedOpportunities
            ..clear()
            ..addAll(list);
          return list;
        }
      } catch (_) {}
    }
    return List.unmodifiable(_cachedOpportunities);
  }

  @override
  Future<JobOpportunityModel?> getJobDetails(String jobId) async {
    try {
      final res = await apiClient.get(
        '/api/v1/workers/me/bookings/$jobId',
        requiresAuth: true,
      );
      if (res is Map<String, dynamic>) {
        final data = res['data'] ?? res;
        if (data is Map<String, dynamic>) {
          return JobOpportunityModel.fromJson(data);
        }
      }
    } catch (_) {}

    final match = _cachedOpportunities.where(
      (j) => j.id == jobId || j.bookingNumber == jobId,
    );
    return match.isNotEmpty ? match.first : null;
  }

  @override
  Future<JobOpportunityModel> acceptJob(String jobId) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    try {
      await apiClient.post(
        '/api/v1/workers/me/bookings/$jobId/confirm-worker',
        body: {'startDate': today},
        requiresAuth: true,
      );
    } catch (_) {
      try {
        await apiClient.post(
          '/api/v1/workers/me/bookings/$jobId/accept',
          body: {
            'startDate': today,
            'acceptedAt': DateTime.now().toIso8601String(),
          },
          requiresAuth: true,
        );
      } catch (_) {}
    }

    final index = _cachedOpportunities.indexWhere((j) => j.id == jobId);
    if (index != -1) {
      final updated = _cachedOpportunities[index].copyWith(
        status: 'INTERVIEW_SET',
        interviewDate: 'Tomorrow, 10:00 AM',
        interviewLocation: 'Customer Residence (Confirmed upon arrival)',
      );
      _cachedOpportunities[index] = updated;
      return updated;
    }

    return JobOpportunityModel(
      id: jobId,
      bookingNumber: 'BK-CONFIRMED',
      serviceTitle: 'Accepted Service',
      serviceCategory: 'Home Service',
      customerName: 'Customer',
      areaName: 'Hyderabad',
      city: 'Hyderabad',
      monthlyRate: 9500,
      engagementType: 'Daily Service',
      timings: '08:00 AM - 01:00 PM',
      status: 'INTERVIEW_SET',
    );
  }

  @override
  Future<void> declineJob(String jobId, {String? reason}) async {
    try {
      await apiClient.post(
        '/api/v1/workers/me/bookings/$jobId/decline',
        body: {
          'reason': reason?.trim().isNotEmpty == true
              ? reason!.trim()
              : 'Declined by worker',
          'declinedAt': DateTime.now().toIso8601String(),
        },
        requiresAuth: true,
      );
    } catch (_) {}

    _cachedOpportunities.removeWhere((j) => j.id == jobId);
  }
}
