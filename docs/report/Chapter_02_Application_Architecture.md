# Chapter 2: Application Architecture and State Management

## 2.1 Architectural Pattern Selection and Justification

Building a full-stack mobile application with offline persistence, asynchronous REST API communication, and role-based access control requires a disciplined software architecture that prevents business logic from leaking into user-interface widgets. CineTrack adopts a **decoupled two-tier architecture**:

1. **Mobile Client (Flutter & Dart):** Implements the **Model–View–ViewModel (MVVM)** pattern combined with the **Repository Pattern** and **Riverpod 3** reactive state management.
2. **Backend Service (Laravel 13 PHP & Supabase PostgreSQL):** Implements a layered **Model–View–Controller (MVC) REST API** augmented with dedicated **Service**, **Policy**, **Middleware**, and **API Resource** layers.

### Why MVVM Over MVC or MVP for Flutter?
Flutter uses a declarative UI paradigm where widgets are immutable descriptions rebuilt reactively from state. Traditional **Model–View–Controller (MVC)** frequently results in "fat widgets" or tightly coupled controllers directly mutating UI state, while **Model–View–Presenter (MVP)** requires boilerplate view interfaces (`attachView`/`detachView`) that conflict with Flutter's declarative widget tree.

**MVVM** maps naturally onto Flutter and Riverpod:
* **Views (Screens & Widgets)** remain purely declarative—they render UI from immutable state snapshots and forward user intents to ViewModels without knowing whether data came from a REST endpoint or local SQLite.
* **ViewModels (`Notifier` / `AsyncNotifier`)** encapsulate presentation logic, loading/error states (`AsyncValue`), and cross-feature state invalidation, completely decoupled from `BuildContext`.
* **Repositories** mediate between remote API services (`DioClient`) and local persistence (`LocalCacheService`, `SyncQueueDao`), enforcing a single source of truth for each domain entity.
* **Models** define immutable Dart data classes with explicit JSON and SQLite serialisation (`fromJson`, `toMap`, `copyWith`).

---

## 2.2 System and Application Architecture Diagram

Figure 2.1 illustrates the end-to-end architectural layers of CineTrack, showing strict separation of concerns across the Flutter MVVM client, local SQLite offline engine, Laravel RESTful backend, and cloud-hosted Supabase PostgreSQL database.

```mermaid
flowchart TD
    subgraph Client["Flutter Mobile Client (MVVM + Riverpod 3)"]
        direction TB
        V["Presentation Layer (Views)<br/>Screens & Reusable Custom Widgets<br/>(Home, Explore, Detail, Watchlist, Lists, Reviews, Profile, Admin)"]
        R["Declarative Routing<br/>GoRouter (Auth & Role Guards)"]
        VM["State Management Layer (ViewModels)<br/>Riverpod 3 Notifiers & AsyncNotifiers<br/>(9 Feature ViewModels + Auth + Theme)"]
        REPO["Data Access Layer (Repositories)<br/>Auth, Movie, Watchlist, Review, Collection, Profile, Admin"]
        subgraph Infra["Core Infrastructure & Services"]
            DIO["DioClient<br/>(HTTP + Sanctum Bearer Interceptor)"]
            SQL["LocalCacheService & AppDatabase<br/>(10-Table SQLite Cache)"]
            SYNC["SyncManager & SyncQueueDao<br/>(FIFO Outbox + Connectivity Listener)"]
            SEC["SecureTokenStorage<br/>(Keystore / Keychain + Fallback)"]
        end
    end

    subgraph Backend["Laravel 13 REST API Backend (/api/v1)"]
        direction TB
        MW["Routes & Middleware<br/>Sanctum Auth + EnsureUserIsAdmin + CORS"]
        CTRL["API Controllers (11 Controllers)<br/>Request Validation & Response Dispatch"]
        POL["Authorization Policies<br/>WatchlistItem, Review, MovieCollection"]
        SVC["Domain Services<br/>RatingAggregation, UserStats, SyncService"]
        ORM["Eloquent Models & API Resources<br/>JSON Serialization & Soft Deletes"]
    end

    DB[("Cloud Database<br/>Supabase PostgreSQL<br/>(17 Tables + RLS Enabled)<br/>MySQL Portable")]

    V -->|"User Events / Intents"| VM
    V -.->|"Route Navigation"| R
    VM -->|"Reactive State (AsyncValue)"| V
    VM -->|"Domain Requests"| REPO
    REPO --> DIO
    REPO --> SQL
    REPO --> SYNC
    DIO --> SEC
    SYNC -->|"FIFO Replay & Delta Pull"| DIO
    DIO <-->|"HTTPS JSON (GET/POST/PUT/DELETE)"| MW
    MW --> CTRL
    CTRL --> POL
    CTRL --> SVC
    CTRL --> ORM
    SVC --> ORM
    ORM <-->|"PDO / TLS Pooler"| DB
```

