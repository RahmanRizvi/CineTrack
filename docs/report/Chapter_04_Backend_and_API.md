# Chapter 4: Backend Integration, Database Design, and API Implementation

## 4.1 Backend Architecture, Cloud Database, and Security

CineTrack communicates with a dedicated **Laravel 13 PHP** RESTful backend API (`/api/v1`) connected to a cloud-hosted **Supabase PostgreSQL** relational database (`ap-south-1`, encrypted TLS Session Pooler on port `5432`). All database queries and migrations are written using Laravel Eloquent ORM and portable ANSI SQL (such as standard `CASE` ordering, `LOWER(...) LIKE` search, and PHP Carbon date bucketing), ensuring seamless portability between cloud **PostgreSQL** in production and local **MySQL** during development and automated testing.

Security across the backend is enforced through four complementary mechanisms:
1. **Token Authentication (`Laravel Sanctum`):** Login (`POST /api/v1/auth/login`) and registration (`POST /api/v1/auth/register`) issue personal access tokens stored as SHA-256 hashes in `personal_access_tokens`. Every protected route sits behind the `auth:sanctum` middleware and verifies the client's `Authorization: Bearer <token>` header.
2. **Role-Based Access Control (RBAC):** Administrative endpoints under `/api/v1/admin/*` pass through the custom `EnsureUserIsAdmin` middleware, which inspects `$request->user()->role === 'admin'` and immediately returns HTTP `403 Forbidden` to standard members.
3. **Model-Level Ownership Policies:** Dedicated Laravel Policies (`WatchlistItemPolicy`, `ReviewPolicy`, `MovieCollectionPolicy`) verify that members can only update or delete records matching their own `user_id`.
4. **Database-Level Row Level Security (RLS):** On Supabase PostgreSQL, Row Level Security is enabled across all 17 tables in the `public` schema, blocking unauthorised public PostgREST access while permitting authenticated server-side Laravel PDO connections.

---

## 4.2 Relational Database Design and Entity-Relationship Diagram

The cloud Supabase PostgreSQL schema comprises **17 tables**: **8 core CineTrack domain tables** (`users`, `genres`, `movies`, `movie_genre`, `watchlist_items`, `reviews`, `collections`, `collection_movie`) and **9 Laravel/Sanctum framework tables** (`personal_access_tokens`, `password_reset_tokens`, `sessions`, `cache`, `cache_locks`, `jobs`, `job_batches`, `failed_jobs`, `migrations`).

Figure 4.1 presents the Entity-Relationship Diagram (ERD) for CineTrack's core domain tables, showing primary keys, foreign keys, soft-delete support, and cardinalities.

```mermaid
erDiagram
    USERS ||--o{ WATCHLIST_ITEMS : tracks
    USERS ||--o{ REVIEWS : writes
    USERS ||--o{ COLLECTIONS : owns
    USERS ||--o{ MOVIES : creates

    MOVIES ||--o{ WATCHLIST_ITEMS : listed_in
    MOVIES ||--o{ REVIEWS : receives
    MOVIES ||--o{ MOVIE_GENRE : tagged_with
    GENRES ||--o{ MOVIE_GENRE : categorises

    COLLECTIONS ||--o{ COLLECTION_MOVIE : contains
    MOVIES ||--o{ COLLECTION_MOVIE : included_in

    USERS {
        bigint id PK
        string name
        string email UK
        string password
        string role
        text bio
        json preferred_genres
        timestamp updated_at
    }

    MOVIES {
        bigint id PK
        string title
        string slug UK
        text synopsis
        int release_year
        int runtime_minutes
        string director
        text cast_summary
        string poster_url
        string backdrop_url
        decimal average_rating
        int reviews_count
        bigint created_by FK
        timestamp deleted_at
    }

    GENRES {
        bigint id PK
        string name UK
        string slug UK
    }

    MOVIE_GENRE {
        bigint movie_id FK
        bigint genre_id FK
    }

    WATCHLIST_ITEMS {
        bigint id PK
        bigint user_id FK
        bigint movie_id FK
        string local_id
        string status
        string priority
        boolean is_favorite
        text personal_note
        date watched_at
        timestamp deleted_at
    }

    REVIEWS {
        bigint id PK
        bigint user_id FK
        bigint movie_id FK
        string local_id
        decimal rating
        string title
        text body
        timestamp deleted_at
    }

    COLLECTIONS {
        bigint id PK
        bigint user_id FK
        string local_id
        string name
        text description
        timestamp deleted_at
    }

    COLLECTION_MOVIE {
        bigint collection_id FK
        bigint movie_id FK
        timestamp added_at
    }
```

