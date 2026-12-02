import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sevanest_worker_app/features/ratings/data/models/rating_model.dart';
import 'package:sevanest_worker_app/features/ratings/data/repositories/ratings_repository_impl.dart';

class RatingsState {
  const RatingsState({
    this.summary = const RatingSummaryModel(),
    this.ratings = const [],
    this.selectedRating,
    this.isLoading = false,
    this.errorMessage,
    this.lastRefreshedAt,
  });

  final RatingSummaryModel summary;
  final List<RatingItemModel> ratings;
  final RatingItemModel? selectedRating;
  final bool isLoading;
  final String? errorMessage;
  final DateTime? lastRefreshedAt;

  RatingsState copyWith({
    RatingSummaryModel? summary,
    List<RatingItemModel>? ratings,
    RatingItemModel? selectedRating,
    bool? isLoading,
    String? errorMessage,
    DateTime? lastRefreshedAt,
    bool clearErrors = false,
    bool clearSelected = false,
  }) {
    return RatingsState(
      summary: summary ?? this.summary,
      ratings: ratings ?? this.ratings,
      selectedRating: clearSelected
          ? null
          : (selectedRating ?? this.selectedRating),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearErrors ? null : (errorMessage ?? this.errorMessage),
      lastRefreshedAt: lastRefreshedAt ?? this.lastRefreshedAt,
    );
  }
}

class RatingsNotifier extends Notifier<RatingsState> {
  @override
  RatingsState build() {
    return const RatingsState();
  }

  Future<void> loadRatings() async {
    state = state.copyWith(isLoading: true, clearErrors: true);
    final repo = ref.read(ratingsRepositoryProvider);

    try {
      final summary = await repo.getRatingSummary();
      final list = await repo.getRatingsList();
      if (!ref.mounted) return;
      state = state.copyWith(
        summary: summary,
        ratings: list,
        isLoading: false,
        lastRefreshedAt: DateTime.now(),
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load ratings: ${e.toString()}',
      );
    }
  }

  void selectRating(RatingItemModel? rating) {
    state = state.copyWith(
      selectedRating: rating,
      clearSelected: rating == null,
    );
  }

  void reset() {
    state = const RatingsState();
  }
}

final ratingsStateProvider = NotifierProvider<RatingsNotifier, RatingsState>(
  RatingsNotifier.new,
);