*Figure 2.1: End-to-End CineTrack System Architecture Illustrating Flutter MVVM Layers, Local SQLite Offline Engine, and Laravel RESTful Backend.*

---

## 2.3 Separation of Responsibilities Across Layers

To satisfy clean architecture principles and maximise testability, each layer in CineTrack has a strictly bounded responsibility:

1. **Presentation Layer (`features/*/screens/` and `core/widgets/`):**
   * Composed exclusively of `ConsumerWidget` and `ConsumerStatefulWidget` classes.
   * Observes ViewModel providers using `ref.watch(...)` to reactively display loading skeletons (`CinemaShimmerBox`), empty states (`EmptyStateView`), error retry views (`ErrorRetryView`), or populated data lists.
   * Performs client-side form validation (e.g., email format, password confirmation, mandatory half-star selection) before invoking ViewModel methods via `ref.read(...notifier)`.
   * Contains **zero** direct HTTP calls (`Dio`) and **zero** direct SQL queries (`sqflite`).

2. **ViewModel / State Management Layer (`features/*/viewmodels/`):**
   * Nine dedicated feature ViewModels (`AuthViewModel`, `HomeViewModel`, `CatalogViewModel`, `MovieDetailViewModel`, `WatchlistViewModel`, `CollectionsViewModel`, `MyReviewsViewModel`, `InsightsProfileViewModel`, `AdminViewModel`) plus global providers (`ThemeModeNotifier`, `SyncManager`).
   * Manages asynchronous lifecycle states (`AsyncLoading`, `AsyncData`, `AsyncError`) cleanly using `AsyncValue.guard(...)`.
   * Coordinates cross-screen consistency by invalidating dependent providers after mutations (for instance, modifying a watchlist status automatically refreshes the Home *Up Next* strip and Profile *Analytics* counters).

3. **Data & Repository Layer (`data/models/` and `data/repositories/`):**
   * Seven domain repositories (`AuthRepository`, `MovieRepository`, `WatchlistRepository`, `ReviewRepository`, `CollectionRepository`, `ProfileRepository`, `AdminRepository`) isolate all data-source orchestration.
   * Decides transparently whether to serve remote API responses, fall back to cached SQLite rows when offline, write optimistic local updates, or enqueue pending mutations into `sync_queue`.
   * Maps raw JSON and SQLite `Map<String, dynamic>` payloads into strongly typed immutable Dart models (`MovieModel`, `WatchlistItemModel`, `ReviewModel`, `CollectionModel`, `UserModel`).

4. **Core Infrastructure Layer (`core/`):**
   * Houses cross-cutting services shared across all features: `DioClient` (automatic bearer token injection, timeouts, and structured `ApiException` error normalisation), `AppDatabase` (SQLite schema lifecycle and web FFI worker support), `SecureTokenStorage` (hardware-backed token storage with graceful platform fallback), `SyncManager` (connectivity-driven FIFO replay), `AppRouter` (GoRouter auth and admin route guards), and `AppTheme` (Material Design 3 dark/light tokens).

5. **Backend Service Layer (`backend/app/`):**
   * Controllers remain thin—validating incoming HTTP payloads, authorising resource ownership via Policies, delegating multi-table calculations to Services (`RatingAggregationService`, `UserStatsService`, `SyncService`), and returning uniform JSON envelopes via Laravel API Resources.

---

## 2.4 Project Directory and Folder Organisation

