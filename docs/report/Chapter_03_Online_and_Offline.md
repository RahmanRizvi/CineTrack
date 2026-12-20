# Chapter 3: Online and Offline Implementation

## 3.1 Overview of Online and Offline Modes

A defining architectural requirement of CineTrack is seamless operation regardless of Internet availability. Rather than treating offline access as a read-only fallback screen, CineTrack implements an **offline-first persistence and synchronisation architecture** powered by a local **SQLite** database (`cinetrack_v1.db`), reactive network monitoring (`connectivity_plus`), a persistent **First-In, First-Out (FIFO) synchronisation outbox (`sync_queue`)**, and a server-side **delta pull endpoint (`/api/v1/sync/pull`)**.

* **Online Mode:** When the device has an active connection to the Laravel REST API, read requests fetch live data from the cloud-hosted Supabase PostgreSQL database and immediately mirror the results into local SQLite tables. Write operations (such as updating watchlist status, submitting half-star reviews, or creating custom collections) write optimistically to SQLite first, send the HTTP mutation (`POST`, `PUT`, or `DELETE`) to the backend, and then mark the local record as `synced` with its authoritative `server_id`.
* **Offline Mode:** When network connectivity drops or the server is unreachable, CineTrack detects the offline state via `ConnectivityProvider` and displays a non-intrusive `OfflineSyncBanner` indicating offline status and the number of pending local changes. Users can continue browsing previously cached movies, searching and filtering the catalogue locally in SQLite, viewing cached movie details, and performing full CRUD mutations on their Watchlist, Reviews, and Custom Collections. Every offline write is saved locally with a UUID v4 `local_id`, marked with a pending sync status (`pending_create`, `pending_update`, or `pending_delete`), and appended to `sync_queue` for automatic replay once connectivity is restored.

Table 3.1 summarises which CineTrack features operate online, offline, or seamlessly across both modes.

*Table 3.1: Online and Offline Feature Support Matrix in CineTrack*

| Application Feature | Online Mode Behaviour | Offline Mode Behaviour | Synchronisation Strategy |
| :--- | :--- | :--- | :--- |
| **User Authentication** | Authenticates via Laravel Sanctum (`POST /auth/login`) and stores token securely. | Restores cached authenticated session and `user_profile_cache` locally so returning users are not locked out. | Re-validates session token automatically on reconnect. |
| **Home Feed & Explore Catalogue** | Fetches spotlight, trending, genres, and paginated movies from API; refreshes SQLite cache. | Serves movies, genres, search queries, and filters directly from `movies_cache` and `genres_cache` in SQLite. | Updated incrementally via `GET /api/v1/sync/pull`. |
| **Watchlist & Watch Log CRUD** | Sends `POST/PUT/DELETE /watchlist` and updates `watchlist_local` (`synced`). | Saves changes immediately to `watchlist_local` and queues job in `sync_queue`. | FIFO outbox replay + `pruneMissing` reconciliation. |
| **Half-Star Ratings & Reviews CRUD** | Posts or updates `0.5–5.0` ratings and recalculates movie average on server. | Saves review drafts/edits/deletions in `reviews_local` and queues job in `sync_queue`. | FIFO replay + server aggregate refresh on pull. |
| **Custom Lists & Movie Assignments** | Creates/edits lists and adds/removes movies via `/collections` endpoints. | Creates lists offline with UUID `local_id`, queues child film links using `{server_id}` placeholder. | Ordered FIFO replay resolves `{server_id}` before child jobs run. |
| **Profile Analytics & Admin Studio** | Loads live server aggregations (`GET /profile/stats`) and admin catalog/review controls. | Displays cached profile details and pending sync count; admin writes require online server authority. | Refreshed automatically after `syncNow()` completes. |

---

## 3.2 Online and Offline Data Synchronisation Diagram

Figure 3.1 illustrates the complete two-way synchronisation lifecycle—covering optimistic local writes, offline outbox queueing, connectivity restoration, dynamic `{server_id}` resolution, Last-Write-Wins (LWW) conflict handling, and incremental delta pull with soft-delete tombstones.

