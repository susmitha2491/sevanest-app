import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/core/config/core_providers.dart';
import 'package:sevanest_worker_app/core/network/api_client.dart';
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/ratings/domain/repositories/ratings_repository.dart';

final ratingsRepositoryProvider = Provider<RatingsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return RatingsRepositoryImpl(apiClient: apiClient);
});

class RatingsRepositoryImpl implements RatingsRepository {
  RatingsRepositoryImpl({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<RatingSummaryModel> getRatingSummary() async {
    try {
      final response = await apiClient.get(
        '/api/v1/workers/me/ratings/summary',
      );
      if (response != null && response is Map<String, dynamic>) {
        final data = response['data'] ?? response;
        return RatingSummaryModel.fromJson(data as Map<String, dynamic>);
      }
    } catch (_) {
      // Backend fallback or default summary
    }
    return const RatingSummaryModel();
  }

  @override
  Future<List<RatingItemModel>> getRatingsList({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await apiClient.get(
        '/api/v1/workers/me/ratings',
        queryParams: {'page': page, 'limit': limit},
      );
      if (response != null && response is Map<String, dynamic>) {
        final rawList =
            response['data'] ?? response['items'] ?? response['ratings'];
        if (rawList is List) {
          return rawList
              .map(
                (item) =>
                    RatingItemModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
        }
      }
    } catch (_) {
      // On network failure or offline, return empty list rather than fake reviews
    }
    return const [];
  }

  @override
  Future<RatingItemModel?> getRatingForBooking(String bookingId) async {
    try {
      final response = await apiClient.get(
        '/api/v1/ratings/bookings/$bookingId',
      );
      if (response != null && response is Map<String, dynamic>) {
        final data = response['data'] ?? response;
        return RatingItemModel.fromJson(data as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }
}
