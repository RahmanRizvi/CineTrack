import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/local_cache_service.dart';
import '../models/movie_model.dart';
import '../models/review_model.dart';

class AdminRepository {
  AdminRepository(this._dioClient, this._cache);

  final DioClient _dioClient;
  final LocalCacheService _cache;

  Future<MovieModel> createMovie({
    required String title,
    required String synopsis,
    required int releaseYear,
    required int runtimeMinutes,
    required String director,
    required String castSummary,
    String? posterUrl,
    required List<int> genreIds,
  }) async {
    try {
      final res = await _dioClient.dio.post<Map<String, dynamic>>(
        '/admin/movies',
        data: {
          'title': title.trim(),
          'synopsis': synopsis.trim(),
          'release_year': releaseYear,
          'runtime_minutes': runtimeMinutes,
          'director': director.trim(),
          'cast_summary': castSummary.trim(),
          'poster_url': posterUrl?.trim().isEmpty == true ? null : posterUrl?.trim(),
          'genre_ids': genreIds,
        },
      );
      final movie = MovieModel.fromJson(res.data!['data'] as Map<String, dynamic>);
      await _cache.cacheMovies([movie]);
      return movie;
    } catch (e) {
      throw DioClient.mapDioError(e);
    }
  }

  Future<MovieModel> updateMovie({
    required int movieId,
    required String title,
    required String synopsis,
    required int releaseYear,
    required int runtimeMinutes,
    required String director,
    required String castSummary,
    String? posterUrl,
    required List<int> genreIds,
  }) async {
    try {
      final res = await _dioClient.dio.put<Map<String, dynamic>>(
        '/admin/movies/$movieId',
        data: {
          'title': title.trim(),
          'synopsis': synopsis.trim(),
          'release_year': releaseYear,
          'runtime_minutes': runtimeMinutes,
          'director': director.trim(),
          'cast_summary': castSummary.trim(),
          'poster_url': posterUrl?.trim().isEmpty == true ? null : posterUrl?.trim(),
          'genre_ids': genreIds,
        },
      );
      final movie = MovieModel.fromJson(res.data!['data'] as Map<String, dynamic>);
      await _cache.cacheMovies([movie]);
      return movie;
    } catch (e) {
      throw DioClient.mapDioError(e);
    }
  }

  Future<void> deleteMovie(int movieId) async {
    try {
      await _dioClient.dio.delete<void>('/admin/movies/$movieId');
      await _cache.deleteCachedMovies([movieId]);
    } catch (e) {
      throw DioClient.mapDioError(e);
    }
  }

  Future<List<ReviewModel>> fetchAllReviews({String? search}) async {
    try {
      final res = await _dioClient.dio.get<Map<String, dynamic>>(
        '/admin/reviews',
        queryParameters: search != null && search.trim().isNotEmpty
            ? {'search': search.trim(), 'per_page': 50}
            : {'per_page': 50},
      );
      return (res.data?['data'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ReviewModel.fromJson)
          .toList();
    } catch (e) {
      throw DioClient.mapDioError(e);
    }
  }

  Future<void> moderateDeleteReview(int reviewId) async {
    try {
      await _dioClient.dio.delete<void>('/admin/reviews/$reviewId');
    } catch (e) {
      throw DioClient.mapDioError(e);
    }
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(
    ref.watch(dioClientProvider),
    ref.watch(localCacheServiceProvider),
  );
});
