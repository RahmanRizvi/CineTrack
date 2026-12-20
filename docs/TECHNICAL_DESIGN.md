# CineTrack — Phase 1 Technical Design Specification
## Database Schemas, REST API Contract & Flutter MVVM Architecture

**Document Version:** 1.0  
**Related Specification:** [cinetrack_srs_and_plan.md](file:///Users/rahmanrizvi/.gemini/antigravity/brain/5b74fb01-e42a-4dfb-8c91-dbc64f7b19fd/cinetrack_srs_and_plan.md)  
**Target Stack:** Flutter & Dart (MVVM + Riverpod + SQLite) | Laravel PHP (Sanctum + MySQL)  
**Status:** Draft — Pending Approval Before Code Scaffolding

> [!IMPORTANT]
> This blueprint locks down the exact database tables, offline sync contracts, REST API payloads, and Flutter MVVM structure before any source code is generated. Once approved, we will proceed directly to **Phase 2: Project Scaffolding & Backend/Mobile Implementation**.

---

## 1. MySQL Relational Database Design (Backend)

### 1.1 Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    USERS ||--o{ WATCHLIST_ITEMS : "tracks"
    USERS ||--o{ REVIEWS : "writes"
    USERS ||--o{ COLLECTIONS : "creates"
    USERS ||--o{ MOVIES : "curates (admin)"

    MOVIES ||--o{ MOVIE_GENRE : "categorized by"
    GENRES ||--o{ MOVIE_GENRE : "contains"
    MOVIES ||--o{ WATCHLIST_ITEMS : "tracked in"
    MOVIES ||--o{ REVIEWS : "receives"
    MOVIES ||--o{ COLLECTION_MOVIE : "included in"
    COLLECTIONS ||--o{ COLLECTION_MOVIE : "groups"

    USERS {
        bigint id PK
        varchar name
        varchar email UK
        varchar password
        enum role
        text bio
        json preferred_genres
        timestamp created_at
        timestamp updated_at
    }

    GENRES {
        bigint id PK
        varchar name UK
        varchar slug UK
        timestamp created_at
        timestamp updated_at
    }

    MOVIES {
        bigint id PK
        varchar title
        varchar slug UK
        text synopsis
        smallint release_year
        smallint runtime_minutes
        varchar director
        text cast_summary
        varchar poster_url
        varchar backdrop_url
        decimal average_rating
        int reviews_count
        bigint created_by FK
        timestamp created_at
        timestamp updated_at
        timestamp deleted_at
    }

    MOVIE_GENRE {
        bigint movie_id PK,FK
        bigint genre_id PK,FK
    }

    WATCHLIST_ITEMS {
        bigint id PK
        bigint user_id FK
        bigint movie_id FK
        char local_id
        enum status
        enum priority
        boolean is_favorite
        text personal_note
        date watched_at
        timestamp created_at
        timestamp updated_at
        timestamp deleted_at
    }

    REVIEWS {
        bigint id PK
        bigint user_id FK
        bigint movie_id FK
        char local_id
        tinyint rating
        varchar title
        text body
        timestamp created_at
        timestamp updated_at
        timestamp deleted_at
    }

    COLLECTIONS {
        bigint id PK
        bigint user_id FK
        char local_id
        varchar name
        text description
        timestamp created_at
        timestamp updated_at
        timestamp deleted_at
    }

    COLLECTION_MOVIE {
        bigint collection_id PK,FK
        bigint movie_id PK,FK
        timestamp added_at
    }
```

### 1.2 Detailed MySQL Table Specifications

#### `users`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | Primary identifier |
| `name` | `VARCHAR(100)` | `NOT NULL` | Display name |
| `email` | `VARCHAR(255)` | `NOT NULL, UNIQUE` | Login credential |
| `password` | `VARCHAR(255)` | `NOT NULL` | Bcrypt/Argon2 hashed |
| `role` | `ENUM('user', 'admin')` | `NOT NULL, DEFAULT 'user'` | RBAC discriminator |
| `bio` | `TEXT` | `NULLABLE` | Short user bio |
| `preferred_genres` | `JSON` | `NULLABLE` | Array of preferred genre IDs |
| `created_at` / `updated_at` | `TIMESTAMP` | `NULLABLE` | Managed by Eloquent |

*(Laravel Sanctum's standard `personal_access_tokens` table stores hashed API tokens with abilities `['user']` or `['admin']`.)*

#### `genres`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | Genre identifier |
| `name` | `VARCHAR(60)` | `NOT NULL, UNIQUE` | e.g., `Sci-Fi`, `Thriller`, `Drama` |
| `slug` | `VARCHAR(80)` | `NOT NULL, UNIQUE` | URL/filter friendly key |
| `created_at` / `updated_at` | `TIMESTAMP` | `NULLABLE` | Delta sync tracking |

#### `movies`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | Movie identifier |
| `title` | `VARCHAR(200)` | `NOT NULL, INDEX` | Searchable title |
| `slug` | `VARCHAR(220)` | `NOT NULL, UNIQUE` | Unique slug |
| `synopsis` | `TEXT` | `NOT NULL` | Plot summary |
| `release_year` | `SMALLINT UNSIGNED` | `NOT NULL, INDEX` | Filterable release year |
| `runtime_minutes` | `SMALLINT UNSIGNED` | `NOT NULL` | Used for watch-time analytics |
| `director` | `VARCHAR(150)` | `NOT NULL` | Searchable director name |
| `cast_summary` | `TEXT` | `NOT NULL` | Comma-separated primary cast |
| `poster_url` | `VARCHAR(500)` | `NULLABLE` | Poster image URL |
| `backdrop_url` | `VARCHAR(500)` | `NULLABLE` | Wide banner image URL |
| `average_rating` | `DECIMAL(3,2)` | `NOT NULL, DEFAULT 0.00, INDEX` | Denormalized cache updated on review C/U/D |
| `reviews_count` | `INT UNSIGNED` | `NOT NULL, DEFAULT 0` | Count of active reviews |
| `created_by` | `BIGINT UNSIGNED` | `NULLABLE, FK -> users(id) ON DELETE SET NULL` | Admin who added entry |
| `created_at` / `updated_at` | `TIMESTAMP` | `NULLABLE, INDEX(updated_at)` | Delta sync cursor |
| `deleted_at` | `TIMESTAMP` | `NULLABLE` | Soft delete so offline clients learn of removals |

#### `movie_genre` (Pivot)
- Composite Primary Key: `(movie_id, genre_id)`
- `movie_id` `FK -> movies(id) ON DELETE CASCADE`
- `genre_id` `FK -> genres(id) ON DELETE CASCADE`

#### `watchlist_items`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | Server ID |
| `user_id` | `BIGINT UNSIGNED` | `NOT NULL, FK -> users(id) ON DELETE CASCADE` | Owner |
| `movie_id` | `BIGINT UNSIGNED` | `NOT NULL, FK -> movies(id) ON DELETE CASCADE` | Tracked movie |
| `local_id` | `CHAR(36)` | `NULLABLE, INDEX` | Client UUID for idempotent offline POST |
| `status` | `ENUM('want_to_watch', 'watching', 'watched')` | `NOT NULL, DEFAULT 'want_to_watch'` | Tracking status |
| `priority` | `ENUM('low', 'medium', 'high')` | `NOT NULL, DEFAULT 'medium'` | Watchlist priority |
| `is_favorite` | `BOOLEAN` | `NOT NULL, DEFAULT FALSE` | Favorite marker |
| `personal_note` | `TEXT` | `NULLABLE` | Private user note |
| `watched_at` | `DATE` | `NULLABLE` | Logged completion date (for monthly stats) |
| `created_at` / `updated_at` | `TIMESTAMP` | `NULLABLE` | UTC timestamps for LWW conflict check |
| `deleted_at` | `TIMESTAMP` | `NULLABLE` | Soft delete for delta sync |
- **Indexes:** `UNIQUE(user_id, movie_id)`, `INDEX(user_id, status)`, `INDEX(user_id, updated_at)`

#### `reviews`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | Server ID |
| `user_id` | `BIGINT UNSIGNED` | `NOT NULL, FK -> users(id) ON DELETE CASCADE` | Reviewer |
| `movie_id` | `BIGINT UNSIGNED` | `NOT NULL, FK -> movies(id) ON DELETE CASCADE` | Reviewed movie |
| `local_id` | `CHAR(36)` | `NULLABLE, INDEX` | Client UUID for idempotent offline POST |
| `rating` | `TINYINT UNSIGNED` | `NOT NULL` | Validated `1` to `5` |
| `title` | `VARCHAR(120)` | `NULLABLE` | Optional headline |
| `body` | `TEXT` | `NULLABLE` | Optional written review |
| `created_at` / `updated_at` | `TIMESTAMP` | `NULLABLE` | UTC timestamps for LWW |
| `deleted_at` | `TIMESTAMP` | `NULLABLE` | Soft delete (user delete or admin moderation) |
- **Indexes:** `UNIQUE(user_id, movie_id)`, `INDEX(movie_id, created_at)`, `INDEX(user_id, rating)`

#### `collections` & `collection_movie`
- **`collections`:** `id` PK, `user_id` FK (`CASCADE`), `local_id` `CHAR(36)` nullable, `name` `VARCHAR(120)` NOT NULL, `description` `TEXT` nullable, `created_at`, `updated_at`, `deleted_at`. Index: `(user_id, updated_at)`.
- **`collection_movie`:** Composite PK `(collection_id, movie_id)`, both FK `ON DELETE CASCADE`, plus `added_at` `TIMESTAMP`.

> [!TIP]
> Including `local_id` (client UUID) on offline-creatable entities guarantees **idempotent retries**: if a mobile device sends `POST /api/v1/reviews` and loses connectivity before receiving HTTP 201, retrying the same queued job with the same `local_id` updates/returns the existing row instead of throwing a duplicate error.

---

## 2. SQLite Local Database Design (Flutter Offline Storage)

Stored on-device via `sqflite` (`cinetrack_v1.db`), scoped to the currently signed-in user (cleared on logout).

### 2.1 Local Tables Overview

| SQLite Table | Purpose | Key Columns & Sync Metadata |
| :--- | :--- | :--- |
| `app_meta` | Persistent key–value state | `key TEXT PK`, `value TEXT` (stores `last_sync_at`, `active_user_id`, `theme_mode`) |
| `user_profile_cache` | Cached signed-in user | `id INTEGER PK`, `name`, `email`, `role`, `bio`, `preferred_genres_json`, `updated_at` |
| `genres_cache` | Offline genre filters | `id INTEGER PK`, `name`, `slug` |
| `movies_cache` | Offline browsable catalog | `id INTEGER PK`, `title`, `synopsis`, `release_year`, `runtime_minutes`, `director`, `cast_summary`, `poster_url`, `backdrop_url`, `average_rating REAL`, `reviews_count INTEGER`, `updated_at` |
| `movie_genres_cache` | Local movie–genre join | `movie_id INTEGER`, `genre_id INTEGER`, `PRIMARY KEY(movie_id, genre_id)` |
| `watchlist_local` | Offline-writable watchlist | `local_id TEXT PK`, `server_id INTEGER UNIQUE`, `movie_id INTEGER UNIQUE`, `status`, `priority`, `is_favorite INTEGER`, `personal_note`, `watched_at`, `sync_status TEXT`, `updated_at TEXT`, `is_deleted INTEGER DEFAULT 0` |
| `reviews_local` | Cached + offline-writable reviews | `local_id TEXT PK`, `server_id INTEGER UNIQUE`, `movie_id INTEGER`, `user_id INTEGER`, `author_name TEXT`, `rating INTEGER`, `title`, `body`, `is_mine INTEGER`, `sync_status TEXT`, `updated_at TEXT`, `is_deleted INTEGER DEFAULT 0` |
| `collections_local` | Offline-writable collections | `local_id TEXT PK`, `server_id INTEGER UNIQUE`, `name`, `description`, `sync_status TEXT`, `updated_at TEXT`, `is_deleted INTEGER DEFAULT 0` |
| `collection_movies_local` | Local collection memberships | `collection_local_id TEXT`, `movie_id INTEGER`, `added_at TEXT`, `sync_status TEXT`, `is_deleted INTEGER DEFAULT 0`, `PRIMARY KEY(collection_local_id, movie_id)` |
| `sync_queue` | Ordered FIFO mutation outbox | `id INTEGER PK AUTOINCREMENT`, `entity_type TEXT`, `local_entity_id TEXT`, `operation TEXT`, `endpoint TEXT`, `http_method TEXT`, `payload_json TEXT`, `client_updated_at TEXT`, `retry_count INTEGER DEFAULT 0`, `last_error TEXT`, `created_at TEXT` |

### 2.2 Record Synchronization State Machine

```mermaid
stateDiagram-v2
    [*] --> pending_create : Created Offline
    [*] --> synced : Fetched from API

    pending_create --> syncing : Network Available / Sync Now
    synced --> pending_update : Edited Offline
    synced --> pending_delete : Deleted Offline

    pending_update --> syncing : Network Available / Sync Now
    pending_delete --> syncing : Network Available / Sync Now

    syncing --> synced : HTTP 2xx / LWW Reconciled
    syncing --> removed : HTTP 2xx Delete Confirmed
    syncing --> pending_create : Network Error (Retry Queued)
    syncing --> pending_update : Network Error (Retry Queued)
    syncing --> pending_delete : Network Error (Retry Queued)

    removed --> [*]
```

---

## 3. Laravel REST API v1 Contract

**Base URL:** `/api/v1`  
**Content-Type & Accept:** `application/json`  
**Authentication Header (protected routes):** `Authorization: Bearer <sanctum_token>`

### 3.1 Standard Response Envelopes

**Success (Single / Collection):**
```json
{
  "data": { ... },
  "meta": { "current_page": 1, "last_page": 5, "per_page": 20, "total": 96 },
  "message": "Success"
}
```

**Validation / Business Error (422 / 403 / 404 / 409):**
```json
{
  "message": "The given data was invalid.",
  "error_code": "VALIDATION_ERROR",
  "errors": {
    "rating": ["The rating must be between 1 and 5."]
  }
}
```

### 3.2 Complete Endpoint Matrix

#### Authentication (`/api/v1/auth`)
| Method | Path | Request Body | Response | Auth |
| :--- | :--- | :--- | :--- | :--- |
| `POST` | `/auth/register` | `{ name, email, password, password_confirmation }` | `201`: `{ data: { user, token } }` | Public |
| `POST` | `/auth/login` | `{ email, password, device_name? }` | `200`: `{ data: { user, token } }` | Public |
| `POST` | `/auth/logout` | *(empty)* | `200`: `{ message: "Logged out" }` | Bearer |
| `GET` | `/auth/me` | — | `200`: `{ data: user }` | Bearer |

#### Profile & Personal Viewing Insights (`/api/v1/profile`)
| Method | Path | Request / Query | Response | Auth |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/profile` | — | `200`: `{ data: user }` | Bearer |
| `PUT` | `/profile` | `{ name, bio?, preferred_genres?: int[] }` | `200`: `{ data: user }` | Bearer |
| `GET` | `/profile/stats` | — | `200`: `{ data: { total_watched, total_watchlist, total_favorites, total_runtime_minutes, average_rating_given, reviews_count, collections_count, top_genres: [{ genre, count }], monthly_watches: [{ month, count }] } }` | Bearer |

#### Movies & Genres Catalog (`/api/v1/movies`, `/api/v1/genres`)
| Method | Path | Query Parameters | Response | Auth |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/genres` | — | `200`: `{ data: Genre[] }` | Bearer |
| `GET` | `/movies` | `search`, `genre_id`, `year_from`, `year_to`, `min_rating`, `sort` (`rating_desc` \| `year_desc` \| `newest` \| `title_asc`), `page`, `per_page` | `200`: `{ data: MovieSummary[], meta: Pagination }` | Bearer |
| `GET` | `/movies/home` | — | `200`: `{ data: { featured: Movie[], top_rated: Movie[], recently_added: Movie[], up_next: WatchlistItem[] } }` | Bearer |
| `GET` | `/movies/{movie}` | — | `200`: `{ data: MovieDetail (includes genres, user_watchlist, user_review, recent_reviews) }` | Bearer |

#### Watchlist & Watch Log (`/api/v1/watchlist`)
| Method | Path | Request Body / Query | Response | Auth |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/watchlist` | `status?` (`want_to_watch` \| `watching` \| `watched`), `favorite?` (`1`) | `200`: `{ data: WatchlistItemWithMovie[] }` | Bearer |
| `POST` | `/watchlist` | `{ movie_id, local_id?, status, priority?, is_favorite?, personal_note?, watched_at?, client_updated_at? }` | `201`: `{ data: WatchlistItem }` *(idempotent on `user_id + movie_id`)* | Bearer |
| `PUT` | `/watchlist/{watchlistItem}` | `{ status?, priority?, is_favorite?, personal_note?, watched_at?, client_updated_at? }` | `200`: `{ data: WatchlistItem }` *(or `409` with server record if server is newer)* | Owner |
| `DELETE` | `/watchlist/{watchlistItem}` | — | `204 No Content` | Owner |

#### Ratings & Reviews (`/api/v1/reviews`)
| Method | Path | Request Body / Query | Response | Auth |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/movies/{movie}/reviews` | `page`, `per_page` | `200`: `{ data: Review[], meta }` | Bearer |
| `GET` | `/my-reviews` | `rating?` (`1`..`5`) | `200`: `{ data: ReviewWithMovie[] }` | Bearer |
| `POST` | `/movies/{movie}/reviews` | `{ rating (1..5), title?, body?, local_id?, client_updated_at? }` | `201`: `{ data: Review, movie_rating_summary }` | Bearer |
| `PUT` | `/reviews/{review}` | `{ rating, title?, body?, client_updated_at? }` | `200`: `{ data: Review, movie_rating_summary }` | Owner |
| `DELETE` | `/reviews/{review}` | — | `200`: `{ message, movie_rating_summary }` | Owner / Admin |

#### Custom Collections (`/api/v1/collections`)
| Method | Path | Request Body | Response | Auth |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/collections` | — | `200`: `{ data: CollectionSummary[] (with movies_count & preview_posters) }` | Bearer |
| `POST` | `/collections` | `{ name, description?, local_id?, client_updated_at? }` | `201`: `{ data: Collection }` | Bearer |
| `GET` | `/collections/{collection}` | — | `200`: `{ data: CollectionWithMovies }` | Owner |
| `PUT` | `/collections/{collection}` | `{ name, description?, client_updated_at? }` | `200`: `{ data: Collection }` | Owner |
| `DELETE` | `/collections/{collection}` | — | `204 No Content` | Owner |
| `POST` | `/collections/{collection}/movies` | `{ movie_id }` | `200`: `{ data: CollectionWithMovies }` | Owner |
| `DELETE` | `/collections/{collection}/movies/{movie}` | — | `200`: `{ data: CollectionWithMovies }` | Owner |

#### Delta Synchronization (`/api/v1/sync`)
| Method | Path | Query Parameters | Response | Auth |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/sync/pull` | `since` (optional ISO-8601 UTC timestamp) | `200`: `{ data: { server_time, genres, movies, deleted_movie_ids, watchlist_items, deleted_watchlist_ids, my_reviews, deleted_review_ids, collections, deleted_collection_ids } }` | Bearer |

#### Admin Catalog & Review Moderation (`/api/v1/admin`)
*(All routes guarded by `auth:sanctum` + `role:admin` middleware; returns `403` for non-admin users.)*

| Method | Path | Request Body / Query | Response |
| :--- | :--- | :--- | :--- |
| `POST` | `/admin/movies` | `{ title, synopsis, release_year, runtime_minutes, director, cast_summary, poster_url?, backdrop_url?, genre_ids: int[] }` | `201`: `{ data: MovieDetail }` |
| `PUT` | `/admin/movies/{movie}` | Same fields as `POST` | `200`: `{ data: MovieDetail }` |
| `DELETE` | `/admin/movies/{movie}` | — | `204 No Content` |
| `POST` | `/admin/genres` | `{ name }` | `201`: `{ data: Genre }` |
| `DELETE` | `/admin/genres/{genre}` | — | `204 No Content` |
| `GET` | `/admin/reviews` | `search?`, `page`, `per_page` | `200`: `{ data: ReviewWithUserAndMovie[], meta }` |
| `DELETE` | `/admin/reviews/{review}` | — | `200`: `{ message: "Review removed by moderator" }` |

### 3.3 Laravel Backend Project Structure

```text
backend/
├── app/
│   ├── Http/
│   │   ├── Controllers/Api/V1/
│   │   │   ├── AuthController.php
│   │   │   ├── ProfileController.php
│   │   │   ├── MovieController.php
│   │   │   ├── GenreController.php
│   │   │   ├── WatchlistController.php
│   │   │   ├── ReviewController.php
│   │   │   ├── CollectionController.php
│   │   │   ├── SyncController.php
│   │   │   └── Admin/
│   │   │       ├── AdminMovieController.php
│   │   │       ├── AdminGenreController.php
│   │   │       └── AdminReviewController.php
│   │   ├── Middleware/EnsureUserIsAdmin.php
│   │   ├── Requests/          # FormRequest validation classes
│   │   └── Resources/         # Clean JSON API Resources
│   ├── Models/                # User, Movie, Genre, WatchlistItem, Review, MovieCollection
│   ├── Policies/              # WatchlistItemPolicy, ReviewPolicy, MovieCollectionPolicy
│   └── Services/              # RatingAggregationService, UserStatsService, SyncService
├── database/
│   ├── migrations/
│   └── seeders/               # GenreSeeder, MovieSeeder (60+ curated films), DemoUserSeeder
├── routes/api.php
└── tests/Feature/Api/         # PHPUnit feature tests for Auth, CRUD, RBAC, Sync
```

---

## 4. Flutter MVVM + Riverpod Architecture Blueprint

### 4.1 Strict Layer Dependency Rules
1. **Views (`presentation/screens`, `presentation/widgets`):** Pure Material 3 Flutter widgets (`ConsumerWidget` / `ConsumerStatefulWidget`). They only watch Riverpod ViewModel states and invoke ViewModel methods—never directly touching `Dio` or `sqflite`.
2. **ViewModels (`presentation/viewmodels`):** Riverpod `Notifier` / `AsyncNotifier` classes that manage screen UI state, form validation, loading/error states, and call Repository methods.
3. **Repositories (`data/repositories`):** Single source of truth coordinating Remote Data Sources (Laravel API via `Dio`), Local Data Sources (SQLite DAOs), and the `SyncManager`.
4. **Models (`data/models`):** Immutable Dart data classes with `fromJson`, `toJson`, `fromSqfliteMap`, `toSqfliteMap`, and `copyWith`.

### 4.2 Flutter Feature-First MVVM Directory Structure

```text
mobile/
└── lib/
    ├── main.dart
    ├── app.dart                           # MaterialApp.router + ThemeMode + Sync observer
    ├── core/
    │   ├── config/api_config.dart         # Base URL (10.0.2.2 / 127.0.0.1 / custom)
    │   ├── theme/app_theme.dart           # Material 3 Light & Dark cinema palette
    │   ├── routing/app_router.dart        # GoRouter + Auth & Admin route guards
    │   ├── network/
    │   │   ├── dio_client.dart            # Sanctum Bearer interceptor + error mapper
    │   │   └── connectivity_provider.dart # Real-time online/offline StreamProvider
    │   ├── storage/
    │   │   ├── secure_token_storage.dart  # flutter_secure_storage wrapper
    │   │   └── app_database.dart          # sqflite schema creation & migration
    │   ├── sync/
    │   │   ├── sync_queue_dao.dart        # FIFO outbox CRUD
    │   │   └── sync_manager.dart          # Push queue + Pull delta + LWW reconciler
    │   └── widgets/                       # Shared MovieCard, OfflineBanner, StarRating, EmptyState
    └── features/
        ├── auth/                          # Login & Register (Models, Repo, AuthViewModel, Screens)
        ├── home/                          # Screen 1: Home / Discovery Dashboard
        ├── catalog/                       # Screen 2: Explore & Search Catalog
        ├── movie_detail/                  # Screen 3: Movie Detail + Review Sheet
        ├── watchlist/                     # Screen 4: My Watchlist & Watch Log
        ├── collections/                   # Screen 5: Custom Collections + Collection Detail
        ├── reviews/                       # Screen 6: My Reviews & Ratings
        ├── insights_profile/              # Screen 7: Viewing Insights & Profile + Sync Center
        └── admin/                         # Screen 8: Admin Catalog & Review Moderation
```

### 4.3 Riverpod Provider Architecture

```mermaid
flowchart TD
    subgraph Core["Core Singleton Providers"]
        DB["appDatabaseProvider (SQLite)"]
        Sec["secureStorageProvider"]
        Conn["connectivityProvider (Online/Offline)"]
        Dio["dioClientProvider (Sanctum Token)"]
        Sync["syncManagerProvider (Push/Pull Engine)"]
    end

    subgraph Repos["Repository Providers"]
        AuthRepo["authRepositoryProvider"]
        MovieRepo["movieRepositoryProvider"]
        WatchRepo["watchlistRepositoryProvider"]
        RevRepo["reviewRepositoryProvider"]
        CollRepo["collectionRepositoryProvider"]
        ProfRepo["profileRepositoryProvider"]
        AdminRepo["adminRepositoryProvider"]
    end

    subgraph VMs["ViewModel Providers (MVVM)"]
        AuthVM["authViewModelProvider"]
        HomeVM["homeViewModelProvider"]
        CatVM["catalogViewModelProvider"]
        DetVM["movieDetailViewModelProvider(movieId)"]
        WatchVM["watchlistViewModelProvider"]
        CollVM["collectionsViewModelProvider"]
        RevVM["myReviewsViewModelProvider"]
        ProfVM["insightsProfileViewModelProvider"]
        AdminVM["adminViewModelProvider"]
    end

    Sec --> Dio
    Dio --> AuthRepo
    Dio --> MovieRepo
    Dio --> WatchRepo
    Dio --> RevRepo
    Dio --> CollRepo
    Dio --> ProfRepo
    Dio --> AdminRepo

    DB --> MovieRepo
    DB --> WatchRepo
    DB --> RevRepo
    DB --> CollRepo
    DB --> Sync
    Conn --> Sync
    Dio --> Sync

    AuthRepo --> AuthVM
    MovieRepo --> HomeVM
    MovieRepo --> CatVM
    MovieRepo --> DetVM
    WatchRepo --> WatchVM
    WatchRepo --> DetVM
    RevRepo --> RevVM
    RevRepo --> DetVM
    CollRepo --> CollVM
    CollRepo --> DetVM
    ProfRepo --> ProfVM
    AdminRepo --> AdminVM
```

### 4.4 Navigation & Route Map (`go_router`)

| Route Path | Screen | Access Guard | Navigation Host |
| :--- | :--- | :--- | :--- |
| `/login` | Login Screen | Public (redirects to `/home` if authed) | Standalone |
| `/register` | Registration Screen | Public (redirects to `/home` if authed) | Standalone |
| `/home` | **Screen 1:** Home / Discovery Dashboard | Authenticated | Bottom Nav Tab 1 |
| `/explore` | **Screen 2:** Explore & Search Catalog | Authenticated | Bottom Nav Tab 2 |
| `/watchlist` | **Screen 4:** My Watchlist & Watch Log | Authenticated | Bottom Nav Tab 3 |
| `/collections` | **Screen 5:** Custom Collections | Authenticated | Bottom Nav Tab 4 |
| `/collections/:localId` | Custom Collection Detail *(sub-view of S5)* | Authenticated | Pushed route |
| `/profile` | **Screen 7:** Viewing Insights & Profile | Authenticated | Bottom Nav Tab 5 |
| `/movies/:id` | **Screen 3:** Movie Detail Screen | Authenticated | Pushed route (from S1/S2/S4/S5) |
| `/my-reviews` | **Screen 6:** My Reviews & Ratings | Authenticated | Pushed route (from S7 Profile) |
| `/admin` | **Screen 8:** Admin Catalog & Moderation | Authenticated + `role == 'admin'` | Pushed route (visible only to Admin on S7) |

### 4.5 Recommended Flutter Packages (Lean & Proven)
- **State Management:** `flutter_riverpod`
- **Routing:** `go_router`
- **Networking:** `dio`
- **Offline Persistence:** `sqflite`, `path`
- **Secure Token Storage:** `flutter_secure_storage`
- **Connectivity & IDs:** `connectivity_plus`, `uuid`
- **Images & Charts:** `cached_network_image`, `fl_chart` (lightweight genre/monthly analytics charts)
- **Formatting:** `intl`

---

## 5. Next Phase: Implementation Roadmap (Awaiting Approval)

Upon your approval of this Phase 1 Technical Design Specification, we will move into **Phase 2: Code Implementation** in the `/Users/rahmanrizvi/Documents/CineTrack` workspace in this structured sequence:

1. **Environment Verification:** Check local PHP, Composer, MySQL, and Flutter SDK versions available on your machine.
2. **Backend (`backend/`):** Scaffold Laravel API, MySQL migrations, Eloquent models, 60+ seeded movies across 10+ genres (plus demo User & Admin accounts), Sanctum auth, all `/api/v1` endpoints, and PHPUnit feature tests.
3. **Mobile (`mobile/`):** Scaffold Flutter MVVM + Riverpod app, SQLite schema + `SyncManager`, Material 3 theme, auth screens, and all 8 independent functional screens with offline-first support and widget/unit tests.
4. **End-to-End Verification:** Verify API test suite, Flutter analysis/tests, and online + offline synchronization flows.
