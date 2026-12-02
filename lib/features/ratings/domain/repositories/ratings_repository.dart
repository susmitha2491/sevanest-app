import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';

abstract class RatingsRepository {
  Future<RatingSummaryModel> getRatingSummary();
  Future<List<RatingItemModel>> getRatingsList({int page = 1, int limit = 20});
  Future<RatingItemModel?> getRatingForBooking(String bookingId);
}