*Figure 4.1: Entity-Relationship Diagram (ERD) of CineTrack's Core Relational Database Schema.*

*Table 4.1: Description of Database Tables Hosted on Supabase PostgreSQL*

| Table Name | Category | Purpose and Key Design Details |
| :--- | :--- | :--- |
| `users` | Core Domain | Stores member and admin accounts, hashed passwords, `role` (`user`/`admin`), bio, and preferred genres JSON. |
| `movies` | Core Domain | Master film catalogue (60 seeded films) storing metadata, poster/backdrop URLs, cached `average_rating`, `reviews_count`, and `deleted_at` soft deletes. |
| `genres` & `movie_genre` | Core Domain | Stores 12 film genres and their many-to-many join mappings to movies. |
| `watchlist_items` | Core Domain | Tracks each user's film status (`want_to_watch` / `watched`), priority (`high` / `medium` / `low`), `is_favorite`, `personal_note`, `watched_at`, `local_id`, and `deleted_at`. Enforces unique `(user_id, movie_id)`. |
| `reviews` | Core Domain | Stores half-star ratings (`DECIMAL(2,1)` from `0.5` to `5.0`), optional headline/body, `local_id`, and `deleted_at`. Enforces one active review per `(user_id, movie_id)`. |
| `collections` & `collection_movie` | Core Domain | Stores user-created custom lists (e.g., *Sci-Fi Essentials*) and their many-to-many film assignments (`added_at`). |
| `personal_access_tokens` | Auth (Sanctum) | Stores hashed Laravel Sanctum bearer tokens issued to Flutter clients for stateless API authentication. |
| `migrations`, `sessions`, `cache`, `cache_locks`, `jobs`, `job_batches`, `failed_jobs`, `password_reset_tokens` | Laravel Infrastructure | Standard Laravel 13 operational tables supporting schema version tracking, database caching, asynchronous queue processing, and password reset tokens. |

---

## 4.3 RESTful API Endpoint Catalogue (`/api/v1`)

CineTrack exposes **35 versioned REST API endpoints** under `/api/v1` (defined in `backend/routes/api.php`), applying semantically appropriate HTTP methods (`GET` for retrieval, `POST` for creation, `PUT` for updates, and `DELETE` for removals) and standard HTTP status codes (`200 OK`, `201 Created`, `204 No Content`, `401 Unauthorized`, `403 Forbidden`, `404 Not Found`, `409 Conflict`, `422 Unprocessable Entity`).

*Table 4.2: Complete Catalogue of CineTrack REST API v1 Endpoints (35 Routes)*

| Domain Group | HTTP Method & Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| **Authentication** | `POST /auth/register`, `POST /auth/login` | Public | Register new member or authenticate and issue Sanctum token. |
| **Session & Profile** | `POST /auth/logout`, `GET /auth/me`, `GET /profile`, `PUT /profile`, `GET /profile/stats` | Authenticated | Revoke token, fetch active user, update bio/name, and retrieve viewing analytics KPIs and 6-month chart data. |
| **Movie Catalogue** | `GET /genres`, `GET /movies/home`, `GET /movies`, `GET /movies/{movie}` | Authenticated | Fetch genres, curated Home feed rails, searchable/filterable/paginated Explore catalogue, and full Movie details. |
| **Watchlist CRUD** | `GET /watchlist`, `POST /watchlist`, `PUT /watchlist/{id}`, `DELETE /watchlist/{id}` | Authenticated (Owner) | List, add/upsert, update status/priority/favourite/note, and soft-delete personal watchlist items. |
| **Reviews CRUD** | `GET /movies/{movie}/reviews`, `POST /movies/{movie}/reviews`, `GET /my-reviews`, `PUT /reviews/{id}`, `DELETE /reviews/{id}` | Authenticated (Owner) | Paginate film reviews, submit half-star review, filter user's reviews by star count, edit, and delete reviews with live score recalculation. |
| **Collections CRUD** | `GET /collections`, `POST /collections`, `GET /collections/{id}`, `PUT /collections/{id}`, `DELETE /collections/{id}`, `POST /collections/{id}/movies`, `DELETE /collections/{id}/movies/{movie}` | Authenticated (Owner) | Full CRUD on custom movie collections plus adding and removing films within a list. |
| **Offline Sync** | `GET /sync/pull` | Authenticated | Return incremental delta updates and soft-delete tombstones since UTC `since` timestamp. |
| **Admin Studio** | `POST /admin/movies`, `PUT /admin/movies/{id}`, `DELETE /admin/movies/{id}`, `POST /admin/genres`, `DELETE /admin/genres/{id}`, `GET /admin/reviews`, `DELETE /admin/reviews/{id}` | Admin Only (`admin`) | Create, edit, and soft-delete catalogue movies and genres; inspect and moderate community reviews grouped by movie. |

