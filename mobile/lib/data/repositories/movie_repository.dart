import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/local_cache_service.dart';
import '../models/movie_model.dart';
import '../models/review_model.dart';
import '../models/watchlist_model.dart';

class MovieRepository {
  MovieRepository(this._dioClient, this._cache);

  final DioClient _dioClient;
  final LocalCacheService _cache;

  Future<List<GenreModel>> fetchGenres() async {
    try {
      final res = await _dioClient.dio.get<Map<String, dynamic>>('/genres');
      final genres = (res.data?['data'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(GenreModel.fromJson)
          .toList();
      await _cache.cacheGenres(genres);
      return genres;
    } catch (_) {
      return _cache.getCachedGenres();
    }
  }

  Future<HomeFeedModel> fetchHomeFeed() async {
    try {
      final results = await Future.wait([
        _dioClient.dio.get<Map<String, dynamic>>('/movies/home'),
        _dioClient.dio.get<Map<String, dynamic>>('/genres'),
      ]);
      final data = results[0].data?['data'] as Map<String, dynamic>;
      final genres = (results[1].data?['data'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(GenreModel.fromJson)
          .toList();

      final featured = _parseMovies(data['featured']);
      final topRated = _parseMovies(data['top_rated']);
      final recentlyAdded = _parseMovies(data['recently_added']);
      final upNext = (data['up_next'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(WatchlistItemModel.fromJson)
          .toList();

      await _cache.cacheGenres(genres);
      await _cache.cacheMovies([...featured, ...topRated, ...recentlyAdded]);
      await _cache.upsertWatchlistFromServer(upNext);

      return HomeFeedModel(
        featured: featured,
        topRated: topRated,
        recentlyAdded: recentlyAdded,
        upNext: upNext,
        genres: genres,
      );
    } catch (_) {
      final genres = await _cache.getCachedGenres();
      final topRated = await _cache.queryCachedMovies(sort: 'rating_desc', limit: 12);
      final recentlyAdded = await _cache.queryCachedMovies(sort: 'newest', limit: 12);
      final watchlist = await _cache.getLocalWatchlist();
      final upNext = watchlist
          .where((w) => w.status == 'want_to_watch' || w.status == 'watching')
          .take(10)
          .toList();

      return HomeFeedModel(
        featured: topRated.take(6).toList(),
        topRated: topRated,
        recentlyAdded: recentlyAdded,
        upNext: upNext,
        genres: genres,
        isFromCache: true,
      );
    }
  }

  Future<PaginatedMovies> fetchCatalog({
    String? search,
    int? genreId,
    int? yearFrom,
    int? yearTo,
    double? minRating,
    String sort = 'rating_desc',
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final params = <String, dynamic>{
        'sort': sort,
        'page': page,
        'per_page': perPage,
      };
      if (search != null && search.trim().isNotEmpty) {
        params['search'] = search.trim();
      }
      if (genreId != null) params['genre_id'] = genreId;
      if (yearFrom != null) params['year_from'] = yearFrom;
      if (yearTo != null) params['year_to'] = yearTo;
      if (minRating != null) params['min_rating'] = minRating;

      final res = await _dioClient.dio.get<Map<String, dynamic>>(
        '/movies',
        queryParameters: params,
      );
      final items = _parseMovies(res.data?['data']);
      final meta = res.data?['meta'] as Map<String, dynamic>? ?? {};

      await _cache.cacheMovies(items);

      return PaginatedMovies(
        items: items,
        currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
        lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
        total: (meta['total'] as num?)?.toInt() ?? items.length,
      );
    } catch (_) {
      final cached = await _cache.queryCachedMovies(
        search: search,
        genreId: genreId,
        yearFrom: yearFrom,
        yearTo: yearTo,
        minRating: minRating,
        sort: sort,
      );
      return PaginatedMovies(
        items: cached,
        currentPage: 1,
        lastPage: 1,
        total: cached.length,
        isFromCache: true,
      );
    }
  }

  Future<MovieDetailModel> fetchMovieDetail(
    int movieId, {
    required int currentUserId,
  }) async {
    try {
      final res = await _dioClient.dio.get<Map<String, dynamic>>('/movies/$movieId');
      final data = res.data!['data'] as Map<String, dynamic>;
      final movie = MovieModel.fromJson(data);

      final serverWatchlist = data['user_watchlist'] is Map<String, dynamic>
          ? WatchlistItemModel.fromJson(data['user_watchlist'] as Map<String, dynamic>)
          : null;
      final serverReview = data['user_review'] is Map<String, dynamic>
          ? ReviewModel.fromJson(
              data['user_review'] as Map<String, dynamic>,
              currentUserId: currentUserId,
            )
          : null;
      final recentReviews = (data['recent_reviews'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map((r) => ReviewModel.fromJson(r, currentUserId: currentUserId))
          .toList();

      await _cache.cacheMovies([movie]);
      if (serverWatchlist != null) {
        await _cache.upsertWatchlistFromServer([serverWatchlist]);
      }
      await _cache.upsertReviewsFromServer(recentReviews);

      // Prefer local pending records if the user edited offline
      final localWatchlist = await _cache.getLocalWatchlistForMovie(movieId);
      final localReviews = await _cache.getLocalReviewsForMovie(movieId);
      final myLocalReview = localReviews.where((r) => r.isMine).firstOrNull;

      return MovieDetailModel(
        movie: movie,
        userWatchlist: localWatchlist ?? serverWatchlist,
        userReview: myLocalReview ?? serverReview,
        recentReviews: localReviews.isNotEmpty ? localReviews : recentReviews,
      );
    } catch (_) {
      final cachedMovie = await _cache.getCachedMovieById(movieId);
      if (cachedMovie == null) {
        throw ApiException(
          'Movie details are not cached offline yet. Connect to load this title.',
          isNetworkError: true,
        );
      }
      final localWatchlist = await _cache.getLocalWatchlistForMovie(movieId);
      final localReviews = await _cache.getLocalReviewsForMovie(movieId);
      final myReview = localReviews.where((r) => r.isMine).firstOrNull;

      return MovieDetailModel(
        movie: cachedMovie,
        userWatchlist: localWatchlist,
        userReview: myReview,
        recentReviews: localReviews,
        isFromCache: true,
      );
    }
  }

  List<MovieModel> _parseMovies(dynamic raw) {
    return (raw as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(MovieModel.fromJson)
        .toList();
  }
}

final movieRepositoryProvider = Provider<MovieRepository>((ref) {
  return MovieRepository(
    ref.watch(dioClientProvider),
    ref.watch(localCacheServiceProvider),
  );
});
