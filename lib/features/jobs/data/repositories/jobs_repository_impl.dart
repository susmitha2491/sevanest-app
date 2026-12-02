import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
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

  void clearCache() {
    _cachedOpportunities.clear();
  }

  @override
  Future<List<JobOpportunityModel>> getOpportunities() async {
    final Map<String, JobOpportunityModel> merged = {};

    // 1. Fetch newly offered job opportunities
    try {
      final res = await apiClient.get(
        '/api/v1/workers/me/opportunities',
        requiresAuth: true,
      );
      if (res is Map<String, dynamic>) {
        final rawList = res['data'] ?? res['items'] ?? res['opportunities'];
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              final opp = JobOpportunityModel.fromJson(item);
              if (opp.id.isNotEmpty) {
                merged[opp.id] = opp;
              }
            }
          }
        }
      }
    } catch (_) {}

    // 2. Fetch worker bookings (scheduled trials, confirmed work, history)
    try {
      final res = await apiClient.get(
        '/api/v1/workers/me/bookings',
        requiresAuth: true,
      );
      if (res is Map<String, dynamic>) {
        final rawList = res['data'] ?? res['items'] ?? res['bookings'];
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              final opp = JobOpportunityModel.fromJson(item);
              if (opp.id.isNotEmpty) {
                // If it already exists from opportunities, retain the more updated status
                merged[opp.id] = opp;
              }
            }
          }
        }
      }
    } catch (_) {}

    final list = merged.values.toList();
    if (list.isNotEmpty) {
      _cachedOpportunities
        ..clear()
        ..addAll(list);
      return list;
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
    final cachedIdx = _cachedOpportunities.indexWhere((j) => j.id == jobId);
    final cached = cachedIdx != -1 ? _cachedOpportunities[cachedIdx] : null;

    // Worker offer acceptance. `confirm-worker` is a customer/post-trial
    // action and must never be used here. The request body is required by the
    // contract but no acceptance field is defined, so send an empty object.
    final apiResult = await apiClient.post(
      '/api/v1/workers/me/bookings/$jobId/accept',
      body: const <String, dynamic>{},
      requiresAuth: true,
    );

    if (apiResult is Map<String, dynamic>) {
      final data = apiResult['data'] ?? apiResult['booking'] ?? apiResult;
      if (data is Map<String, dynamic> && data['id'] != null) {
        final parsed = JobOpportunityModel.fromJson(data);
        if (cachedIdx != -1) {
          _cachedOpportunities[cachedIdx] = parsed;
        } else {
          _cachedOpportunities.add(parsed);
        }
        return parsed;
      }
    }

    if (cached != null) {
      // The backend confirmed the acceptance with no model body. Return the
      // last server snapshot unchanged; the caller refreshes before rendering.
      // Never invent workerRespondedAt or advance the status locally.
      return cached;
    }

    throw const ServerFailure(
      message:
          'The booking was accepted, but the updated booking details were not '
          'returned. Please refresh your opportunities.',
    );
  }

  @override
  Future<void> declineJob(String jobId, {String? reason}) async {
    await apiClient.post(
      '/api/v1/workers/me/bookings/$jobId/decline',
      body: {
        'reason': reason?.trim().isNotEmpty == true
            ? reason!.trim()
            : 'Declined by worker',
      },
      requiresAuth: true,
    );
    _cachedOpportunities.removeWhere((j) => j.id == jobId);
  }
}
