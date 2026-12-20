import 'dart:convert';
import '../storage/app_database.dart';

class SyncQueueJob {
  const SyncQueueJob({
    required this.id,
    required this.entityType,
    required this.localEntityId,
    required this.operation,
    required this.endpoint,
    required this.httpMethod,
    required this.payload,
    required this.clientUpdatedAt,
    required this.retryCount,
    this.lastError,
  });

  final int id;
  final String entityType; // watchlist, review, collection, collection_movie
  final String localEntityId;
  final String operation; // create, update, delete, add_movie, remove_movie
  final String endpoint;
  final String httpMethod;
  final Map<String, dynamic> payload;
  final String clientUpdatedAt;
  final int retryCount;
  final String? lastError;

  factory SyncQueueJob.fromMap(Map<String, dynamic> map) => SyncQueueJob(
        id: (map['id'] as num).toInt(),
        entityType: map['entity_type'] as String,
        localEntityId: map['local_entity_id'] as String,
        operation: map['operation'] as String,
        endpoint: map['endpoint'] as String,
        httpMethod: map['http_method'] as String,
        payload: jsonDecode(map['payload_json'] as String) as Map<String, dynamic>,
        clientUpdatedAt: map['client_updated_at'] as String,
        retryCount: (map['retry_count'] as num? ?? 0).toInt(),
        lastError: map['last_error'] as String?,
      );
}

class SyncQueueDao {
  SyncQueueDao(this._appDb);

  final AppDatabase _appDb;

  Future<int> enqueue({
    required String entityType,
    required String localEntityId,
    required String operation,
    required String endpoint,
    required String httpMethod,
    required Map<String, dynamic> payload,
    required String clientUpdatedAt,
  }) async {
    final db = await _appDb.database;
    return db.insert('sync_queue', {
      'entity_type': entityType,
      'local_entity_id': localEntityId,
      'operation': operation,
      'endpoint': endpoint,
      'http_method': httpMethod,
      'payload_json': jsonEncode(payload),
      'client_updated_at': clientUpdatedAt,
      'retry_count': 0,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<SyncQueueJob>> getPendingJobs() async {
    final db = await _appDb.database;
    final rows = await db.query('sync_queue', orderBy: 'id ASC');
    return rows.map(SyncQueueJob.fromMap).toList();
  }

  Future<int> countPending() async {
    final db = await _appDb.database;
    final rows = await db.rawQuery('SELECT COUNT(*) as cnt FROM sync_queue');
    return (rows.first['cnt'] as num? ?? 0).toInt();
  }

  Future<void> removeJob(int jobId) async {
    final db = await _appDb.database;
    await db.delete('sync_queue', where: 'id = ?', whereArgs: [jobId]);
  }

  Future<void> recordFailure(int jobId, String error) async {
    final db = await _appDb.database;
    await db.rawUpdate(
      'UPDATE sync_queue SET retry_count = retry_count + 1, last_error = ? WHERE id = ?',
      [error, jobId],
    );
  }
}