CineTrack organises its Flutter client using a **feature-first hybrid structure**: shared platform infrastructure resides in `core/`, shared domain entities and repositories reside in `data/`, and each functional screen groups its own `screens/` and `viewmodels/` inside `features/<feature_name>/`.

```text
CineTrack/
├── mobile/lib/
│   ├── main.dart                     # App bootstrap, SQLite Web FFI init, ProviderScope
│   ├── app.dart                      # Root MaterialApp.router, theme & sync binding
│   ├── core/
│   │   ├── config/api_config.dart    # Environment & platform-aware API base URL
│   │   ├── network/                  # DioClient + ConnectivityProvider
│   │   ├── providers/core_providers.dart  # Dependency injection root & ThemeModeNotifier
│   │   ├── routing/app_router.dart   # GoRouter routes, ShellRoute tabs, auth/admin guards
│   │   ├── storage/                  # AppDatabase, LocalCacheService, SecureTokenStorage
│   │   ├── sync/                     # SyncManager, SyncQueueDao
│   │   ├── theme/app_theme.dart      # Monochrome Cinema dark/light Material 3 theme
│   │   └── widgets/shared_widgets.dart    # Reusable custom UI components
│   ├── data/
│   │   ├── models/                   # 5 immutable domain models (User, Movie, Watchlist, Review, Collection)
│   │   └── repositories/             # 7 domain repositories (API + SQLite orchestration)
│   └── features/
│       ├── auth/                     # login_screen, register_screen, auth_viewmodel
│       ├── home/                     # home_screen, home_viewmodel
│       ├── catalog/                  # catalog_screen, catalog_viewmodel
│       ├── movie_detail/             # movie_detail_screen, movie_detail_viewmodel
│       ├── watchlist/                # watchlist_screen, watchlist_viewmodel
│       ├── collections/              # collections_screen, collections_viewmodel
│       ├── reviews/                  # my_reviews_screen, my_reviews_viewmodel
│       ├── insights_profile/         # insights_profile_screen, insights_profile_viewmodel
│       └── admin/                    # admin_screen, movie_editor_screen, admin_viewmodel
└── backend/app/
    ├── Http/Controllers/Api/V1/      # 11 versioned REST controllers (incl. Admin/)
    ├── Http/Middleware/              # EnsureUserIsAdmin RBAC middleware
    ├── Http/Resources/               # 6 API JSON resource transformers
    ├── Models/                       # 6 Eloquent ORM models with SoftDeletes
    ├── Policies/                     # 3 ownership authorization policies
    └── Services/                     # RatingAggregation, UserStats, SyncService
```

*Table 2.1: Explanation of Major Folders in the Flutter Mobile Application (`mobile/lib/`)*

| Directory | Architectural Layer | Key Responsibility |
| :--- | :--- | :--- |
| `core/config/` & `core/network/` | Core Infrastructure | Configures platform-aware API URLs (`10.0.2.2` for Android emulator, `127.0.0.1` for desktop/web, or `--dart-define=API_BASE_URL`), attaches Sanctum tokens via `DioClient`, and monitors network connectivity. |
| `core/storage/` & `core/sync/` | Persistence & Sync Engine | Manages the 10-table SQLite database, local cache read/write operations, encrypted token persistence, FIFO outbox queueing, and delta synchronisation. |
| `core/providers/` | Dependency Injection | Wires singleton infrastructure providers (`appDatabaseProvider`, `dioClientProvider`, `localCacheServiceProvider`, `syncQueueDaoProvider`) and global `themeModeProvider`. |
| `core/routing/` | Navigation | Centralises GoRouter paths, nested 5-tab `StatefulShellRoute`, unauthenticated redirects to `/login`, and role-based blocking of `/admin` for non-admin users. |
| `core/theme/` & `core/widgets/` | Design System & Shared UI | Defines Material 3 typography and colour tokens plus custom reusable widgets (`StarRatingInput`, `MoviePosterCard`, `CinemaAppBar`, `OfflineSyncBanner`, shimmers). |
| `data/models/` & `data/repositories/` | Model & Repository Layer | Defines immutable entity classes and encapsulates online-first / offline-fallback CRUD logic for every feature. |
| `features/<name>/screens/` | View Layer | Renders feature-specific screens purely from reactive Riverpod state and collects validated user input. |
| `features/<name>/viewmodels/` | ViewModel Layer | Exposes feature state via Riverpod `Notifier`/`AsyncNotifier` classes and orchestrates mutations and cross-provider invalidation. |

