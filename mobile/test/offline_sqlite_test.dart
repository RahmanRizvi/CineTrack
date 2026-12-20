import 'package:cinetrack/core/storage/app_database.dart';
import 'package:cinetrack/core/storage/local_cache_service.dart';
import 'package:cinetrack/core/sync/sync_queue_dao.dart';
import 'package:cinetrack/data/models/movie_model.dart';
import 'package:cinetrack/data/models/review_model.dart';
import 'package:cinetrack/data/models/watchlist_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late LocalCacheService cache;
  late SyncQueueDao queue;

  setUp(() {
    appDb = AppDatabase(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    cache = LocalCacheService(appDb);
    queue = SyncQueueDao(appDb);
  });

  tearDown(() async {
    await appDb.close();
  });

  test('caches movies & genres and supports offline search/filter/stats', () async {
    const sciFi = GenreModel(id: 1, name: 'Sci-Fi', slug: 'sci-fi');
    const drama = GenreModel(id: 2, name: 'Drama', slug: 'drama');

    await cache.cacheGenres([sciFi, drama]);
    await cache.cacheMovies([
      const MovieModel(
        id: 10,
        title: 'Inception',
        slug: 'inception-2010',
        synopsis: 'Dream heist thriller.',
        releaseYear: 2010,
        runtimeMinutes: 148,
        director: 'Christopher Nolan',
        castSummary: 'Leonardo DiCaprio',
        averageRating: 4.8,
        reviewsCount: 12,
        genres: [sciFi],
      ),
      const MovieModel(
        id: 11,
        title: 'Whiplash',
        slug: 'whiplash-2014',
        synopsis: 'Jazz conservatory drama.',
        releaseYear: 2014,
        runtimeMinutes: 106,
        director: 'Damien Chazelle',
        castSummary: 'Miles Teller, J.K. Simmons',
        averageRating: 4.6,
        reviewsCount: 8,
        genres: [drama],
      ),
    ]);

    final searchRes = await cache.queryCachedMovies(search: 'nolan');
    expect(searchRes.length, 1);
    expect(searchRes.first.title, 'Inception');

    final genreRes = await cache.queryCachedMovies(genreId: 2);
    expect(genreRes.length, 1);
    expect(genreRes.first.title, 'Whiplash');

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final today = DateTime.now().toIso8601String().split('T').first;
    final db = await appDb.database;

    await db.insert(
      'watchlist_local',
      WatchlistItemModel(
        localId: 'wl-local-1',
        movieId: 10,
        status: 'watched',
        isFavorite: true,
        watchedAt: today,
        syncStatus: 'pending_create',
        updatedAt: nowIso,
      ).toSqfliteMap(),
    );

    await db.insert(
      'reviews_local',
      ReviewModel(
        localId: 'rev-local-1',
        movieId: 10,
        userId: 1,
        authorName: 'Alex',
        rating: 4.5,
        title: 'Masterpiece',
        isMine: true,
        syncStatus: 'pending_create',
        updatedAt: nowIso,
      ).toSqfliteMap(),
    );

    final stats = await cache.computeLocalStats();
    expect(stats.totalWatched, 1);
    expect(stats.totalFavorites, 1);
    expect(stats.totalRuntimeMinutes, 148);
    expect(stats.averageRatingGiven, 4.5);
    expect(stats.topGenres.first.genre, 'Sci-Fi');
    expect(stats.isOfflineComputed, isTrue);
  });

  test('enqueues and dequeues offline sync jobs in FIFO order', () async {
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final job1 = await queue.enqueue(
      entityType: 'watchlist',
      localEntityId: 'wl-1',
      operation: 'create',
      endpoint: '/watchlist',
      httpMethod: 'POST',
      payload: {'movie_id': 10, 'status': 'want_to_watch'},
      clientUpdatedAt: nowIso,
    );

    final job2 = await queue.enqueue(
      entityType: 'review',
      localEntityId: 'rev-1',
      operation: 'create',
      endpoint: '/movies/10/reviews',
      httpMethod: 'POST',
      payload: {'rating': 5},
      clientUpdatedAt: nowIso,
    );

    expect(await queue.countPending(), 2);
    final jobs = await queue.getPendingJobs();
    expect(jobs.first.id, job1);
    expect(jobs.last.id, job2);

    await queue.removeJob(job1);
    expect(await queue.countPending(), 1);
  });
}
