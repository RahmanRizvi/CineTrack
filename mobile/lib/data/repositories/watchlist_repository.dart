import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../core/network/dio_client.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/app_database.dart';
import '../../core/storage/local_cache_service.dart';
import '../../core/sync/sync_queue_dao.dart';
import '../models/movie_model.dart';
import '../models/watchlist_model.dart';

class WatchlistRepository {
  WatchlistRepository(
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

  Future<List<WatchlistItemModel>> fetchWatchlist({
    String? status,
    bool favoritesOnly = false,
  }) async {
    try {
      final res = await _dioClient.dio.get<Map<String, dynamic>>('/watchlist');
      final items = (res.data?['data'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(WatchlistItemModel.fromJson)
          .toList();
      await _cache.upsertWatchlistFromServer(items, pruneMissing: true);
    } catch (_) {
      // Offline fallback uses local SQLite seamlessly
    }
    return _cache.getLocalWatchlist(status: status, favoritesOnly: favoritesOnly);
  }

  Future<WatchlistItemModel> upsertWatchlistItem({
    required MovieModel movie,
    required String status,
    String priority = 'medium',
    bool isFavorite = false,
    String? personalNote,
    String? watchedAt,
  }) async {
    await _cache.cacheMovies([movie]);
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final effectiveWatchedAt = status == 'watched'
        ? (watchedAt ?? DateTime.now().toIso8601String().split('T').first)
        : null;

    final existingRows = await db.query(
      'watchlist_local',
      where: 'movie_id = ?',
      whereArgs: [movie.id],
      limit: 1,
    );

    final existing = existingRows.isNotEmpty ? existingRows.first : null;
    final localId = (existing?['local_id'] as String?) ?? _uuid.v4();
    final serverId = (existing?['server_id'] as num?)?.toInt();

    final localItem = WatchlistItemModel(
      localId: localId,
      serverId: serverId,
      movieId: movie.id,
      status: status,
      priority: priority,
      isFavorite: isFavorite,
      personalNote: personalNote,
      watchedAt: effectiveWatchedAt,
      syncStatus: serverId == null ? 'pending_create' : 'pending_update',
      updatedAt: nowIso,
      movie: movie,
    );

    await db.insert(
      'watchlist_local',
      localItem.toSqfliteMap(isDeleted: 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    final payload = {
      'movie_id': movie.id,
      'local_id': localId,
      'status': status,
      'priority': priority,
      'is_favorite': isFavorite,
      'personal_note': personalNote,
      'watched_at': effectiveWatchedAt,
      'client_updated_at': nowIso,
    };

    try {
      final res = serverId == null
          ? await _dioClient.dio.post<Map<String, dynamic>>(
              '/watchlist',
              data: payload,
            )
          : await _dioClient.dio.put<Map<String, dynamic>>(
              '/watchlist/$serverId',
              data: payload,
            );

      final synced = WatchlistItemModel.fromJson(
        res.data!['data'] as Map<String, dynamic>,
      ).copyWith(localId: localId, syncStatus: 'synced', movie: movie);

      await db.insert(
        'watchlist_local',
        synced.toSqfliteMap(isDeleted: 0),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return synced;
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.isNetworkError) {
        await _queue.enqueue(
          entityType: 'watchlist',
          localEntityId: localId,
          operation: serverId == null ? 'create' : 'update',
          endpoint: serverId == null ? '/watchlist' : '/watchlist/{server_id}',
          httpMethod: serverId == null ? 'POST' : 'PUT',
          payload: payload,
          clientUpdatedAt: nowIso,
        );
        return localItem;
      }
      rethrow;
    }
  }

  Future<void> removeWatchlistItem(WatchlistItemModel item) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    if (item.serverId == null) {
      // Never reached server; delete locally & purge pending queue jobs
      await db.delete(
        'watchlist_local',
        where: 'local_id = ?',
        whereArgs: [item.localId],
      );
      await db.delete(
        'sync_queue',
        where: 'entity_type = ? AND local_entity_id = ?',
        whereArgs: ['watchlist', item.localId],
      );
      return;
    }

    await db.update(
      'watchlist_local',
      {
        'is_deleted': 1,
        'sync_status': 'pending_delete',
        'updated_at': nowIso,
      },
      where: 'local_id = ?',
      whereArgs: [item.localId],
    );

    try {
      await _dioClient.dio.delete<void>('/watchlist/${item.serverId}');
      await db.delete(
        'watchlist_local',
        where: 'local_id = ?',
        whereArgs: [item.localId],
      );
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.isNetworkError) {
        await _queue.enqueue(
          entityType: 'watchlist',
          localEntityId: item.localId,
          operation: 'delete',
          endpoint: '/watchlist/{server_id}',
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

final watchlistRepositoryProvider = Provider<WatchlistRepository>((ref) {
  return WatchlistRepository(
    ref.watch(dioClientProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(localCacheServiceProvider),
    ref.watch(syncQueueDaoProvider),
  );
});
