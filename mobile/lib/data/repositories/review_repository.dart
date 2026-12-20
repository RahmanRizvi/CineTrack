import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../core/network/dio_client.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/app_database.dart';
import '../../core/storage/local_cache_service.dart';
import '../../core/sync/sync_queue_dao.dart';
import '../models/movie_model.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';

class ReviewRepository {
  ReviewRepository(
    this._dioClient,
    this._appDb,
    this._cache,
    this._queue,
  );

  final DioClient _dioClient;
  final AppDatabase _appDb;
  final LocalCacheService _cache;
  final SyncQueueDao _queue;
  final _uuid = const Uuid();

  Future<List<ReviewModel>> fetchMyReviews({
    required int currentUserId,
    int? ratingFilter,
  }) async {
    try {
      final res = await _dioClient.dio.get<Map<String, dynamic>>('/my-reviews');
      final list = (res.data?['data'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map((j) => ReviewModel.fromJson(j, currentUserId: currentUserId))
          .toList();
      await _cache.upsertReviewsFromServer(list);
    } catch (_) {
      // Offline fallback reads local SQLite
    }
    return _cache.getMyLocalReviews(rating: ratingFilter);
  }

  Future<ReviewModel> saveReview({
    required MovieModel movie,
    required UserModel currentUser,
    required double rating,
    String? title,
    String? body,
    ReviewModel? existing,
  }) async {
    await _cache.cacheMovies([movie]);
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final localId = existing?.localId ?? _uuid.v4();
    final serverId = existing?.serverId;

    final localReview = ReviewModel(
      localId: localId,
      serverId: serverId,
      movieId: movie.id,
      userId: currentUser.id,
      authorName: currentUser.name,
      rating: rating,
      title: title?.trim().isEmpty == true ? null : title?.trim(),
      body: body?.trim().isEmpty == true ? null : body?.trim(),
      isMine: true,
      syncStatus: serverId == null ? 'pending_create' : 'pending_update',
      updatedAt: nowIso,
      movie: movie,
    );

    await db.insert(
      'reviews_local',
      localReview.toSqfliteMap(isDeleted: 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    final payload = {
      'rating': rating,
      'title': localReview.title,
      'body': localReview.body,
      'local_id': localId,
      'client_updated_at': nowIso,
    };

    try {
      final res = serverId == null
          ? await _dioClient.dio.post<Map<String, dynamic>>(
              '/movies/${movie.id}/reviews',
              data: payload,
            )
          : await _dioClient.dio.put<Map<String, dynamic>>(
              '/reviews/$serverId',
              data: payload,
            );

      final synced = ReviewModel.fromJson(
        res.data!['data'] as Map<String, dynamic>,
        currentUserId: currentUser.id,
      );

      final updatedLocal = ReviewModel(
        localId: localId,
        serverId: synced.serverId,
        movieId: movie.id,
        userId: currentUser.id,
        authorName: currentUser.name,
        rating: synced.rating,
        title: synced.title,
        body: synced.body,
        isMine: true,
        syncStatus: 'synced',
        updatedAt: synced.updatedAt,
        movie: movie,
      );

      await db.insert(
        'reviews_local',
        updatedLocal.toSqfliteMap(isDeleted: 0),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Update cached movie aggregate rating if returned
      final summary = res.data?['movie_rating_summary'];
      if (summary is Map<String, dynamic>) {
        await db.update(
          'movies_cache',
          {
            'average_rating': (summary['average_rating'] as num).toDouble(),
            'reviews_count': (summary['reviews_count'] as num).toInt(),
          },
          where: 'id = ?',
          whereArgs: [movie.id],
        );
      }

      return updatedLocal;
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.isNetworkError) {
        await _queue.enqueue(
          entityType: 'review',
          localEntityId: localId,
          operation: serverId == null ? 'create' : 'update',
          endpoint: serverId == null
              ? '/movies/${movie.id}/reviews'
              : '/reviews/{server_id}',
          httpMethod: serverId == null ? 'POST' : 'PUT',
          payload: payload,
          clientUpdatedAt: nowIso,
        );
        return localReview;
      }
      rethrow;
    }
  }

  Future<void> deleteReview(ReviewModel review) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    if (review.serverId == null) {
      await db.delete(
        'reviews_local',
        where: 'local_id = ?',
        whereArgs: [review.localId],
      );
      await db.delete(
        'sync_queue',
        where: 'entity_type = ? AND local_entity_id = ?',
        whereArgs: ['review', review.localId],
      );
      return;
    }

    await db.update(
      'reviews_local',
      {
        'is_deleted': 1,
        'sync_status': 'pending_delete',
        'updated_at': nowIso,
      },
      where: 'local_id = ?',
      whereArgs: [review.localId],
    );

    try {
      await _dioClient.dio.delete<void>('/reviews/${review.serverId}');
      await db.delete(
        'reviews_local',
        where: 'local_id = ?',
        whereArgs: [review.localId],
      );
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.isNetworkError) {
        await _queue.enqueue(
          entityType: 'review',
          localEntityId: review.localId,
          operation: 'delete',
          endpoint: '/reviews/{server_id}',
          httpMethod: 'DELETE',
          payload: const {},
          clientUpdatedAt: nowIso,
        );
        return;
      }
      rethrow;
    }
  }
}

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(
    ref.watch(dioClientProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(localCacheServiceProvider),
    ref.watch(syncQueueDaoProvider),
  );
});
