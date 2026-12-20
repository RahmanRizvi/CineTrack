import 'package:sqflite/sqflite.dart';
import '../../data/models/collection_model.dart';
import '../../data/models/movie_model.dart';
import '../../data/models/review_model.dart';
import '../../data/models/user_model.dart';
import '../../data/models/watchlist_model.dart';
import 'app_database.dart';

class LocalCacheService {
  LocalCacheService(this._appDb);

  final AppDatabase _appDb;

  Future<void> cacheGenres(List<GenreModel> genres) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      for (final g in genres) {
        await txn.insert(
          'genres_cache',
          g.toSqfliteMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<GenreModel>> getCachedGenres() async {
    final db = await _appDb.database;
    final rows = await db.query('genres_cache', orderBy: 'name ASC');
    return rows.map(GenreModel.fromJson).toList();
  }

  Future<void> cacheMovies(List<MovieModel> movies) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      for (final m in movies) {
        await txn.insert(
          'movies_cache',
          m.toSqfliteMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        if (m.genres.isNotEmpty) {
          await txn.delete(
            'movie_genres_cache',
            where: 'movie_id = ?',
            whereArgs: [m.id],
          );
          for (final g in m.genres) {
            await txn.insert(
              'genres_cache',
              g.toSqfliteMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
            await txn.insert(
              'movie_genres_cache',
              {'movie_id': m.id, 'genre_id': g.id},
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
          }
        }
      }
    });
  }

  Future<void> deleteCachedMovies(List<int> movieIds) async {
    if (movieIds.isEmpty) return;
    final db = await _appDb.database;
    final placeholders = List.filled(movieIds.length, '?').join(',');
    await db.delete(
      'movies_cache',
      where: 'id IN ($placeholders)',
      whereArgs: movieIds,
    );
    await db.delete(
      'movie_genres_cache',
      where: 'movie_id IN ($placeholders)',
      whereArgs: movieIds,
    );
  }

  Future<Map<int, List<GenreModel>>> _genresByMovieIds(List<int> movieIds) async {
    if (movieIds.isEmpty) return {};
    final db = await _appDb.database;
    final placeholders = List.filled(movieIds.length, '?').join(',');
    final rows = await db.rawQuery('''
      SELECT mg.movie_id, g.id, g.name, g.slug
      FROM movie_genres_cache mg
      INNER JOIN genres_cache g ON g.id = mg.genre_id
      WHERE mg.movie_id IN ($placeholders)
      ORDER BY g.name ASC
    ''', movieIds);

    final result = <int, List<GenreModel>>{};
    for (final r in rows) {
      final movieId = (r['movie_id'] as num).toInt();
      result.putIfAbsent(movieId, () => []).add(GenreModel.fromJson(r));
    }
    return result;
  }

  Future<MovieModel?> getCachedMovieById(int id) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'movies_cache',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final genreMap = await _genresByMovieIds([id]);
    return MovieModel.fromSqfliteMap(rows.first, genres: genreMap[id] ?? const []);
  }

  Future<List<MovieModel>> queryCachedMovies({
    String? search,
    int? genreId,
    int? yearFrom,
    int? yearTo,
    double? minRating,
    String sort = 'rating_desc',
    int limit = 60,
  }) async {
    final db = await _appDb.database;
    final whereClauses = <String>[];
    final args = <Object?>[];

    var sql = 'SELECT DISTINCT m.* FROM movies_cache m';
    if (genreId != null) {
      sql += ' INNER JOIN movie_genres_cache mg ON mg.movie_id = m.id';
      whereClauses.add('mg.genre_id = ?');
      args.add(genreId);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = '%${search.trim().toLowerCase()}%';
      whereClauses.add(
        '(LOWER(m.title) LIKE ? OR LOWER(m.director) LIKE ? OR LOWER(m.cast_summary) LIKE ?)',
      );
      args.addAll([q, q, q]);
    }
    if (yearFrom != null) {
      whereClauses.add('m.release_year >= ?');
      args.add(yearFrom);
    }
    if (yearTo != null) {
      whereClauses.add('m.release_year <= ?');
      args.add(yearTo);
    }
    if (minRating != null) {
      whereClauses.add('m.average_rating >= ?');
      args.add(minRating);
    }

    if (whereClauses.isNotEmpty) {
      sql += ' WHERE ${whereClauses.join(' AND ')}';
    }

    switch (sort) {
      case 'year_desc':
        sql += ' ORDER BY m.release_year DESC, m.average_rating DESC';
        break;
      case 'year_asc':
        sql += ' ORDER BY m.release_year ASC, m.title ASC';
        break;
      case 'title_asc':
        sql += ' ORDER BY m.title ASC';
        break;
      case 'newest':
        sql += ' ORDER BY m.id DESC';
        break;
      default:
        sql += ' ORDER BY m.average_rating DESC, m.reviews_count DESC, m.release_year DESC';
    }
    sql += ' LIMIT ?';
    args.add(limit);

    final rows = await db.rawQuery(sql, args);
    final ids = rows.map((r) => (r['id'] as num).toInt()).toList();
    final genreMap = await _genresByMovieIds(ids);

    return rows
        .map((r) => MovieModel.fromSqfliteMap(
              r,
              genres: genreMap[(r['id'] as num).toInt()] ?? const [],
            ))
        .toList();
  }

  Future<void> upsertWatchlistFromServer(
    List<WatchlistItemModel> items, {
    bool pruneMissing = false,
  }) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      if (pruneMissing) {
        final serverMovieIds = items.map((i) => i.movieId).toList();
        if (serverMovieIds.isEmpty) {
          await txn.delete(
            'watchlist_local',
            where: 'sync_status = ?',
            whereArgs: ['synced'],
          );
        } else {
          final placeholders = List.filled(serverMovieIds.length, '?').join(',');
          await txn.delete(
            'watchlist_local',
            where: 'sync_status = ? AND movie_id NOT IN ($placeholders)',
            whereArgs: ['synced', ...serverMovieIds],
          );
        }
      }
      for (final item in items) {
        if (item.movie != null) {
          await txn.insert(
            'movies_cache',
            item.movie!.toSqfliteMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        // Keep unsynced local pending changes intact until outbox flushes
        final existing = await txn.query(
          'watchlist_local',
          where: 'movie_id = ?',
          whereArgs: [item.movieId],
          limit: 1,
        );
        if (existing.isNotEmpty && existing.first['sync_status'] != 'synced') {
          continue;
        }
        final targetLocalId = existing.isNotEmpty
            ? existing.first['local_id'] as String
            : item.localId;

        await txn.insert(
          'watchlist_local',
          item.copyWith(localId: targetLocalId, syncStatus: 'synced').toSqfliteMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<WatchlistItemModel>> getLocalWatchlist({
    String? status,
    bool favoritesOnly = false,
  }) async {
    final db = await _appDb.database;
    final where = <String>['is_deleted = 0'];
    final args = <Object?>[];

    if (status != null) {
      where.add('status = ?');
      args.add(status);
    }
    if (favoritesOnly) {
      where.add('is_favorite = 1');
    }

    final rows = await db.query(
      'watchlist_local',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'updated_at DESC',
    );

    final movieIds = rows.map((r) => (r['movie_id'] as num).toInt()).toSet().toList();
    final moviesById = await _getMoviesMap(movieIds);

    return rows
        .map((r) => WatchlistItemModel.fromSqfliteMap(
              r,
              movie: moviesById[(r['movie_id'] as num).toInt()],
            ))
        .toList();
  }

  Future<WatchlistItemModel?> getLocalWatchlistForMovie(int movieId) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'watchlist_local',
      where: 'movie_id = ? AND is_deleted = 0',
      whereArgs: [movieId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final movie = await getCachedMovieById(movieId);
    return WatchlistItemModel.fromSqfliteMap(rows.first, movie: movie);
  }

  Future<void> upsertReviewsFromServer(List<ReviewModel> reviews) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      for (final review in reviews) {
        if (review.movie != null) {
          await txn.insert(
            'movies_cache',
            review.movie!.toSqfliteMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        final existing = await txn.query(
          'reviews_local',
          where: 'server_id = ? OR (movie_id = ? AND user_id = ?)',
          whereArgs: [review.serverId ?? -1, review.movieId, review.userId],
          limit: 1,
        );
        if (existing.isNotEmpty && existing.first['sync_status'] != 'synced') {
          continue;
        }
        final localId = existing.isNotEmpty
            ? existing.first['local_id'] as String
            : review.localId;

        await txn.insert(
          'reviews_local',
          ReviewModel(
            localId: localId,
            serverId: review.serverId,
            movieId: review.movieId,
            userId: review.userId,
            authorName: review.authorName,
            rating: review.rating,
            title: review.title,
            body: review.body,
            isMine: review.isMine,
            syncStatus: 'synced',
            updatedAt: review.updatedAt,
          ).toSqfliteMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<ReviewModel>> getLocalReviewsForMovie(int movieId) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'reviews_local',
      where: 'movie_id = ? AND is_deleted = 0',
      whereArgs: [movieId],
      orderBy: 'is_mine DESC, updated_at DESC',
    );
    return rows.map(ReviewModel.fromSqfliteMap).toList();
  }

  Future<List<ReviewModel>> getMyLocalReviews({int? rating}) async {
    final db = await _appDb.database;
    final where = <String>['is_mine = 1', 'is_deleted = 0'];
    final args = <Object?>[];
    if (rating != null) {
      where.add('rating >= ? AND rating <= ?');
      args.addAll([rating - 0.5, rating + 0.01]);
    }

    final rows = await db.query(
      'reviews_local',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'updated_at DESC',
    );

    final movieIds = rows.map((r) => (r['movie_id'] as num).toInt()).toSet().toList();
    final moviesById = await _getMoviesMap(movieIds);

    return rows
        .map((r) => ReviewModel.fromSqfliteMap(
              r,
              movie: moviesById[(r['movie_id'] as num).toInt()],
            ))
        .toList();
  }

  Future<void> upsertCollectionsFromServer(List<MovieCollectionModel> collections) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      for (final col in collections) {
        if (col.movies.isNotEmpty) {
          for (final m in col.movies) {
            await txn.insert(
              'movies_cache',
              m.toSqfliteMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
        final existing = await txn.query(
          'collections_local',
          where: 'server_id = ? OR local_id = ?',
          whereArgs: [col.serverId ?? -1, col.localId],
          limit: 1,
        );
        if (existing.isNotEmpty && existing.first['sync_status'] != 'synced') {
          continue;
        }
        final localId = existing.isNotEmpty
            ? existing.first['local_id'] as String
            : col.localId;

        await txn.insert(
          'collections_local',
          MovieCollectionModel(
            localId: localId,
            serverId: col.serverId,
            name: col.name,
            description: col.description,
            syncStatus: 'synced',
            updatedAt: col.updatedAt,
          ).toSqfliteMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        await txn.delete(
          'collection_movies_local',
          where: 'collection_local_id = ? AND sync_status = ?',
          whereArgs: [localId, 'synced'],
        );

        for (final movieId in col.movieIds) {
          await txn.insert(
            'collection_movies_local',
            {
              'collection_local_id': localId,
              'movie_id': movieId,
              'added_at': col.updatedAt,
              'sync_status': 'synced',
              'is_deleted': 0,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  Future<List<MovieCollectionModel>> getLocalCollections() async {
    final db = await _appDb.database;
    final rows = await db.query(
      'collections_local',
      where: 'is_deleted = 0',
      orderBy: 'updated_at DESC',
    );

    final result = <MovieCollectionModel>[];
    for (final row in rows) {
      final localId = row['local_id'] as String;
      final pivots = await db.query(
        'collection_movies_local',
        where: 'collection_local_id = ? AND is_deleted = 0',
        whereArgs: [localId],
        orderBy: 'added_at DESC',
      );
      final movieIds = pivots.map((p) => (p['movie_id'] as num).toInt()).toList();
      final moviesMap = await _getMoviesMap(movieIds);
      final movies = movieIds.map((id) => moviesMap[id]).whereType<MovieModel>().toList();

      result.add(
        MovieCollectionModel(
          localId: localId,
          serverId: (row['server_id'] as num?)?.toInt(),
          name: row['name'] as String,
          description: row['description'] as String?,
          moviesCount: movieIds.length,
          movieIds: movieIds,
          previewPosters: movies
              .map((m) => m.posterUrl)
              .whereType<String>()
              .take(4)
              .toList(),
          movies: movies,
          syncStatus: row['sync_status'] as String? ?? 'synced',
          updatedAt: row['updated_at'] as String? ??
              DateTime.now().toUtc().toIso8601String(),
        ),
      );
    }
    return result;
  }

  Future<MovieCollectionModel?> getLocalCollectionByLocalId(String localId) async {
    final all = await getLocalCollections();
    for (final c in all) {
      if (c.localId == localId) return c;
    }
    return null;
  }

  Future<void> cacheUserProfile(UserModel user) async {
    final db = await _appDb.database;
    await db.insert(
      'user_profile_cache',
      user.toSqfliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserModel?> getCachedUserProfile() async {
    final db = await _appDb.database;
    final rows = await db.query('user_profile_cache', limit: 1);
    if (rows.isEmpty) return null;
    return UserModel.fromSqfliteMap(rows.first);
  }

  Future<UserStatsModel> computeLocalStats() async {
    final watchlist = await getLocalWatchlist();
    final reviews = await getMyLocalReviews();
    final collections = await getLocalCollections();

    final watched = watchlist.where((w) => w.status == 'watched').toList();
    final wantToWatch = watchlist.where((w) => w.status == 'want_to_watch').length;
    final watching = watchlist.where((w) => w.status == 'watching').length;
    final favorites = watchlist.where((w) => w.isFavorite).length;

    var runtimeMinutes = 0;
    final genreCounts = <int, ({String name, int count})>{};
    for (final w in watched) {
      if (w.movie != null) {
        runtimeMinutes += w.movie!.runtimeMinutes;
        for (final g in w.movie!.genres) {
          final current = genreCounts[g.id];
          genreCounts[g.id] = (
            name: g.name,
            count: (current?.count ?? 0) + 1,
          );
        }
      }
    }

    final topGenres = genreCounts.entries
        .map((e) => GenreStat(genreId: e.key, genre: e.value.name, count: e.value.count))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    final avgRating = reviews.isEmpty
        ? 0.0
        : reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;

    final now = DateTime.now();
    final monthly = <MonthlyWatchStat>[];
    const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    for (var i = 5; i >= 0; i--) {
      final dt = DateTime(now.year, now.month - i, 1);
      final ym = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
      final count = watched.where((w) {
        final dateStr = w.watchedAt ?? w.updatedAt;
        return dateStr.startsWith(ym);
      }).length;
      monthly.add(
        MonthlyWatchStat(month: ym, label: monthNames[dt.month - 1], count: count),
      );
    }

    return UserStatsModel(
      totalWatched: watched.length,
      totalWatchlist: wantToWatch,
      totalWatching: watching,
      totalFavorites: favorites,
      totalRuntimeMinutes: runtimeMinutes,
      averageRatingGiven: double.parse(avgRating.toStringAsFixed(2)),
      reviewsCount: reviews.length,
      collectionsCount: collections.length,
      topGenres: topGenres.take(6).toList(),
      monthlyWatches: monthly,
      isOfflineComputed: true,
    );
  }

  Future<Map<int, MovieModel>> _getMoviesMap(List<int> movieIds) async {
    if (movieIds.isEmpty) return {};
    final db = await _appDb.database;
    final placeholders = List.filled(movieIds.length, '?').join(',');
    final rows = await db.query(
      'movies_cache',
      where: 'id IN ($placeholders)',
      whereArgs: movieIds,
    );
    final genreMap = await _genresByMovieIds(movieIds);
    final map = <int, MovieModel>{};
    for (final r in rows) {
      final id = (r['id'] as num).toInt();
      map[id] = MovieModel.fromSqfliteMap(r, genres: genreMap[id] ?? const []);
    }
    return map;
  }
}