```mermaid
flowchart TD
    classDef start fill:#F3F4F6,stroke:#1F2937,stroke-width:1.5px,color:#111827
    classDef local fill:#EFF6FF,stroke:#1D4ED8,stroke-width:1.5px,color:#1E3A8A
    classDef net fill:#F0FDF4,stroke:#15803D,stroke-width:1.5px,color:#14532D
    classDef warn fill:#FEFCE8,stroke:#A16207,stroke-width:1.5px,color:#713F12
    classDef server fill:#FDF2F8,stroke:#BE185D,stroke-width:1.5px,color:#831843

    U(["User Performs Action<br/>(Watchlist / Review / Collection CRUD)"]):::start
    OPT["1. Optimistic Write to Local SQLite<br/>Assign UUID v4 local_id & pending_* sync_status"]:::local
    CHK{"Is Device Online<br/>& Server Reachable?"}:::warn

    API_DIRECT["Send Direct HTTP Request<br/>(POST / PUT / DELETE to Laravel API)"]:::net
    MARK_SYNC["Update SQLite Row with server_id<br/>Set sync_status = 'synced'"]:::local

    ENQ["Enqueue Mutation Job in sync_queue<br/>(Store endpoint, method, JSON payload, client_updated_at)"]:::warn
    UI_BADGE["Update UI Instantly<br/>Display Pending Sync Badge & Offline Banner"]:::local

    RECON(["Connectivity Restored or User Taps 'Sync Now'<br/>(SyncManager.syncNow)"]):::start
    FLUSH["Phase 1: FIFO Outbox Flush (_flushQueue)<br/>Read pending jobs ordered by id ASC"]:::net
    RES["Resolve Dynamic {server_id} Placeholders<br/>Lookup confirmed parent server_id in SQLite"]:::local
    REPLAY["Replay HTTP Request to Laravel API"]:::server

    OUTCOME{"HTTP Response<br/>Outcome"}:::warn
    OK["200 / 201 OK<br/>Save server_id, mark synced, delete queue job"]:::net
    CONF["409 Conflict (Last-Write-Wins)<br/>Accept newer server version locally & remove job"]:::warn
    ERR404["404 on Delete / 422 / 403<br/>Record error & remove deadlocked job safely"]:::warn
    NETERR["Network Error / 401<br/>Increment retry_count, keep job, pause flush"]:::warn

    PULL["Phase 2: Incremental Delta Pull (_pullDelta)<br/>GET /api/v1/sync/pull?since=last_sync_at"]:::server
    APPLY["Merge Updated Movies, Genres, Watchlist,<br/>Reviews, Collections & Apply Soft-Delete Tombstones"]:::local
    DONE(["Persist New server_time in app_meta<br/>Invalidate ViewModels & Refresh UI"]):::start

    U --> OPT --> CHK
    CHK -->|"Yes"| API_DIRECT --> MARK_SYNC
    CHK -->|"No (Network Error)"| ENQ --> UI_BADGE
    UI_BADGE -.->|"Later"| RECON
    RECON --> FLUSH --> RES --> REPLAY --> OUTCOME
    OUTCOME -->|"Success"| OK --> PULL
    OUTCOME -->|"409 Conflict"| CONF --> PULL
    OUTCOME -->|"404 / 422 / 403"| ERR404 --> PULL
    OUTCOME -->|"Offline / 401"| NETERR
    PULL --> APPLY --> DONE
```

*Figure 3.1: CineTrack Online and Offline Bidirectional Data Synchronisation Architecture (Optimistic Write, FIFO Outbox Replay, LWW Conflict Resolution, and Delta Pull).*

---

## 3.3 Local SQLite Schema and Synchronisation Field Descriptions

CineTrack maintains a structured **10-table SQLite database** (`cinetrack_v1.db`) managed by `AppDatabase` (`mobile/lib/core/storage/app_database.dart`). On Android, iOS, and macOS it uses native `sqflite`; on Flutter Web it seamlessly switches at runtime (`kIsWeb`) to `sqflite_common_ffi_web` backed by `sqlite3.wasm` and IndexedDB.

The 10 tables are organised into three functional groups:
1. **Metadata & Read-Through Cache Tables (5 tables):** `app_meta`, `user_profile_cache`, `genres_cache`, `movies_cache`, and `movie_genres_cache`.
2. **Offline-Writable User Tables (4 tables):** `watchlist_local`, `reviews_local`, `collections_local`, and `collection_movies_local`.
3. **Mutation Outbox Table (1 table):** `sync_queue`.

