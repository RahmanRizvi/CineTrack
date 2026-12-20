import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/sync/sync_manager.dart';
import '../../../data/models/review_model.dart';
import '../../../data/repositories/review_repository.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../insights_profile/viewmodels/insights_profile_viewmodel.dart';

class MyReviewsState {
  const MyReviewsState({
    this.reviews = const [],
    this.ratingFilter,
    this.isLoading = false,
    this.error,
  });

  final List<ReviewModel> reviews;
  final int? ratingFilter;
  final bool isLoading;
  final String? error;

  MyReviewsState copyWith({
    List<ReviewModel>? reviews,
    int? ratingFilter,
    bool clearFilter = false,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return MyReviewsState(
      reviews: reviews ?? this.reviews,
      ratingFilter: clearFilter ? null : (ratingFilter ?? this.ratingFilter),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class MyReviewsViewModel extends Notifier<MyReviewsState> {
  @override
  MyReviewsState build() {
    Future.microtask(load);
    return const MyReviewsState(isLoading: true);
  }

  Future<void> load({int? ratingFilter, bool keepFilter = true}) async {
    final activeFilter = keepFilter ? state.ratingFilter : ratingFilter;
    state = state.copyWith(
      isLoading: true,
      ratingFilter: activeFilter,
      clearFilter: !keepFilter && ratingFilter == null,
      clearError: true,
    );
    try {
      final userId = ref.read(authViewModelProvider).user?.id ?? 0;
      final list = await ref.read(reviewRepositoryProvider).fetchMyReviews(
            currentUserId: userId,
            ratingFilter: activeFilter,
          );
      state = state.copyWith(reviews: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateReview({
    required ReviewModel review,
    required double rating,
    String? title,
    String? body,
  }) async {
    final user = ref.read(authViewModelProvider).user;
    final movie = review.movie;
    if (user == null || movie == null) return;

    await ref.read(reviewRepositoryProvider).saveReview(
          movie: movie,
          currentUser: user,
          rating: rating,
          title: title,
          body: body,
          existing: review,
        );
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await load();
    ref.invalidate(insightsProfileViewModelProvider);
  }

  Future<void> deleteReview(ReviewModel review) async {
    await ref.read(reviewRepositoryProvider).deleteReview(review);
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await load();
    ref.invalidate(insightsProfileViewModelProvider);
  }
}

final myReviewsViewModelProvider =
    NotifierProvider<MyReviewsViewModel, MyReviewsState>(
  MyReviewsViewModel.new,
);
