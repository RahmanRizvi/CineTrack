import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../core/network/dio_client.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/app_database.dart';
import '../../core/storage/local_cache_service.dart';
import '../../core/sync/sync_queue_dao.dart';
import '../models/collection_model.dart';
import '../models/movie_model.dart';

class CollectionRepository {
  CollectionRepository(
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

  Future<List<MovieCollectionModel>> fetchCollections() async {
    try {
      final res = await _dioClient.dio.get<Map<String, dynamic>>('/collections');
      final list = (res.data?['data'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MovieCollectionModel.fromJson)
          .toList();
      await _cache.upsertCollectionsFromServer(list);
    } catch (_) {
      // Offline fallback uses local SQLite
    }
    return _cache.getLocalCollections();
  }

  Future<MovieCollectionModel?> getCollectionDetail(String localId) async {
    return _cache.getLocalCollectionByLocalId(localId);
  }

  Future<MovieCollectionModel> createCollection({
    required String name,
    String? description,
  }) async {
    final db = await _appDb.database;
    final localId = _uuid.v4();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final localCol = MovieCollectionModel(
      localId: localId,
      name: name.trim(),
      description: description?.trim().isEmpty == true ? null : description?.trim(),
      syncStatus: 'pending_create',
      updatedAt: nowIso,
    );

    await db.insert(
      'collections_local',
      localCol.toSqfliteMap(isDeleted: 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    final payload = {
      'name': localCol.name,
      'description': localCol.description,
      'local_id': localId,
      'client_updated_at': nowIso,
    };

    try {
      final res = await _dioClient.dio.post<Map<String, dynamic>>(
        '/collections',
        data: payload,
      );
      final synced = MovieCollectionModel.fromJson(
        res.data!['data'] as Map<String, dynamic>,
      );
      final finalCol = MovieCollectionModel(
        localId: localId,
        serverId: synced.serverId,
        name: synced.name,
        description: synced.description,
        syncStatus: 'synced',
        updatedAt: synced.updatedAt,
      );
      await db.insert(
        'collections_local',
        finalCol.toSqfliteMap(isDeleted: 0),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return finalCol;
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.isNetworkError) {
        await _queue.enqueue(
          entityType: 'collection',
          localEntityId: localId,
          operation: 'create',
          endpoint: '/collections',
          httpMethod: 'POST',
          payload: payload,
          clientUpdatedAt: nowIso,
        );
        return localCol;
      }
      rethrow;
    }
  }

  Future<MovieCollectionModel> updateCollection({
    required MovieCollectionModel collection,
    required String name,
    String? description,
  }) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final trimmedDesc =
        description?.trim().isEmpty == true ? null : description?.trim();

    await db.update(
      'collections_local',
      {
        'name': name.trim(),
        'description': trimmedDesc,
        'sync_status': collection.serverId == null ? 'pending_create' : 'pending_update',
        'updated_at': nowIso,
      },
      where: 'local_id = ?',
      whereArgs: [collection.localId],
    );

    final payload = {
      'name': name.trim(),
      'description': trimmedDesc,
      'client_updated_at': nowIso,
    };

    if (collection.serverId == null) {
      await _queue.enqueue(
        entityType: 'collection',
        localEntityId: collection.localId,
        operation: 'update',
        endpoint: '/collections/{server_id}',
        httpMethod: 'PUT',
        payload: payload,
        clientUpdatedAt: nowIso,
      );
      return (await _cache.getLocalCollectionByLocalId(collection.localId))!;
    }

    try {
      final res = await _dioClient.dio.put<Map<String, dynamic>>(
        '/collections/${collection.serverId}',
        data: payload,
      );
      final synced = MovieCollectionModel.fromJson(
        res.data!['data'] as Map<String, dynamic>,
      );
      await db.update(
        'collections_local',
        {
          'name': synced.name,
          'description': synced.description,
          'sync_status': 'synced',
          'updated_at': synced.updatedAt,
        },
        where: 'local_id = ?',
        whereArgs: [collection.localId],
      );
      return (await _cache.getLocalCollectionByLocalId(collection.localId))!;
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.isNetworkError) {
        await _queue.enqueue(
          entityType: 'collection',
          localEntityId: collection.localId,
          operation: 'update',
          endpoint: '/collections/{server_id}',
          httpMethod: 'PUT',
          payload: payload,
          clientUpdatedAt: nowIso,
        );
        return (await _cache.getLocalCollectionByLocalId(collection.localId))!;
      }
      rethrow;
    }
  }

  Future<void> deleteCollection(MovieCollectionModel collection) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    if (collection.serverId == null) {
      await db.delete('collections_local', where: 'local_id = ?', whereArgs: [collection.localId]);
      await db.delete('collection_movies_local', where: 'collection_local_id = ?', whereArgs: [collection.localId]);
      await db.delete('sync_queue', where: 'local_entity_id = ?', whereArgs: [collection.localId]);
      return;
    }

    await db.update(
      'collections_local',
      {'is_deleted': 1, 'sync_status': 'pending_delete', 'updated_at': nowIso},
      where: 'local_id = ?',
      whereArgs: [collection.localId],
    );

    try {
      await _dioClient.dio.delete<void>('/collections/${collection.serverId}');
      await db.delete('collections_local', where: 'local_id = ?', whereArgs: [collection.localId]);
      await db.delete('collection_movies_local', where: 'collection_local_id = ?', whereArgs: [collection.localId]);
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.isNetworkError) {
        await _queue.enqueue(
          entityType: 'collection',
          localEntityId: collection.localId,
          operation: 'delete',
          endpoint: '/collections/{server_id}',
          httpMethod: 'DELETE',
          payload: const {},
          clientUpdatedAt: nowIso,
        );
        return;
      }
      rethrow;
    }
  }