---

## 4.4 Comprehensive CRUD Operations and Validation Matrix

Table 4.3 maps how full Create, Read, Update, and Delete workflows operate end-to-end across CineTrack's core features, alongside the validation rules enforced on both Flutter forms and Laravel controllers.

*Table 4.3: End-to-End CRUD Matrix and Validation Rules Across Entities*

| Entity | Create (`POST`) | Read (`GET`) | Update (`PUT`) | Delete (`DELETE`) | Key Validation Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Watchlist Items** | Add movie from Detail screen (`POST /watchlist`) | Watchlist tabs & Home *Up Next* (`GET /watchlist`) | Toggle *To Watch/Watched*, priority, favourite, notes (`PUT /watchlist/{id}`) | Remove from Watchlist (`DELETE /watchlist/{id}`) | `movie_id` exists; `status` in `want_to_watch,watched`; `priority` in `low,medium,high`; `personal_note` max 1000 chars. |
| **Ratings & Reviews** | Submit review on Movie Detail (`POST /movies/{id}/reviews`) | Community reviews & My Reviews filter (`GET /my-reviews`) | Edit rating/headline/comment (`PUT /reviews/{id}`) | Delete own review or admin moderation (`DELETE /reviews/{id}`) | `rating` required, numeric `0.5–5.0` in exact `0.5` steps; `title` max 120 chars; `body` max 2000 chars. |
| **Custom Collections** | Create new list + add movies (`POST /collections`, `/movies`) | Lists screen with 2×2 mosaics & Detail (`GET /collections`) | Rename or edit list description (`PUT /collections/{id}`) | Delete list or remove movie (`DELETE /collections/{id}`) | `name` required string `1–100` chars; `description` max 500 chars; `movie_id` exists in `movies`. |
| **Movies (Admin)** | Add movie in Curator Studio (`POST /admin/movies`) | Home, Explore, Detail, Admin Catalog (`GET /movies`) | Edit metadata, poster URL & genres (`PUT /admin/movies/{id}`) | Soft-delete movie (`DELETE /admin/movies/{id}`) | `title` required; `synopsis` min 10 chars; `release_year` `1888–2100`; `runtime_minutes` `1–999`; valid URLs; ≥1 valid `genre_ids`. |
| **User Profile** | Member sign-up (`POST /auth/register`) | Profile card & KPI analytics (`GET /profile`, `/stats`) | Edit name & bio (`PUT /profile`) | Session logout (`POST /auth/logout`) | Unique email; password min 8 chars with confirmation; `name` required; `bio` max 500 chars. |

---

## 4.5 Selected API Communication and Error-Handling Code Snippets

### 1. Flutter HTTP Client, Auth Interceptor, and Error Normalisation (`dio_client.dart`)

```dart
// mobile/lib/core/network/dio_client.dart (Selected Excerpt)
class DioClient {
  DioClient(this._tokenStorage) {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  static ApiException mapDioError(Object error) {
    if (error is DioException) {
      final isNet = error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.response == null;

      if (isNet) {
        return ApiException(
          'Unable to reach CineTrack server. Working offline.',
          isNetworkError: true,
        );
      }

      final status = error.response?.statusCode;
      final data = error.response?.data;
      // Extracts Laravel 'message', 'error_code', and 'errors' map cleanly
      return ApiException(
        (data is Map && data['message'] is String)
            ? data['message'] as String
            : 'Request failed ($status).',
        statusCode: status,
        errorCode: data is Map ? data['error_code'] as String? : null,
        responseData: data,
      );
    }
    return ApiException(error.toString());
  }
}
```

**Simple Explanation:**
* **Automatic token attachment:** Instead of manually adding authentication headers in every screen or repository, the `InterceptorsWrapper` reads the saved Sanctum token from `SecureTokenStorage` before each outgoing request and automatically attaches `Authorization: Bearer <token>`.
* **Centralised error handling (`mapDioError`):** Raw network exceptions and Laravel JSON errors are translated into one consistent `ApiException` object. Timeouts and dropped connections set `isNetworkError = true` (which tells repositories to activate offline SQLite fallback), while server validation (`422`), permission (`403`), and sync conflict (`409`) responses preserve the exact Laravel message, status code, and field-level error map for display in the UI.

---

### 2. Half-Star Validation, Ownership Policy, and Conflict Detection (`ReviewController.php`)