To support reliable bidirectional synchronisation without primary-key collisions between offline-created records and auto-incremented server IDs, every offline-writable table shares a standardised set of synchronisation tracking fields, described in Table 3.2.

*Table 3.2: Synchronisation Metadata Fields Used Across Offline-Writable SQLite Tables (`watchlist_local`, `reviews_local`, `collections_local`)*

| Field Name | SQLite Type | Purpose and Synchronisation Role |
| :--- | :--- | :--- |
| `local_id` | `TEXT PRIMARY KEY` | Client-generated **UUID v4** identifier created immediately when a user adds a record offline, guaranteeing globally unique local addressing before a server ID exists. |
| `server_id` | `INTEGER UNIQUE` | Auto-incremented primary key assigned by the Laravel/PostgreSQL backend. Remains `NULL` while created offline and is populated automatically once FIFO sync succeeds. |
| `sync_status` | `TEXT NOT NULL` | Tracks record synchronisation state: `synced` (confirmed on server), `pending_create` (created offline), `pending_update` (modified offline), or `pending_delete` (marked for server removal). |
| `updated_at` | `TEXT NOT NULL` | UTC ISO-8601 timestamp recorded on every local or server edit; used for Last-Write-Wins (LWW) conflict comparison and UI sorting. |
| `is_deleted` | `INTEGER NOT NULL` | Soft-deletion flag (`0` = active, `1` = locally deleted). Hides deleted items immediately from UI queries while preserving the row until the server confirms deletion. |

Table 3.3 details every field in the persistent `sync_queue` outbox table that guarantees ordered replay of offline mutations across app restarts.

*Table 3.3: Field Descriptions for the Local `sync_queue` Outbox Table*

| Field Name | SQLite Type | Description |
| :--- | :--- | :--- |
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | Strictly increasing sequence number ensuring FIFO replay order so parent creations always execute before dependent child updates. |
| `entity_type` | `TEXT NOT NULL` | Identifies the target domain entity (`watchlist`, `review`, `collection`, or `collection_movie`) so `SyncManager` knows which local table to reconcile after replay. |
| `local_entity_id` | `TEXT NOT NULL` | References the `local_id` (UUID v4) of the affected row in its corresponding `*_local` SQLite table. |
| `operation` | `TEXT NOT NULL` | Action type (`create`, `update`, or `delete`) used for conflict handling and idempotent `404` delete reconciliation. |
| `endpoint` | `TEXT NOT NULL` | Relative REST API path (e.g., `/watchlist` or `/collections/{server_id}/movies`). May contain the dynamic `{server_id}` placeholder for chained offline operations. |
| `http_method` | `TEXT NOT NULL` | HTTP verb to execute during replay (`POST`, `PUT`, or `DELETE`). |
| `payload_json` | `TEXT NOT NULL` | Serialised JSON request body captured at the moment the user made the change offline. |
| `client_updated_at` | `TEXT NOT NULL` | UTC ISO-8601 timestamp sent to Laravel so the backend can evaluate Last-Write-Wins concurrency rules. |
| `retry_count` | `INTEGER NOT NULL` | Counter incremented each time a replay attempt fails due to transient connectivity loss. |
| `last_error` | `TEXT` | Stores the latest human-readable error message from `DioClient.mapDioError()` for diagnostics and UI reporting. |
| `created_at` | `TEXT NOT NULL` | UTC timestamp recording when the offline mutation was originally enqueued. |

---

## 3.4 How CineTrack Communicates in Online and Offline Modes (Code Snippets)

### Online-First / Offline-Fallback Repository Pattern

The following excerpt from `watchlist_repository.dart` demonstrates how CineTrack handles both reading and writing seamlessly across online and offline states:

```dart
// mobile/lib/data/repositories/watchlist_repository.dart (Selected Excerpt)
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

// Inside upsertWatchlistItem(...):
await db.insert(
  'watchlist_local',
  localItem.toSqfliteMap(isDeleted: 0),
  conflictAlgorithm: ConflictAlgorithm.replace,
);

try {
  final res = serverId == null
      ? await _dioClient.dio.post<Map<String, dynamic>>('/watchlist', data: payload)
      : await _dioClient.dio.put<Map<String, dynamic>>('/watchlist/$serverId', data: payload);

  final synced = WatchlistItemModel.fromJson(res.data!['data'] as Map<String, dynamic>)
      .copyWith(localId: localId, syncStatus: 'synced', movie: movie);

  await db.insert('watchlist_local', synced.toSqfliteMap(isDeleted: 0),
      conflictAlgorithm: ConflictAlgorithm.replace);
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
```

