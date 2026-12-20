import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/collection_model.dart';
import '../../data/models/movie_model.dart';
import '../../data/models/review_model.dart';
import '../../data/models/watchlist_model.dart';
import '../network/dio_client.dart';
import '../providers/core_providers.dart';
import '../storage/app_database.dart';
import '../storage/local_cache_service.dart';
import 'sync_queue_dao.dart';

class SyncState {
  const SyncState({
    this.isSyncing = false,
    this.pendingCount = 0,
    this.lastSyncAt,
    this.lastError,
  });

  final bool isSyncing;
  final int pendingCount;
  final String? lastSyncAt;
  final String? lastError;

  SyncState copyWith({
    bool? isSyncing,
    int? pendingCount,
    String? lastSyncAt,
    String? lastError,
    bool clearError = false,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class SyncManager extends Notifier<SyncState> {
  @override
  SyncState build() {
    Future.microtask(refreshStatus);
    return const SyncState();
  }

  AppDatabase get _appDb => ref.read(appDatabaseProvider);
  LocalCacheService get _cache => ref.read(localCacheServiceProvider);
  SyncQueueDao get _queue => ref.read(syncQueueDaoProvider);
  DioClient get _dioClient => ref.read(dioClientProvider);

  Future<void> refreshStatus() async {
    final count = await _queue.countPending();
    final lastSync = await _appDb.getMeta('last_sync_at');
    state = state.copyWith(pendingCount: count, lastSyncAt: lastSync);
  }

  Future<bool> syncNow({int? currentUserId}) async {
    if (state.isSyncing) return false;

    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      await _flushQueue();
      await _pullDelta(currentUserId: currentUserId);
      final count = await _queue.countPending();
      final lastSync = await _appDb.getMeta('last_sync_at');
      state = state.copyWith(
        isSyncing: false,
        pendingCount: count,
        lastSyncAt: lastSync,
        clearError: true,
      );
      return true;
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      final count = await _queue.countPending();
      state = state.copyWith(
        isSyncing: false,
        pendingCount: count,
        lastError: apiErr.message,
      );
      return false;
    }
  }

  Future<void> _flushQueue() async {
    final jobs = await _queue.getPendingJobs();
    final db = await _appDb.database;

    for (final job in jobs) {
      try {
        final resolvedEndpoint = await _resolveDynamicEndpoint(job);
        if (resolvedEndpoint == null) {
          // Parent entity was never created on server; drop obsolete job safely.
          await _queue.removeJob(job.id);
          continue;
        }

        final response = await _dioClient.dio.request<Map<String, dynamic>>(
          resolvedEndpoint,
          data: job.httpMethod == 'DELETE' ? null : job.payload,
          options: Options(method: job.httpMethod),
        );

        await _reconcileSuccess(db, job, response.data);
        await _queue.removeJob(job.id);
      } on DioException catch (dioErr) {
        final mapped = DioClient.mapDioError(dioErr);
        if (mapped.statusCode == 409 && mapped.responseData is Map<String, dynamic>) {
          // Last-Write-Wins: server has newer timestamp -> accept server version locally
          await _reconcileSuccess(
            db,
            job,
            mapped.responseData as Map<String, dynamic>,
          );
          await _queue.removeJob(job.id);
          continue;
        }
        if (mapped.statusCode == 404 && job.operation == 'delete') {
          await _queue.removeJob(job.id);
          continue;
        }
        await _queue.recordFailure(job.id, mapped.message);
        if (mapped.isNetworkError || mapped.statusCode == 401) {
          rethrow;
        }
        // Drop permanently invalid 422/403 jobs after recording so queue doesn't deadlock
        if (mapped.statusCode == 422 || mapped.statusCode == 403) {
          await _queue.removeJob(job.id);
        }
      }
    }
  }

  Future<String?> _resolveDynamicEndpoint(SyncQueueJob job) async {
    final db = await _appDb.database;
    var endpoint = job.endpoint;

    if (endpoint.contains('{server_id}')) {
      final table = switch (job.entityType) {
        'watchlist' => 'watchlist_local',
        'review' => 'reviews_local',
        'collection' || 'collection_movie' => 'collections_local',
        _ => null,
      };
      if (table == null) return null;

      final lookupId = job.entityType == 'collection_movie'
          ? (job.payload['collection_local_id'] as String? ?? job.localEntityId)
          : job.localEntityId;

      final rows = await db.query(
        table,
        columns: ['server_id'],
        where: 'local_id = ?',
        whereArgs: [lookupId],
        limit: 1,
      );
      final serverId = rows.isNotEmpty ? (rows.first['server_id'] as num?)?.toInt() : null;
      if (serverId == null) return null;
      endpoint = endpoint.replaceAll('{server_id}', serverId.toString());
    }

    return endpoint;
  }

  Future<void> _reconcileSuccess(
    dynamic db,
    SyncQueueJob job,
    Map<String, dynamic>? responseBody,
  ) async {
    final data = responseBody?['data'];

    if (job.entityType == 'watchlist') {
      if (job.operation == 'delete') {
        await db.delete(
          'watchlist_local',
          where: 'local_id = ?',
          whereArgs: [job.localEntityId],
        );
      } else if (data is Map<String, dynamic>) {
        final item = WatchlistItemModel.fromJson(data);
        await db.update(
          'watchlist_local',
          {
            'server_id': item.serverId,
            'status': item.status,
            'priority': item.priority,
            'is_favorite': item.isFavorite ? 1 : 0,
            'personal_note': item.personalNote,
            'watched_at': item.watchedAt,
            'sync_status': 'synced',
            'updated_at': item.updatedAt,
          },
          where: 'local_id = ?',
          whereArgs: [job.localEntityId],
        );
      }
    } else if (job.entityType == 'review') {
      if (job.operation == 'delete') {
        await db.delete(
          'reviews_local',
          where: 'local_id = ?',
          whereArgs: [job.localEntityId],
        );
      } else if (data is Map<String, dynamic>) {
        final review = ReviewModel.fromJson(data);
        await db.update(
          'reviews_local',
          {
            'server_id': review.serverId,
            'rating': review.rating,
            'title': review.title,
            'body': review.body,
            'sync_status': 'synced',
            'updated_at': review.updatedAt,
          },
          where: 'local_id = ?',
          whereArgs: [job.localEntityId],
        );
      }
    } else if (job.entityType == 'collection') {
      if (job.operation == 'delete') {
        await db.delete(
          'collections_local',
          where: 'local_id = ?',
          whereArgs: [job.localEntityId],
        );
        await db.delete(
          'collection_movies_local',
          where: 'collection_local_id = ?',
          whereArgs: [job.localEntityId],
        );
      } else if (data is Map<String, dynamic>) {
        final col = MovieCollectionModel.fromJson(data);
        await db.update(
          'collections_local',
          {
            'server_id': col.serverId,
            'name': col.name,
            'description': col.description,
            'sync_status': 'synced',
            'updated_at': col.updatedAt,
          },
          where: 'local_id = ?',
          whereArgs: [job.localEntityId],
        );
      }
    } else if (job.entityType == 'collection_movie') {
      final colLocalId = job.payload['collection_local_id'] as String?;
      final movieId = (job.payload['movie_id'] as num?)?.toInt();
      if (colLocalId != null && movieId != null) {
        if (job.operation == 'remove_movie') {
          await db.delete(
            'collection_movies_local',
            where: 'collection_local_id = ? AND movie_id = ?',
            whereArgs: [colLocalId, movieId],
          );
        } else {
          await db.update(
            'collection_movies_local',
            {'sync_status': 'synced', 'is_deleted': 0},
            where: 'collection_local_id = ? AND movie_id = ?',
            whereArgs: [colLocalId, movieId],
          );
        }
      }
    }
  }

  Future<void> _pullDelta({int? currentUserId}) async {
    final since = await _appDb.getMeta('last_sync_at');
    final res = await _dioClient.dio.get<Map<String, dynamic>>(
      '/sync/pull',
      queryParameters: since != null ? {'since': since} : null,
    );

    final data = res.data?['data'] as Map<String, dynamic>?;
    if (data == null) return;

    final genres = (data['genres'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(GenreModel.fromJson)
        .toList();
    if (genres.isNotEmpty) {
      await _cache.cacheGenres(genres);
    }

    final movies = (data['movies'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(MovieModel.fromJson)
        .toList();
    if (movies.isNotEmpty) {
      await _cache.cacheMovies(movies);
    }

    final deletedMovieIds = (data['deleted_movie_ids'] as List? ?? [])
        .map((e) => (e as num).toInt())
        .toList();
    await _cache.deleteCachedMovies(deletedMovieIds);

    final watchlistItems = (data['watchlist_items'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(WatchlistItemModel.fromJson)
        .toList();
    await _cache.upsertWatchlistFromServer(watchlistItems);

    final myReviews = (data['my_reviews'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((r) => ReviewModel.fromJson(r, currentUserId: currentUserId))
        .toList();
    await _cache.upsertReviewsFromServer(myReviews);

    final collections = (data['collections'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(MovieCollectionModel.fromJson)
        .toList();
    await _cache.upsertCollectionsFromServer(collections);

    final db = await _appDb.database;
    for (final id in (data['deleted_watchlist_ids'] as List? ?? [])) {
      await db.delete(
        'watchlist_local',
        where: 'server_id = ? AND sync_status = ?',
        whereArgs: [(id as num).toInt(), 'synced'],
      );
    }
    for (final id in (data['deleted_review_ids'] as List? ?? [])) {
      await db.delete(
        'reviews_local',
        where: 'server_id = ? AND sync_status = ?',
        whereArgs: [(id as num).toInt(), 'synced'],
      );
    }
    for (final id in (data['deleted_collection_ids'] as List? ?? [])) {
      await db.delete(
        'collections_local',
        where: 'server_id = ? AND sync_status = ?',
        whereArgs: [(id as num).toInt(), 'synced'],
      );
    }

    final serverTime = data['server_time'] as String? ??
        DateTime.now().toUtc().toIso8601String();
    await _appDb.setMeta('last_sync_at', serverTime);
  }
}

final syncManagerProvider = NotifierProvider<SyncManager, SyncState>(
  SyncManager.new,
);