```php
// backend/app/Http/Controllers/Api/V1/ReviewController.php (Selected Excerpt)
public function update(Request $request, Review $review, RatingAggregationService $ratingService): JsonResponse
{
    Gate::authorize('update', $review);

    $validated = $request->validate([
        'rating' => [
            'required', 'numeric', 'min:0.5', 'max:5',
            function (string $attribute, mixed $value, \Closure $fail): void {
                if (abs(fmod((float) $value * 2, 1.0)) > 0.001) {
                    $fail('The rating must be in 0.5 star increments (e.g. 3.5, 4.0).');
                }
            },
        ],
        'title' => ['nullable', 'string', 'max:120'],
        'body' => ['nullable', 'string', 'max:2000'],
        'client_updated_at' => ['nullable', 'date'],
    ]);

    if (! empty($validated['client_updated_at'])) {
        $clientTime = Carbon::parse($validated['client_updated_at'])->utc();
        if ($review->updated_at && $review->updated_at->utc()->gt($clientTime)) {
            return response()->json([
                'message' => 'Server has a newer version of this review.',
                'error_code' => 'SYNC_CONFLICT_NEWER_SERVER',
                'data' => new ReviewResource($review->load(['user', 'movie.genres'])),
            ], 409);
        }
    }

    $review->update($validated);
    $summary = $ratingService->recalculate($review->movie);

    return response()->json([
        'message' => 'Review updated successfully.',
        'data' => new ReviewResource($review->load(['user', 'movie.genres'])),
        'movie_rating_summary' => $summary,
    ]);
}
```

**Simple Explanation:**
* **Ownership protection:** `Gate::authorize('update', $review)` runs `ReviewPolicy` first, rejecting any attempt by one member to edit another member's review with HTTP `403 Forbidden`.
* **Strict half-star validation:** Beyond checking `min:0.5` and `max:5`, the custom closure verifies that multiplying the rating by `2` leaves no remainder—accepting valid half-stars like `4.5` while rejecting invalid decimals like `4.3` with HTTP `422`.
* **Conflict check & automatic score recalculation:** If an offline edit arrives with an older `client_updated_at` timestamp than the database row, Laravel returns HTTP `409 Conflict` with the newer server version. Otherwise, it saves the edit and immediately calls `RatingAggregationService::recalculate()` so the movie's `average_rating` and `reviews_count` stay accurate across all screens.

---

### 3. Administrator Catalogue CRUD and Pivot Sync (`AdminMovieController.php`)

```php
// backend/app/Http/Controllers/Api/V1/Admin/AdminMovieController.php (Selected Excerpt)
public function store(Request $request): JsonResponse
{
    $validated = $request->validate([
        'title' => ['required', 'string', 'min:1', 'max:200'],
        'synopsis' => ['required', 'string', 'min:10', 'max:4000'],
        'release_year' => ['required', 'integer', 'min:1888', 'max:2100'],
        'runtime_minutes' => ['required', 'integer', 'min:1', 'max:999'],
        'director' => ['required', 'string', 'max:150'],
        'cast_summary' => ['required', 'string', 'max:1000'],
        'poster_url' => ['nullable', 'url', 'max:500'],
        'genre_ids' => ['required', 'array', 'min:1'],
        'genre_ids.*' => ['integer', 'exists:genres,id'],
    ]);

    $slug = Str::slug($validated['title'].'-'.$validated['release_year']);
    $movie = Movie::create([...$validated, 'slug' => $slug, 'created_by' => $request->user()->id]);
    $movie->genres()->sync($validated['genre_ids']);

    return response()->json([
        'message' => 'Movie created successfully.',
        'data' => new MovieResource($movie->load('genres')),
    ], 201);
}
```

**Simple Explanation:**
* **Comprehensive catalogue validation:** Before inserting a film from the Curator Studio's `MovieEditorScreen`, Laravel validates realistic film bounds (e.g., release year from `1888` onward, valid poster URL format, and at least one existing genre ID).
* **Clean relational persistence:** It generates a URL-safe `slug`, links the creating administrator via `created_by`, synchronises the `movie_genre` many-to-many join table with `$movie->genres()->sync(...)`, and returns HTTP `201 Created` formatted through `MovieResource`.

---

## 4.6 Summary

This chapter detailed CineTrack's full-stack backend integration—connecting the Flutter client via `DioClient` to 35 versioned Laravel 13 REST endpoints backed by a secure, RLS-enabled Supabase PostgreSQL database. Complete HTTP CRUD operations, strict client and server validation, ownership policies, real-time rating aggregation, and unified error handling together ensure reliable data communication across every screen. Chapter 5 documents and justifies all major third-party libraries and tools selected for the mobile and backend tiers.