**Explanation of `watchlist_repository.dart`:**
* **Single Source of Truth on Reads (`fetchWatchlist`):** When online, the repository pulls fresh watchlist items from `/api/v1/watchlist` and updates SQLite with `pruneMissing: true` so any items deleted directly on the server are also pruned locally. If the network request fails, the exception is caught cleanly and the method returns the cached rows directly from SQLite—meaning the Watchlist screen always renders without crashing.
* **Optimistic Writes and Offline Queueing (`upsertWatchlistItem`):** Whenever the user adds or updates a watchlist entry, the change is written immediately into `watchlist_local` with a UUID `local_id` so the UI responds instantly. It then attempts to call the Laravel API (`POST` if new, `PUT` if it already has a `server_id`). On success, the local row is updated with the server's ID and marked `synced`. If a network failure occurs (`apiErr.isNetworkError`), the mutation is saved into `sync_queue` with a dynamic `{server_id}` placeholder if needed, and the optimistic local record is returned to the UI. Validation errors (such as HTTP `422`) are rethrown immediately rather than silently queued.

---

### FIFO Outbox Replay, `{server_id}` Resolution, and Conflict Handling

The excerpt below from `sync_manager.dart` illustrates how `SyncManager` replays queued offline operations in strict FIFO order, resolves dependent `{server_id}` endpoints, and handles HTTP `409` conflicts and errors safely:

```dart
// mobile/lib/core/sync/sync_manager.dart (Selected Excerpt)
Future<void> _flushQueue() async {
  final jobs = await _queue.getPendingJobs();
  final db = await _appDb.database;

  for (final job in jobs) {
    try {
      final resolvedEndpoint = await _resolveDynamicEndpoint(job);
      if (resolvedEndpoint == null) {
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
        // Last-Write-Wins: accept newer server version locally
        await _reconcileSuccess(db, job, mapped.responseData as Map<String, dynamic>);
        await _queue.removeJob(job.id);
        continue;
      }
      if (mapped.statusCode == 404 && job.operation == 'delete') {
        await _queue.removeJob(job.id);
        continue;
      }
      await _queue.recordFailure(job.id, mapped.message);
      if (mapped.isNetworkError || mapped.statusCode == 401) rethrow;
      if (mapped.statusCode == 422 || mapped.statusCode == 403) {
        await _queue.removeJob(job.id);
      }
    }
  }
}
```

