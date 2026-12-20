import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class AppDatabase {
  AppDatabase({this.factory, this.customPath});

  final DatabaseFactory? factory;
  final String? customPath;
  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbFactory =
        factory ?? (kIsWeb ? databaseFactoryFfiWeb : databaseFactory);
    final dbPath = customPath ??
        (kIsWeb
            ? 'cinetrack_v1.db'
            : p.join(await dbFactory.getDatabasesPath(), 'cinetrack_v1.db'));

    return dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE app_meta (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE user_profile_cache (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        role TEXT NOT NULL,
        bio TEXT,
        preferred_genres_json TEXT,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE genres_cache (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        slug TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE movies_cache (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL,
        slug TEXT NOT NULL,
        synopsis TEXT NOT NULL,
        release_year INTEGER NOT NULL,
        runtime_minutes INTEGER NOT NULL,
        director TEXT NOT NULL,
        cast_summary TEXT NOT NULL,
        poster_url TEXT,
        backdrop_url TEXT,
        average_rating REAL NOT NULL DEFAULT 0.0,
        reviews_count INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE movie_genres_cache (
        movie_id INTEGER NOT NULL,
        genre_id INTEGER NOT NULL,
        PRIMARY KEY (movie_id, genre_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE watchlist_local (
        local_id TEXT PRIMARY KEY,
        server_id INTEGER UNIQUE,
        movie_id INTEGER NOT NULL UNIQUE,
        status TEXT NOT NULL DEFAULT 'want_to_watch',
        priority TEXT NOT NULL DEFAULT 'medium',
        is_favorite INTEGER NOT NULL DEFAULT 0,
        personal_note TEXT,
        watched_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        updated_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE reviews_local (
        local_id TEXT PRIMARY KEY,
        server_id INTEGER UNIQUE,
        movie_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        author_name TEXT NOT NULL,
        rating REAL NOT NULL,
        title TEXT,
        body TEXT,
        is_mine INTEGER NOT NULL DEFAULT 0,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        updated_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE collections_local (
        local_id TEXT PRIMARY KEY,
        server_id INTEGER UNIQUE,
        name TEXT NOT NULL,
        description TEXT,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        updated_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE collection_movies_local (
        collection_local_id TEXT NOT NULL,
        movie_id INTEGER NOT NULL,
        added_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        is_deleted INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (collection_local_id, movie_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        local_entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        endpoint TEXT NOT NULL,
        http_method TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        client_updated_at TEXT NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_movies_title ON movies_cache(title)',
    );
    await db.execute(
      'CREATE INDEX idx_watchlist_status ON watchlist_local(status, is_deleted)',
    );
    await db.execute(
      'CREATE INDEX idx_reviews_movie ON reviews_local(movie_id, is_deleted)',
    );
  }

  Future<String?> getMeta(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setMeta(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearUserScopedData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('user_profile_cache');
      await txn.delete('watchlist_local');
      await txn.delete('reviews_local');
      await txn.delete('collections_local');
      await txn.delete('collection_movies_local');
      await txn.delete('sync_queue');
      await txn.delete('app_meta', where: 'key = ?', whereArgs: ['last_sync_at']);
    });
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