*Table 2.2: Explanation of Major Folders in the Laravel Backend (`backend/app/`)*

| Directory | Architectural Layer | Key Responsibility |
| :--- | :--- | :--- |
| `Http/Controllers/Api/V1/` | Controller Layer | Handles 35 versioned REST endpoints, validates incoming requests, invokes policies/services, and returns HTTP status codes (`200`, `201`, `403`, `409`, `422`). |
| `Http/Middleware/` | Security Gate | Enforces administrator privileges on `/api/v1/admin/*` routes (`EnsureUserIsAdmin`), returning HTTP `403 Forbidden` to standard members. |
| `Http/Resources/` | Presentation / Serialization | Transforms Eloquent models into consistent JSON structures, preventing accidental exposure of sensitive columns such as `password` hashes. |
| `Models/` | Domain / ORM Layer | Represents relational entities (`User`, `Genre`, `Movie`, `WatchlistItem`, `Review`, `MovieCollection`), relationships, type casts, and `SoftDeletes` for delta sync tombstones. |
| `Policies/` | Authorisation Layer | Guarantees users can only modify or delete their own watchlist items, reviews, and custom collections. |
| `Services/` | Business Logic Layer | Isolates reusable domain logic: live movie average rating aggregation, cross-database viewing statistics, and delta sync payload assembly. |

---

## 2.5 State Management Approach with Riverpod 3

### Justification for Selecting Riverpod 3
While Flutter provides built-in `setState` and community options such as `Provider` and `BLoC`, **Riverpod 3 (`flutter_riverpod: ^3.5.0`)** was selected for CineTrack for four technical reasons:

1. **Compile-Time Safety Without `BuildContext`:** Unlike `Provider`, Riverpod providers are declared globally and resolved through `WidgetRef`/`Ref`, eliminating runtime `ProviderNotFoundException` crashes and enabling repositories and ViewModels to depend on one another cleanly outside the widget tree.
2. **First-Class Asynchronous State (`AsyncValue`):** Every network and SQLite call in CineTrack is asynchronous. Riverpod's `AsyncNotifier` wraps data, loading, and error states inside a single `AsyncValue<T>` union, making `.when(data:, loading:, error:)` rendering concise and crash-proof.
3. **Built-In Dependency Injection and Lifecycle Disposal:** Core singletons (`AppDatabase`, `DioClient`, `SecureTokenStorage`) are wired declaratively with automatic `ref.onDispose(...)` cleanup and can be effortlessly overridden with in-memory fakes during widget and unit testing.
4. **Fine-Grained Cross-Feature Reactivity:** Calling `ref.invalidate(...)` on related ViewModels after a CRUD operation ensures dashboards and counters stay synchronised across all tabs without tight coupling or manual event buses.

### Selected Code Snippets: Dependency Injection and ViewModel Implementation

Listing 2.1 shows how `core_providers.dart` wires CineTrack's core services via Riverpod's dependency injection graph and persists the user's Dark/Light theme preference in SQLite using a `NotifierProvider`.

```dart
// mobile/lib/core/providers/core_providers.dart (Selected Excerpt)
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final secureTokenStorageProvider = Provider<SecureTokenStorage>((ref) {
  return SecureTokenStorage(fallbackDb: ref.watch(appDatabaseProvider));
});

final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient(ref.watch(secureTokenStorageProvider));
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    Future.microtask(_load);
    return ThemeMode.dark;
  }

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    await ref.read(appDatabaseProvider).setMeta(
          'theme_mode',
          next == ThemeMode.dark ? 'dark' : 'light',
        );
  }
}
```
*Listing 2.1: Core Service Dependency Injection and Persistent Theme State Using Riverpod 3 (`core_providers.dart`).*