**Explanation of `sync_manager.dart`:**
* **Chained Dependency Resolution (`_resolveDynamicEndpoint`):** Suppose a user creates a new custom collection offline (Job #1: `POST /collections`) and immediately adds *Inception* to that list while still offline (Job #2: `POST /collections/{server_id}/movies`). When connectivity returns, Job #1 executes first and stores the newly assigned PostgreSQL `server_id` in `collections_local`. Before Job #2 runs, `_resolveDynamicEndpoint()` looks up that `server_id` using `local_id` and replaces `{server_id}` with the real ID—preventing broken foreign-key requests.
* **Last-Write-Wins Conflict Handling (`HTTP 409`):** If the same watchlist item or review was modified more recently on another device, Laravel compares `client_updated_at` against the database's `updated_at` timestamp and responds with `409 Conflict` containing the authoritative server record. `SyncManager` overwrites the stale local row with the server's newer version and clears the queue entry cleanly.
* **Resilient Error Handling Without Queue Deadlocks:** If the device loses signal mid-sync or the token expires (`401`), the failure is logged (`retry_count++`) and the loop pauses so remaining jobs stay preserved for the next reconnect. Conversely, if a record was already deleted on the server (`404` on delete) or permanently rejected (`422` validation / `403` forbidden), the obsolete job is removed after logging so it never blocks valid mutations queued behind it.

---

### Backend Delta Pull and Soft-Delete Tombstones (`SyncService.php`)

After the local outbox finishes flushing, `SyncManager` calls `GET /api/v1/sync/pull?since=<last_sync_at>`. On the Laravel backend, `SyncService::pullForUser()` computes an incremental delta payload:

```php
// backend/app/Services/SyncService.php (Selected Excerpt)
public function pullForUser(User $user, ?string $since = null): array
{
    $sinceCarbon = $since ? Carbon::parse($since)->utc() : null;
    $serverTime = Carbon::now('UTC')->toIso8601String();

    $moviesQuery = Movie::query()->with('genres');
    if ($sinceCarbon) {
        $moviesQuery->where('updated_at', '>=', $sinceCarbon);
    }
    $movies = $moviesQuery->orderBy('id')->get();

    $deletedMovieIds = $sinceCarbon
        ? Movie::onlyTrashed()->where('deleted_at', '>=', $sinceCarbon)->pluck('id')->all()
        : [];

    $watchlistQuery = WatchlistItem::query()->where('user_id', $user->id);
    if ($sinceCarbon) {
        $watchlistQuery->where('updated_at', '>=', $sinceCarbon);
    }

    return [
        'server_time' => $serverTime,
        'genres' => GenreResource::collection(Genre::query()->orderBy('name')->get()),
        'movies' => MovieResource::collection($movies),
        'deleted_movie_ids' => $deletedMovieIds,
        'watchlist_items' => WatchlistItemResource::collection($watchlistQuery->get()),
        'deleted_watchlist_ids' => $deletedWatchlistIds,
        'my_reviews' => ReviewResource::collection($myReviews),
        'deleted_review_ids' => $deletedReviewIds,
        'collections' => CollectionResource::collection($collections),
        'deleted_collection_ids' => $deletedCollectionIds,
    ];
}
```

**Explanation of `SyncService.php`:**
* **Bandwidth-Efficient Incremental Sync:** Instead of re-downloading the entire catalogue on every sync, Laravel filters `movies`, `watchlist_items`, `reviews`, and `collections` by `updated_at >= $sinceCarbon`, transmitting only rows created or modified since the client's last recorded `server_time`. On a fresh login (`since == null`), it returns the complete baseline snapshot.
* **Soft-Delete Tombstone Propagation:** Because CineTrack's core tables use Laravel's `SoftDeletes` (`deleted_at` timestamp), `onlyTrashed()` returns lists of deleted record IDs (`deleted_movie_ids`, `deleted_watchlist_ids`, `deleted_review_ids`, `deleted_collection_ids`). The Flutter client uses these arrays to purge deleted items from local SQLite, preventing "ghost" records from reappearing after another device or an administrator deletes them.
* **Clock-Skew Safety:** The client persists the backend's authoritative UTC `server_time` into `app_meta` (`last_sync_at`) rather than relying on the mobile device's local clock, preventing missed updates caused by incorrect device timezones.

---

## 3.5 Connectivity Detection and User Feedback

CineTrack pairs background reliability with transparent user feedback:
1. **Automatic Reconnect Trigger:** `ConnectivityProvider` listens to `connectivity_plus` network state streams. Whenever the device transitions from offline (`ConnectivityResult.none`) to Wi-Fi or mobile data, `app.dart` automatically triggers `SyncManager.syncNow()` and refreshes active ViewModels.
2. **Visual Status Indicators:** The reusable `OfflineSyncBanner` alerts the user when operating offline or when pending local mutations are queued, while `PendingSyncBadge` marks individual offline-modified cards until confirmed.
3. **Manual Sync Control:** On the Profile & Insights screen, the **Library Sync** card displays the last confirmed sync timestamp, pending queue count, and a one-tap **Sync Now** button for immediate user-initiated synchronisation.

---

## 3.6 Summary

This chapter demonstrated how CineTrack delivers genuine offline-first reliability through a 10-table SQLite schema, optimistic local writes, a persistent FIFO `sync_queue` with dynamic `{server_id}` dependency resolution, Last-Write-Wins HTTP `409` conflict handling, and bandwidth-efficient delta synchronisation with soft-delete tombstones. Chapter 4 examines the backend Laravel RESTful API, Supabase PostgreSQL database design, CRUD lifecycle, validation rules, and error-handling mechanisms in detail.
