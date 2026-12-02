import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/features/interviews/data/models/interview_model.dart';
import 'package:sevanest_worker_app/features/interviews/domain/repositories/interviews_repository.dart';

final interviewsRepositoryProvider = Provider<InterviewsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return InterviewsRepositoryImpl(apiClient: apiClient);
});

class InterviewsRepositoryImpl implements InterviewsRepository {
  final ApiClient apiClient;

  InterviewsRepositoryImpl({required this.apiClient});

  @override
  Future<List<InterviewModel>> getInterviews({
    int page = 1,
    int limit = 20,
    String? status,
    String? type,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'limit': limit,
      if (status != null && status.isNotEmpty) 'status': status,
      if (type != null && type.isNotEmpty) 'type': type,
    };

    final res = await apiClient.get(
      '/api/v1/workers/me/interviews',
      queryParams: query,
    );

    if (res != null && res is Map<String, dynamic>) {
      final list = res['data'] ?? res['items'] ?? res['interviews'];
      if (list is List) {
        return list
            .map((e) => InterviewModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } else if (res is List) {
      return res
          .map((e) => InterviewModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return const [];
  }

  @override
  Future<InterviewModel?> getInterviewById(String interviewId) async {
    final res = await apiClient.get(
      '/api/v1/workers/me/interviews/$interviewId',
    );
    if (res != null && res is Map<String, dynamic>) {
      final data = res['data'] ?? res;
      return InterviewModel.fromJson(data as Map<String, dynamic>);
    }
    return null;
  }

  @override
  Future<InterviewModel> acceptInterview(String interviewId) async {
    final res = await apiClient.post(
      '/api/v1/workers/me/interviews/$interviewId/accept',
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    return InterviewModel.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<InterviewModel> declineInterview(
    String interviewId, {
    required String reason,
  }) async {
    final res = await apiClient.post(
      '/api/v1/workers/me/interviews/$interviewId/decline',
      body: {'reason': reason.trim()},
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    return InterviewModel.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<InterviewModel> proposeInterviewSlot(
    String interviewId, {
    required String proposedAt,
    String? note,
  }) async {
    final res = await apiClient.post(
      '/api/v1/workers/me/interviews/$interviewId/propose',
      body: {
        'proposedAt': proposedAt,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    return InterviewModel.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<InterviewModel> cancelInterview(
    String interviewId, {
    required String reason,
  }) async {
    final res = await apiClient.post(
      '/api/v1/workers/me/interviews/$interviewId/cancel',
      body: {'reason': reason.trim()},
    );
    final data = res is Map<String, dynamic> ? (res['data'] ?? res) : res;
    return InterviewModel.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<List<InterviewModel>> getBookingInterviews(String bookingId) async {
    final res = await apiClient.get('/api/v1/bookings/$bookingId/interviews');
    if (res != null && res is Map<String, dynamic>) {
      final list = res['data'] ?? res['items'] ?? res['interviews'];
      if (list is List) {
        return list
            .map((e) => InterviewModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } else if (res is List) {
      return res
          .map((e) => InterviewModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return const [];
  }
}
