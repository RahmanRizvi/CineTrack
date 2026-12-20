import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/models/review_model.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../../data/repositories/movie_repository.dart';
import '../../catalog/viewmodels/catalog_viewmodel.dart';
import '../../home/viewmodels/home_viewmodel.dart';

class AdminState {
  const AdminState({
    this.movies = const [],
    this.genres = const [],
    this.reviews = const [],
    this.isLoading = false,
    this.error,
  });

  final List<MovieModel> movies;
  final List<GenreModel> genres;
  final List<ReviewModel> reviews;
  final bool isLoading;
  final String? error;

  AdminState copyWith({
    List<MovieModel>? movies,
    List<GenreModel>? genres,
    List<ReviewModel>? reviews,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AdminState(
      movies: movies ?? this.movies,
      genres: genres ?? this.genres,
      reviews: reviews ?? this.reviews,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AdminViewModel extends Notifier<AdminState> {
  @override
  AdminState build() {
    Future.microtask(loadAll);
    return const AdminState(isLoading: true);
  }

  Future<void> loadAll() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait([
        ref.read(movieRepositoryProvider).fetchCatalog(perPage: 50, sort: 'newest'),
        ref.read(movieRepositoryProvider).fetchGenres(),
        ref.read(adminRepositoryProvider).fetchAllReviews(),
      ]);
      state = state.copyWith(
        movies: (results[0] as PaginatedMovies).items,
        genres: results[1] as List<GenreModel>,
        reviews: results[2] as List<ReviewModel>,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> saveMovie({
    int? movieId,
    required String title,
    required String synopsis,
    required int releaseYear,
    required int runtimeMinutes,
    required String director,
    required String castSummary,
    String? posterUrl,
    required List<int> genreIds,
  }) async {
    final repo = ref.read(adminRepositoryProvider);
    if (movieId == null) {
      await repo.createMovie(
        title: title,
        synopsis: synopsis,
        releaseYear: releaseYear,
        runtimeMinutes: runtimeMinutes,
        director: director,
        castSummary: castSummary,
        posterUrl: posterUrl,
        genreIds: genreIds,
      );
    } else {
      await repo.updateMovie(
        movieId: movieId,
        title: title,
        synopsis: synopsis,
        releaseYear: releaseYear,
        runtimeMinutes: runtimeMinutes,
        director: director,
        castSummary: castSummary,
        posterUrl: posterUrl,
        genreIds: genreIds,
      );
    }
    await loadAll();
    ref.invalidate(homeViewModelProvider);
    ref.invalidate(catalogViewModelProvider);
  }

  Future<void> deleteMovie(int movieId) async {
    await ref.read(adminRepositoryProvider).deleteMovie(movieId);
    await loadAll();
    ref.invalidate(homeViewModelProvider);
    ref.invalidate(catalogViewModelProvider);
  }

  Future<void> moderateDeleteReview(int reviewId) async {
    await ref.read(adminRepositoryProvider).moderateDeleteReview(reviewId);
    await loadAll();
  }
}

final adminViewModelProvider =
    NotifierProvider<AdminViewModel, AdminState>(AdminViewModel.new);
