import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/sync/sync_manager.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/repositories/movie_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/watchlist_repository.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../../insights_profile/viewmodels/insights_profile_viewmodel.dart';
import '../../reviews/viewmodels/my_reviews_viewmodel.dart';
import '../../watchlist/viewmodels/watchlist_viewmodel.dart';

class MovieDetailViewModel extends AsyncNotifier<MovieDetailModel> {
  MovieDetailViewModel(this.movieId);

  final int movieId;

  @override
  Future<MovieDetailModel> build() async {
    final userId = ref.watch(authViewModelProvider).user?.id ?? 0;
    return ref
        .watch(movieRepositoryProvider)
        .fetchMovieDetail(movieId, currentUserId: userId);
  }

  Future<void> refresh() async {
    final userId = ref.read(authViewModelProvider).user?.id ?? 0;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(movieRepositoryProvider)
          .fetchMovieDetail(movieId, currentUserId: userId),
    );
  }

  Future<void> saveWatchlist({
    required String status,
    String priority = 'medium',
    bool isFavorite = false,
    String? personalNote,
    String? watchedAt,
  }) async {
    final detail = state.asData?.value;
    if (detail == null) return;

    final saved = await ref.read(watchlistRepositoryProvider).upsertWatchlistItem(
          movie: detail.movie,
          status: status,
          priority: priority,
          isFavorite: isFavorite,
          personalNote: personalNote,
          watchedAt: watchedAt,
        );

    state = AsyncData(detail.copyWith(userWatchlist: saved));
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    ref.invalidate(watchlistViewModelProvider);
    ref.invalidate(homeViewModelProvider);
    ref.invalidate(insightsProfileViewModelProvider);
  }

  Future<void> removeWatchlist() async {
    final detail = state.asData?.value;
    final current = detail?.userWatchlist;
    if (detail == null || current == null) return;

    await ref.read(watchlistRepositoryProvider).removeWatchlistItem(current);
    state = AsyncData(detail.copyWith(clearWatchlist: true));
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    ref.invalidate(watchlistViewModelProvider);
    ref.invalidate(homeViewModelProvider);
    ref.invalidate(insightsProfileViewModelProvider);
  }

  Future<void> saveReview({
    required double rating,
    String? title,
    String? body,
  }) async {
    final detail = state.asData?.value;
    final user = ref.read(authViewModelProvider).user;
    if (detail == null || user == null) return;

    final saved = await ref.read(reviewRepositoryProvider).saveReview(
          movie: detail.movie,
          currentUser: user,
          rating: rating,
          title: title,
          body: body,
          existing: detail.userReview,
        );

    final others = detail.recentReviews
        .where((r) => !r.isMine && r.localId != saved.localId)
        .toList();
    state = AsyncData(
      detail.copyWith(
        userReview: saved,
        recentReviews: [saved, ...others],
      ),
    );
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    ref.invalidate(myReviewsViewModelProvider);
    ref.invalidate(insightsProfileViewModelProvider);
    // Refresh in background to sync recalculated aggregate rating if online
    Future.microtask(refresh);
  }

  Future<void> deleteOwnReview() async {
    final detail = state.asData?.value;
    final review = detail?.userReview;
    if (detail == null || review == null) return;

    await ref.read(reviewRepositoryProvider).deleteReview(review);
    final remaining =
        detail.recentReviews.where((r) => r.localId != review.localId).toList();
    state = AsyncData(
      detail.copyWith(clearReview: true, recentReviews: remaining),
    );
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    ref.invalidate(myReviewsViewModelProvider);
    ref.invalidate(insightsProfileViewModelProvider);
  }
}

final movieDetailViewModelProvider = AsyncNotifierProvider.family<
    MovieDetailViewModel, MovieDetailModel, int>(
  MovieDetailViewModel.new,
);