  Future<void> addMovieToCollection(
    MovieCollectionModel collection,
    MovieModel movie,
  ) async {
    await _cache.cacheMovies([movie]);
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await db.insert(
      'collection_movies_local',
      {
        'collection_local_id': collection.localId,
        'movie_id': movie.id,
        'added_at': nowIso,
        'sync_status': 'pending_create',
        'is_deleted': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    final payload = {
      'movie_id': movie.id,
      'collection_local_id': collection.localId,
    };

    if (collection.serverId == null) {
      await _queue.enqueue(
        entityType: 'collection_movie',
        localEntityId: '${collection.localId}:${movie.id}',
        operation: 'add_movie',
        endpoint: '/collections/{server_id}/movies',
        httpMethod: 'POST',
        payload: payload,
        clientUpdatedAt: nowIso,
      );
      return;
    }

    try {
      await _dioClient.dio.post<Map<String, dynamic>>(
        '/collections/${collection.serverId}/movies',
        data: {'movie_id': movie.id},
      );
      await db.update(
        'collection_movies_local',
        {'sync_status': 'synced', 'is_deleted': 0},
        where: 'collection_local_id = ? AND movie_id = ?',
        whereArgs: [collection.localId, movie.id],
      );
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.isNetworkError) {
        await _queue.enqueue(
          entityType: 'collection_movie',
          localEntityId: '${collection.localId}:${movie.id}',
          operation: 'add_movie',
          endpoint: '/collections/{server_id}/movies',
          httpMethod: 'POST',
          payload: payload,
          clientUpdatedAt: nowIso,
        );
        return;
      }
      rethrow;
    }
  }

  Future<void> removeMovieFromCollection(
    MovieCollectionModel collection,
    int movieId,
  ) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await db.update(
      'collection_movies_local',
      {'is_deleted': 1, 'sync_status': 'pending_delete'},
      where: 'collection_local_id = ? AND movie_id = ?',
      whereArgs: [collection.localId, movieId],
    );

    if (collection.serverId == null) {
      await db.delete(
        'collection_movies_local',
        where: 'collection_local_id = ? AND movie_id = ?',
        whereArgs: [collection.localId, movieId],
      );
      return;
    }

    try {
      await _dioClient.dio.delete<void>(
        '/collections/${collection.serverId}/movies/$movieId',
      );
      await db.delete(
        'collection_movies_local',
        where: 'collection_local_id = ? AND movie_id = ?',
        whereArgs: [collection.localId, movieId],
      );
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.isNetworkError) {
        await _queue.enqueue(
          entityType: 'collection_movie',
          localEntityId: '${collection.localId}:$movieId',
          operation: 'remove_movie',
          endpoint: '/collections/{server_id}/movies/$movieId',
          httpMethod: 'DELETE',
          payload: {
            'movie_id': movieId,
            'collection_local_id': collection.localId,
          },
          clientUpdatedAt: nowIso,
        );
        return;
      }
      rethrow;
    }
  }
}

final collectionRepositoryProvider = Provider<CollectionRepository>((ref) {
  return CollectionRepository(
    ref.watch(dioClientProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(localCacheServiceProvider),
    ref.watch(syncQueueDaoProvider),
  );
});
