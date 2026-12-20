import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/repositories/movie_repository.dart';

class CatalogState {
  const CatalogState({
    this.movies = const [],
    this.genres = const [],
    this.search = '',
    this.selectedGenreId,
    this.minRating,
    this.yearFrom,
    this.sort = 'rating_desc',
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isFromCache = false,
    this.error,
  });

  final List<MovieModel> movies;
  final List<GenreModel> genres;
  final String search;
  final int? selectedGenreId;
  final double? minRating;
  final int? yearFrom;
  final String sort;
  final int currentPage;
  final int lastPage;
  final int total;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isFromCache;
  final String? error;

  bool get hasMore => currentPage < lastPage;
  bool get hasActiveFilters =>
      selectedGenreId != null || minRating != null || yearFrom != null;

  CatalogState copyWith({
    List<MovieModel>? movies,
    List<GenreModel>? genres,
    String? search,
    int? selectedGenreId,
    bool clearGenre = false,
    double? minRating,
    bool clearMinRating = false,
    int? yearFrom,
    bool clearYearFrom = false,
    String? sort,
    int? currentPage,
    int? lastPage,
    int? total,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isFromCache,
    String? error,
    bool clearError = false,
  }) {
    return CatalogState(
      movies: movies ?? this.movies,
      genres: genres ?? this.genres,
      search: search ?? this.search,
      selectedGenreId: clearGenre ? null : (selectedGenreId ?? this.selectedGenreId),
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      yearFrom: clearYearFrom ? null : (yearFrom ?? this.yearFrom),
      sort: sort ?? this.sort,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isFromCache: isFromCache ?? this.isFromCache,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CatalogViewModel extends Notifier<CatalogState> {
  @override
  CatalogState build() {
    Future.microtask(initialize);
    return const CatalogState(isLoading: true);
  }

  MovieRepository get _repo => ref.read(movieRepositoryProvider);

  Future<void> initialize() async {
    final genres = await _repo.fetchGenres();
    state = state.copyWith(genres: genres);
    await loadFirstPage();
  }

  Future<void> loadFirstPage() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repo.fetchCatalog(
        search: state.search,
        genreId: state.selectedGenreId,
        minRating: state.minRating,
        yearFrom: state.yearFrom,
        sort: state.sort,
        page: 1,
      );
      state = state.copyWith(
        movies: result.items,
        currentPage: result.currentPage,
        lastPage: result.lastPage,
        total: result.total,
        isFromCache: result.isFromCache,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore || state.isLoading) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final result = await _repo.fetchCatalog(
        search: state.search,
        genreId: state.selectedGenreId,
        minRating: state.minRating,
        yearFrom: state.yearFrom,
        sort: state.sort,
        page: state.currentPage + 1,
      );
      state = state.copyWith(
        movies: [...state.movies, ...result.items],
        currentPage: result.currentPage,
        lastPage: result.lastPage,
        total: result.total,
        isLoadingMore: false,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> updateSearch(String query) async {
    state = state.copyWith(search: query);
    await loadFirstPage();
  }

  Future<void> applyGenreFilter(int? genreId) async {
    state = state.copyWith(
      selectedGenreId: genreId,
      clearGenre: genreId == null,
    );
    await loadFirstPage();
  }

  Future<void> applyFilters({
    int? genreId,
    double? minRating,
    int? yearFrom,
    required String sort,
  }) async {
    state = state.copyWith(
      selectedGenreId: genreId,
      clearGenre: genreId == null,
      minRating: minRating,
      clearMinRating: minRating == null,
      yearFrom: yearFrom,
      clearYearFrom: yearFrom == null,
      sort: sort,
    );
    await loadFirstPage();
  }

  Future<void> resetFilters() async {
    state = state.copyWith(
      search: '',
      clearGenre: true,
      clearMinRating: true,
      clearYearFrom: true,
      sort: 'rating_desc',
    );
    await loadFirstPage();
  }
}

final catalogViewModelProvider =
    NotifierProvider<CatalogViewModel, CatalogState>(CatalogViewModel.new);