Listing 2.2 illustrates a complete feature ViewModel (`WatchlistViewModel`). Notice that the ViewModel contains no Flutter UI imports, delegates persistence entirely to `WatchlistRepository`, updates the offline sync status indicator, and invalidates both `homeViewModelProvider` and `insightsProfileViewModelProvider` so dependent screens refresh automatically.

```dart
// mobile/lib/features/watchlist/viewmodels/watchlist_viewmodel.dart (Selected Excerpt)
class WatchlistViewModel extends AsyncNotifier<List<WatchlistItemModel>> {
  @override
  Future<List<WatchlistItemModel>> build() async {
    return ref.watch(watchlistRepositoryProvider).fetchWatchlist();
  }

  Future<void> updateStatus(
    WatchlistItemModel item, {
    required String status,
    String? priority,
    bool? isFavorite,
    String? personalNote,
  }) async {
    if (item.movie == null) return;
    await ref.read(watchlistRepositoryProvider).upsertWatchlistItem(
          movie: item.movie!,
          status: status,
          priority: priority ?? item.priority,
          isFavorite: isFavorite ?? item.isFavorite,
          personalNote: personalNote ?? item.personalNote,
          watchedAt: status == 'watched'
              ? (item.watchedAt ?? DateTime.now().toIso8601String().split('T').first)
              : null,
        );
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await refresh();
    ref.invalidate(homeViewModelProvider);
    ref.invalidate(insightsProfileViewModelProvider);
  }
}
```
*Listing 2.2: Unidirectional MVVM State Management and Cross-Feature Invalidation in `WatchlistViewModel`.*

---

## 2.6 Unidirectional Data Flow Walkthrough

To demonstrate how data flows reliably across every layer, Figure 2.2 traces the execution sequence when a user taps **"Mark Watched"** on a film inside `WatchlistScreen`.

```mermaid
sequenceDiagram
    actor User
    participant View as WatchlistScreen (View)
    participant VM as WatchlistViewModel (Riverpod)
    participant Repo as WatchlistRepository
    participant Local as SQLite (LocalCache + SyncQueue)
    participant API as Laravel API (/api/v1/watchlist)

    User->>View: Taps "Mark Watched"
    View->>VM: ref.read(watchlistViewModelProvider.notifier).updateStatus(item, status: 'watched')
    VM->>Repo: upsertWatchlistItem(movie, status: 'watched', watchedAt: today)
    alt Device Online
        Repo->>API: PUT /api/v1/watchlist/{id} (Bearer Token)
        API-->>Repo: 200 OK (Updated WatchlistItemResource)
        Repo->>Local: Upsert confirmed server row (sync_state = 'synced')
    else Device Offline / Network Timeout
        Repo->>Local: Optimistic local update (sync_state = 'pending_update')
        Repo->>Local: Enqueue FIFO operation in sync_queue
    end
    Repo-->>VM: Operation complete
    VM->>VM: refresh() + invalidate(homeViewModelProvider, insightsProfileViewModelProvider)
    VM-->>View: Emits updated AsyncData<List<WatchlistItemModel>>
    View-->>User: Moves film to "Watched" tab & updates counter badge
```

*Figure 2.2: Unidirectional Data Flow Sequence for Updating a Watchlist Record Across Online and Offline Modes.*

This unidirectional cycle ensures predictable state transitions:
1. **Intent flows downward:** Views dispatch high-level intents (`updateStatus`, `remove`, `submitReview`) to ViewModels rather than mutating lists directly.
2. **Persistence is abstracted:** Repositories hide the complexity of network reachability, token headers, and SQLite caching from both Views and ViewModels.
3. **Immutable state flows upward:** Riverpod notifies only listening widgets (`ref.watch`), preventing unnecessary full-tree rebuilds and guaranteeing UI consistency across all 5 bottom navigation tabs.

---

## 2.7 Summary

This chapter detailed CineTrack's decoupled MVVM + Repository architecture on the Flutter client and its layered MVC + Service/Policy architecture on the Laravel backend. By separating UI presentation, Riverpod 3 state management, repository orchestration, and core infrastructure into well-organised directories, CineTrack achieves high maintainability, predictable unidirectional data flow, and clean testability. Chapter 3 builds directly upon this foundation by examining the SQLite database schema, offline FIFO sync queue, and online/offline synchronisation engine in detail.
