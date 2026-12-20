# CineTrack — Movie & Entertainment Management Application
## Software Requirements Specification (SRS) & Project Planning Document

**Document Version:** 1.0  
**Project Category:** Entertainment and Lifestyle  
**Target Platform:** Mobile (Android & iOS via Flutter)  
**Architecture:** MVVM (Client) + RESTful MVC API (Backend)  
**Technology Stack:** Flutter & Dart | Riverpod | SQLite | Laravel PHP | Laravel Sanctum | MySQL  
**Status:** Draft — Pending Approval

> [!IMPORTANT]
> This document defines the complete functional, architectural, and project planning baseline for **CineTrack**. In accordance with project governance, **no application code has been written yet**. Implementation will commence only after your review and approval of this specification.

---

## 1. Project Introduction and Background

Digital entertainment consumption has expanded rapidly across theatrical releases, subscription video-on-demand (SVOD) platforms (such as Netflix, Prime Video, Disney+, and Apple TV+), and physical media. While viewers have unprecedented access to movies and shows, the experience of **discovering, tracking, organizing, and reflecting on watched content** has become increasingly fragmented. Each streaming platform maintains an isolated watchlist locked to its own catalog, offering little visibility into a user's broader viewing history or personal taste over time.

**CineTrack** is a cross-platform mobile application in the **Entertainment and Lifestyle** category designed to serve as a unified personal movie and entertainment management hub. Users can browse a curated movie catalog, maintain structured watchlists, log watched titles with dates and personal ratings, write and manage reviews, group titles into custom themed collections, and analyze their viewing habits through personal statistics.

From a software engineering perspective, CineTrack is engineered as a modern client–server mobile system combining a **Flutter** frontend structured under the **Model–View–ViewModel (MVVM)** pattern with **Riverpod** state management, a **SQLite** local persistence layer for offline resilience, and a **Laravel PHP** RESTful backend backed by **MySQL** and secured with **Laravel Sanctum**. This architecture ensures clean separation of concerns, high testability, and realistic scope alignment for a university coursework project.

---

## 2. Problem Statement

Modern movie enthusiasts and casual viewers face several recurring challenges:

1. **Fragmented Tracking Across Platforms:** Titles users want to watch are scattered across multiple streaming apps, notes apps, and browser bookmarks, making it difficult to keep a single authoritative watchlist.
2. **Loss of Viewing Context and Personal History:** Without a structured log, viewers frequently forget when they watched a film, what they thought of it, or which titles they want to revisit or recommend.
3. **Lack of Offline Accessibility:** Many existing entertainment trackers fail or become unusable without an active internet connection—precisely when users often check or update lists (e.g., while commuting, traveling, or exiting a cinema).
4. **Limited Personal Organization & Insights:** Generic watchlists rarely support custom user-defined collections (e.g., *"90s Sci-Fi Essentials"*, *"Weekend Watch Party"*) alongside clear, personal analytics such as favorite genres and total hours watched.
5. **Uncontrolled Community Content:** Lightweight tracking tools often lack basic catalog curation and review moderation controls needed to keep metadata accurate and user-generated reviews appropriate.

CineTrack directly addresses these problems by providing an offline-capable, well-structured mobile companion backed by a secure relational API and role-based catalog administration.

---

## 3. Aim and Objectives

### 3.1 Project Aim
To design, develop, and evaluate **CineTrack**, a secure, offline-resilient, cross-platform mobile application for personal movie tracking, curation, reviewing, and viewing analytics, implemented using Flutter (MVVM + Riverpod + SQLite) and Laravel (Sanctum + MySQL).

### 3.2 Specific Objectives (SMART)
1. **System Architecture & Modeling:** Design a normalized relational MySQL schema and a clean MVVM + Repository client architecture with Riverpod state management before coding begins.
2. **Secure RESTful Backend:** Implement a Laravel PHP REST API with Laravel Sanctum token-based authentication and role-based access control (Standard User vs. Administrator) supporting full CRUD operations across all core entities.
3. **Cross-Platform Mobile Interface:** Build a responsive, intuitive Flutter mobile application featuring **eight independent functional screens** (excluding Login and Registration) adhering to Material 3 design principles.
4. **Offline-First Persistence & Synchronization:** Implement a local SQLite database and an automated mutation sync queue so users can browse cached movies and record watchlist, collection, and review changes offline with automatic synchronization upon reconnection.
5. **Personal Insights & Organization:** Provide structured watch status tracking, star ratings, written reviews, custom themed collections, and personal viewing statistics derived from user activity.
6. **Verification & Quality Assurance:** Validate system reliability, API security, offline sync behavior, and usability through structured unit, API, integration, and user acceptance testing within a 12-week schedule.

---

## 4. Target Users and User Roles

### 4.1 Target User Profiles
- **Casual Viewers (Ages 18–45):** Individuals who watch movies weekly across cinemas and streaming services and want a simple, fast way to remember what to watch next.
- **Cinephiles & Film Students:** Enthusiasts who maintain detailed watch logs, rate and review films critically, and organize movies by director, theme, or decade.
- **Content Administrators:** Curators responsible for keeping the movie catalog accurate, categorized by genre, and free from abusive or spam user reviews.

### 4.2 User Roles & Access Permissions Matrix

| Capability | Guest (Unauthenticated) | Standard User (`user`) | Administrator (`admin`) |
| :--- | :---: | :---: | :---: |
| Register & Log In | Yes | Yes | Yes |
| Browse, Search & Filter Movie Catalog | No (Auth required) | Yes | Yes |
| Manage Personal Watchlist & Watch Status | No | Yes (Own data) | Yes (Own data) |
| Create, Edit & Delete Ratings & Reviews | No | Yes (Own reviews) | Yes (Own + Delete any for moderation) |
| Create & Manage Custom Collections | No | Yes (Own lists) | Yes (Own lists) |
| View Personal Viewing Insights & Edit Profile | No | Yes | Yes |
| Offline Caching & Auto-Sync | No | Yes | Yes |
| Create, Edit & Delete Master Movie Catalog & Genres | No | No | Yes |
| Moderate / Remove Inappropriate User Reviews | No | No | Yes |

> [!NOTE]
> Requiring authentication for core app usage keeps token management, personalized data caching, and SQLite user scoping clean and secure for a coursework deployment.

---

## 5. Functional Requirements

### 5.1 Authentication & User Management
- **FR-01:** Users shall register a new account using a unique email address, display name, and password meeting minimum complexity rules (minimum 8 characters).
- **FR-02:** Registered users shall authenticate using email and password and receive a Laravel Sanctum personal access token stored securely on the device.
- **FR-03:** Authenticated users shall log out, revoking their current Sanctum token on the backend and clearing sensitive session credentials locally.
- **FR-04:** Authenticated users shall view and update their profile information (display name, bio, preferred genres).

### 5.2 Movie Catalog Discovery & Search
- **FR-05:** Users shall browse a paginated catalog of movies displaying title, poster image, release year, genres, runtime, and average rating.
- **FR-06:** Users shall search movies by title, director, or cast keywords with debounced input.
- **FR-07:** Users shall filter movies by genre, release year range, and minimum average rating, and sort results by popularity/rating, release date, or alphabetical order.
- **FR-08:** Users shall view full movie details including synopsis, director, primary cast, runtime, release date, genres, aggregate user rating, and community reviews.

### 5.3 Watchlist & Watch History Management
- **FR-09:** Users shall add any movie to their personal list with a status of **Want to Watch**, **Watching**, or **Watched**.
- **FR-10:** Users shall update a tracked movie's watch status, priority level (Low/Medium/High), favorite flag, personal note, and watched date.
- **FR-11:** Users shall remove a movie from their watchlist or watch history.
- **FR-12:** Users shall view their tracked movies segmented by status (`Want to Watch`, `Watched`, `Favorites`).

### 5.4 Ratings & Reviews
- **FR-13:** Users shall submit one rating (1 to 5 stars, supporting half-star or integer increments—standardized to 1–5 integer stars for simplicity and clear validation) and an optional text review per movie.
- **FR-14:** Users shall view all community reviews for a movie alongside their own review highlighted at the top.
- **FR-15:** Users shall edit or delete their own previously submitted ratings and reviews.
- **FR-16:** Users shall view a consolidated list of all reviews they have authored, filterable by star rating.

### 5.5 Custom Collections (Curated Lists)
- **FR-17:** Users shall create custom movie collections with a title and optional description (e.g., *"Oscar Winners"*, *"Comfort Movies"*).
- **FR-18:** Users shall rename, edit descriptions of, or delete their custom collections.
- **FR-19:** Users shall add movies to and remove movies from any of their custom collections.

### 5.6 Viewing Insights & Analytics
- **FR-20:** The system shall compute and display personal statistics for the authenticated user: total movies watched, total watch time (in hours/minutes), average rating given, watchlist count, top watched genres distribution, and monthly watch count trend.

### 5.7 Offline Access & Synchronization
- **FR-21:** The system shall cache browsed movies, genres, user watchlist items, custom collections, and user reviews in local SQLite storage for offline reading.
- **FR-22:** Users shall perform watchlist updates, collection changes, and review creations/edits/deletions while offline; changes shall be persisted locally and queued for synchronization.
- **FR-23:** Upon restoration of internet connectivity (or manual sync trigger), the system shall automatically synchronize queued local mutations with the Laravel backend and refresh local cached data.

### 5.8 Administration & Moderation
- **FR-24:** Admin users shall create, edit, and delete movie entries and genre assignments in the master catalog.
- **FR-25:** Admin users shall view recent user reviews across the platform and delete reviews that violate content guidelines.

---

## 6. Non-Functional Requirements

| ID | Category | Requirement Specification | Target Metric / Verification |
| :--- | :--- | :--- | :--- |
| **NFR-01** | **Performance** | Mobile screens shall render smoothly with responsive interactions and paginated API responses. | UI frame rate >= 60 fps; standard API responses < 500 ms on local/staging network; local SQLite reads < 50 ms. |
| **NFR-02** | **Security** | All API endpoints (except login/register) shall enforce Laravel Sanctum Bearer token authentication and Laravel Policy authorization. Passwords shall be hashed via Bcrypt/Argon2; tokens stored via `flutter_secure_storage`. | Zero unauthenticated access to protected routes; OWASP-compliant input validation & parameterized queries (Eloquent/SQLite bindings). |
| **NFR-03** | **Offline Reliability** | The app shall never crash or lose user-entered edits when network connectivity drops mid-session. | 100% of offline mutations retained in SQLite `sync_queue` across app restarts until acknowledged by server. |
| **NFR-04** | **Usability** | The interface shall follow Material 3 guidelines with clear visual hierarchy, loading skeletons, empty states, error feedback, and offline status banners. | Core tasks (add to watchlist, submit review) completable in <= 3 taps; positive SUS score in coursework UAT. |
| **NFR-05** | **Maintainability** | Client code shall strictly adhere to MVVM with Riverpod providers and Repository abstraction; backend shall follow Laravel REST conventions (Controllers, FormRequests, API Resources, Services). | Clear folder modularity; business logic decoupled from Flutter widget trees; >= 70% coverage on core ViewModel/API tests. |
| **NFR-06** | **Portability** | A single Flutter/Dart codebase shall build and run consistently across Android and iOS devices of varying screen sizes. | Verified on Android Emulator (API 33+) and iOS Simulator without layout overflow errors. |
| **NFR-07** | **Scalability & Data Integrity** | MySQL tables shall enforce foreign-key constraints, unique composite indexes (e.g., one review per user per movie), and paginated queries (`limit`/`page`). | Zero orphaned relational records; consistent pagination on lists > 20 items. |

---

## 7. Application Features

Every feature below is deliberately scoped to be **100% implementable using Flutter, Dart, Riverpod, SQLite, Laravel, Sanctum, and MySQL** without fragile third-party paid dependencies:

1. **Secure Onboarding & Role-Based Session Management:** Registration, login, secure token persistence, automatic session restoration on app launch, and role-aware UI navigation (`user` vs. `admin`).
2. **Curated Movie Discovery Hub:** Home showcase featuring top-rated titles, newly added movies, genre filter chips, and an *"Up Next"* shortcut into the user's watchlist.
3. **Advanced Search & Multi-Facet Filtering:** Live debounced keyword search combined with genre, release year, rating threshold, and sort controls (online API query with automatic fallback to local SQLite search when offline).
4. **Rich Movie Detail Hub:** Complete film metadata, cached poster imagery, aggregate rating summary, instant one-tap watchlist/favorite toggles, quick *"Add to Collection"* bottom sheet, and community reviews feed.
5. **Structured Watchlist & Watch Log:** Organize movies across `Want to Watch`, `Watched`, and `Favorites`, including watch dates, priority tags, and personal viewing notes.
6. **Star Ratings & Written Reviews:** Rate movies (1–5 stars), publish personal reviews, edit or delete past reviews, and automatically recalculate movie aggregate ratings on the Laravel backend.
7. **Custom Movie Collections:** Build personal themed playlists/lists (e.g., *"Must-Watch Thrillers"*), reorder or add/remove titles, and view collection summaries.
8. **Personal Viewing Analytics Dashboard:** Visual summary of viewing habits (movies watched, total runtime watched, average rating, genre breakdown bar/donut chart, and monthly watch history) calculated cleanly from user watch logs.
9. **Offline-First Resilience & Sync Center:** Seamless offline browsing of cached data, offline mutation queueing, visible sync badges (`Synced` / `Pending Sync`), connectivity indicator banner, and manual *"Sync Now"* action.
10. **Admin Catalog & Moderation Suite:** Role-restricted management screens allowing administrators to add/update/delete movies, manage genres, and remove inappropriate reviews.

---

## 8. Application Screens (Minimum 6 Independent Functional Screens)

Excluding the **Login Screen** and **Registration Screen** (2 authentication entry screens), CineTrack comprises **8 independent functional screens**, exceeding the coursework minimum of 6 screens while maintaining a clean, non-bloated navigation structure.

```mermaid
flowchart TD
    Auth["Auth Flow: Login & Register (Excluded from 6-screen minimum)"] --> MainNav["Bottom Navigation Shell"]

    MainNav --> S1["1. Home / Discovery Dashboard"]
    MainNav --> S2["2. Explore & Search Catalog"]
    MainNav --> S4["4. My Watchlist & Watch Log"]
    MainNav --> S5["5. Custom Collections"]
    MainNav --> S7["7. Viewing Insights & Profile"]

    S1 --> S3["3. Movie Detail Screen"]
    S2 --> S3
    S4 --> S3
    S5 --> S3
    S7 --> S6["6. My Reviews & Ratings"]
    S7 --> S8["8. Admin Catalog & Moderation (Admin Role Only)"]
```

### Detailed Screen Breakdown

| # | Screen Name | Purpose & Key Functional Elements | Primary Entities & State |
| :-: | :--- | :--- | :--- |
| **1** | **Home / Discovery Dashboard** | Entry screen after login. Displays personalized greeting, offline/sync status banner, quick *"Up Next"* watchlist carousel, *"Top Rated"* and *"Recently Added"* movie horizontal lists, and quick genre filter pills. | `Movies`, `Genres`, `Watchlist` (Riverpod `AsyncNotifier`) |
| **2** | **Explore & Search Catalog** | Full paginated movie directory with debounced search bar, filter bottom sheet (genre, year, minimum rating), sort dropdown, and pull-to-refresh. Automatically falls back to cached SQLite query when offline. | `Movies`, `Genres`, `CatalogFilterState` |
| **3** | **Movie Detail Screen** | Comprehensive view of a single film: poster/backdrop, metadata (year, runtime, director, cast, genres, synopsis), aggregate rating badge, primary action bar (`Watchlist Status`, `Favorite`, `Add to Collection`), and community reviews list with a `Write/Edit Review` modal. | `MovieDetail`, `WatchlistItem`, `Reviews`, `Collections` |
| **4** | **My Watchlist & Watch Log** | Segmented tab view (`Want to Watch`, `Watched`, `Favorites`). Displays priority badges, watch dates, quick status-change controls, personal notes editor, and swipe-to-remove actions with pending-sync badges when offline. | `WatchlistItem` (Full CRUD + Offline Queue) |
| **5** | **Custom Collections Screen** | Lists all user-created themed movie lists with cover mosaic/count. Includes FAB to create a new collection, rename/delete menus, and a dedicated collection detail view to inspect, add, or remove movies inside each collection. | `Collection`, `CollectionMovie` (Full CRUD + Offline Queue) |
| **6** | **My Reviews & Ratings Screen** | Centralized management hub for every review authored by the user. Supports filtering by star rating (1–5), viewing pending-sync status, inline editing of rating/comment, and deletion with confirmation dialog. | `Review` (Full CRUD + Offline Queue) |
| **7** | **Viewing Insights & Profile Screen** | Personal entertainment analytics (total films watched, total hours, average score, genre breakdown chart, monthly trend) paired with user profile editor, light/dark theme toggle, sync status panel with manual *"Sync Now"*, and Logout. | `UserProfile`, `UserStats`, `SyncStatus` |
| **8** | **Admin Catalog & Moderation Screen** | Accessible only when `user.role == 'admin'`. Provides two tabs: (a) **Catalog Manager** to add, edit, or delete movies and assign genres; (b) **Review Moderation** to inspect recent community reviews and remove policy-violating content. | `Movies`, `Genres`, `AllReviews` (Admin CRUD) |

---

## 9. CRUD Functionality

CineTrack implements complete **Create, Read, Update, and Delete (CRUD)** operations end-to-end across the Flutter client, local SQLite cache, Laravel REST API, and MySQL database.

### 9.1 Entity CRUD Matrix

| Domain Entity | Create | Read | Update | Delete | Actor |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Movies** | Add new movie with metadata & genres | Browse paginated catalog, search, filter, view details | Edit movie details, poster URL, genres | Delete movie from catalog (cascades cleanly) | **Admin** (C/U/D), **All** (R) |
| **Watchlist / Watch Log** | Add movie to watchlist (`want_to_watch` / `watched`) | View segmented watchlist, history, and favorites | Change status, priority, watch date, favorite flag, note | Remove movie from watchlist/history | **Standard User / Admin** (Own) |
| **Ratings & Reviews** | Submit star rating (1–5) & text review for a movie | View movie reviews & personal reviews history | Edit own star rating or review text | Delete own review (User) or any review (Admin) | **User** (Own), **Admin** (Delete any) |
| **Custom Collections** | Create themed collection & add movies to it | View all collections & movies inside each collection | Rename collection, edit description | Delete collection or remove a movie from it | **Standard User / Admin** (Own) |
| **User Profile** | Register new user account | View profile & personal viewing statistics | Update display name, bio, preferred genres | *(Account deactivation optional; logout revokes token)* | **Standard User / Admin** |

### 9.2 RESTful API Endpoint Overview (Laravel Backend)

| Resource | Method & Endpoint | Purpose | Auth / Role |
| :--- | :--- | :--- | :--- |
| **Auth** | `POST /api/v1/auth/register`, `POST /api/v1/auth/login`, `POST /api/v1/auth/logout` | Registration, Sanctum token issuance, token revocation | Public / Authenticated |
| **Profile & Stats** | `GET /api/v1/profile`, `PUT /api/v1/profile`, `GET /api/v1/profile/stats` | Read/update profile and fetch viewing insights | Authenticated |
| **Movies & Genres** | `GET /api/v1/movies`, `GET /api/v1/movies/{id}`, `GET /api/v1/genres` | Paginated browse, search, filter, and detail retrieval | Authenticated |
| **Admin Movies** | `POST /api/v1/admin/movies`, `PUT /api/v1/admin/movies/{id}`, `DELETE /api/v1/admin/movies/{id}` | Master movie catalog management | Admin Only |
| **Watchlist** | `GET /api/v1/watchlist`, `POST /api/v1/watchlist`, `PUT /api/v1/watchlist/{id}`, `DELETE /api/v1/watchlist/{id}` | Full CRUD on personal watchlist & watch log | Authenticated (Owner) |
| **Reviews** | `GET /api/v1/movies/{id}/reviews`, `GET /api/v1/my-reviews`, `POST /api/v1/movies/{id}/reviews`, `PUT /api/v1/reviews/{id}`, `DELETE /api/v1/reviews/{id}` | Full CRUD on ratings & reviews; Admin moderation delete | Authenticated (Owner / Admin) |
| **Collections** | `GET /api/v1/collections`, `POST /api/v1/collections`, `PUT /api/v1/collections/{id}`, `DELETE /api/v1/collections/{id}`, `POST /api/v1/collections/{id}/movies`, `DELETE /api/v1/collections/{id}/movies/{movieId}` | Full CRUD on custom lists & list memberships | Authenticated (Owner) |
| **Sync** | `GET /api/v1/sync/pull?since={timestamp}` | Delta fetch of updated catalog & user data since last sync | Authenticated |

---

## 10. Offline Functionality

Offline resilience is a core architectural pillar of CineTrack, implemented through a **local SQLite database (`sqflite`)** coupled with a **Repository-managed synchronization engine**.

### 10.1 Local SQLite Storage Strategy
The SQLite schema mirrors the core relational subset of MySQL for the signed-in user:
- **Cached Read Tables:** `movies_cache`, `genres_cache`, `movie_genres_cache`, `user_profile_cache` (read-only offline mirrors refreshed whenever online).
- **Offline-Writable Tables:** `watchlist_local`, `reviews_local`, `collections_local`, `collection_movies_local` — each augmented with metadata columns: `local_id`, `server_id`, `sync_status` (`synced`, `pending_create`, `pending_update`, `pending_delete`), and `updated_at`.
- **Mutation Outbox Table (`sync_queue`):** Stores serialized pending API actions (`id`, `entity_type`, `local_entity_id`, `operation`, `payload_json`, `created_at`, `retry_count`) in strict FIFO order.

### 10.2 Offline Capabilities vs. Online-Only Capabilities
- **Fully Functional Offline:**
  - Browse, search, and filter previously cached movies and view movie details.
  - Add/update/remove movies in Watchlist & Watch Log (status, priority, watch date, notes, favorites).
  - Create, edit, and delete personal Ratings & Reviews.
  - Create, rename, and delete Custom Collections and add/remove cached movies.
  - View Personal Viewing Insights computed directly from local SQLite watch log data.
- **Requires Active Connectivity:**
  - Initial user registration and login (Sanctum token issuance).
  - Fetching brand-new uncached catalog pages or uncached poster images.
  - Admin master catalog edits and review moderation (restricted to online mode to guarantee catalog authority).

### 10.3 Synchronization & Conflict Resolution Flow

```mermaid
sequenceDiagram
    participant UI as Flutter View (MVVM)
    participant VM as Riverpod ViewModel
    participant Repo as Repository Layer
    participant DB as Local SQLite DB
    participant Sync as Sync Manager
    participant API as Laravel Sanctum API

    UI->>VM: User updates Watchlist / Review
    VM->>Repo: saveMutation(entity)
    Repo->>DB: Upsert local row (sync_status = pending)
    Repo->>DB: Insert job into sync_queue
    Repo-->>VM: Return optimistic local state immediately
    VM-->>UI: Update UI instantly with Pending Sync badge

    Note over Sync: Triggered immediately if online,<br/>on Connectivity restored, or manual Sync Now

    Sync->>DB: Read pending jobs (FIFO)
    loop For each queued job
        Sync->>API: Send POST / PUT / DELETE with Bearer Token
        alt 2xx Success
            API-->>Sync: Return authoritative server record + updated_at
            Sync->>DB: Update server_id, mark sync_status = synced, remove job
        else 409 Conflict (Stale timestamp)
            API-->>Sync: Return latest server record
            Sync->>DB: Apply Last-Write-Wins (compare UTC updated_at)
        else Network / 5xx Error
            Sync->>DB: Increment retry_count & pause queue until next trigger
        end
    end
    Sync->>API: GET /api/v1/sync/pull?since=last_sync_at
    API-->>Sync: Return delta updates
    Sync->>DB: Merge updates into local SQLite cache
    Sync-->>VM: Invalidate Riverpod providers to refresh UI
```

### 10.4 Conflict Resolution Policy
To keep offline synchronization predictable and verifiable for a university project, CineTrack adopts a **Last-Write-Wins (LWW) strategy based on UTC `updated_at` timestamps**:
- **Catalog Data (`movies`, `genres`):** Server-authoritative (server always wins).
- **User-Owned Data (`watchlist`, `reviews`, `collections`):** The backend compares client `updated_at` against server `updated_at`; the newer timestamp prevails, and the server's final state is written back to SQLite so client and server converge reliably.
- **UI Transparency:** A persistent subtle banner notifies the user when offline, unsynced cards display a small *"Pending Sync"* icon, and the Profile screen displays the timestamp of the last successful sync alongside a manual *"Sync Now"* button.

---

## 11. System Scope and Limitations

### 11.1 In-Scope
- Cross-platform mobile app (Android & iOS) built with Flutter & Dart using strict MVVM and Riverpod.
- Custom Laravel PHP REST API with Sanctum authentication, Eloquent ORM, FormRequest validation, API Resources, and MySQL database.
- Curated initial movie dataset (50–100+ well-structured sample movies across 10+ genres via Laravel Database Seeders) so the app is immediately rich and testable without relying on paid APIs.
- Eight independent functional screens (plus Login and Registration), full CRUD operations, role-based Admin catalog/moderation tools, personal viewing insights, and SQLite offline storage with automatic synchronization.

### 11.2 Out-of-Scope (Deliberate Coursework Boundaries)
- **Video Streaming or Media Hosting:** CineTrack is a tracking and management application, not a video streaming platform (no DRM, HLS video playback, or copyrighted video hosting).
- **Payments, Subscriptions, or Ticket Booking:** No payment gateways or cinema booking integrations.
- **Real-Time Social Networking:** No real-time chat, follower graphs, or push notification servers (Firebase/WebSockets).
- **Machine Learning Recommendations:** Personalized discovery relies on transparent rule-based filtering (user's top genres and high ratings) rather than an ML pipeline.
- **Multi-Language Localization (i18n):** The application will be delivered in English for the coursework release.

### 11.3 Known Limitations
- **Image Caching Offline:** Poster images cached via local disk cache (`cached_network_image`) are available offline only for previously viewed movies; unvisited movies display a clean placeholder graphic offline.
- **Single-User Device Assumption:** Logging out clears user-specific SQLite tables (`watchlist_local`, `reviews_local`, `collections_local`, `sync_queue`) to prevent data leakage between different accounts on the same device.
- **Conflict Granularity:** Last-Write-Wins resolves record-level conflicts rather than field-level CRDT merging, which is sufficient for single-user multi-session usage.

---

## 12. Technology Justification

### 12.1 Architecture Overview

```mermaid
flowchart LR
    subgraph Client["Flutter Mobile Client (MVVM)"]
        V["Views (Flutter Widgets / Material 3)"]
        VM["ViewModels (Riverpod Notifier / AsyncNotifier)"]
        R["Repositories (Single Source of Truth)"]
        Local["Local Data Source (SQLite / sqflite)"]
        Remote["Remote Data Source (Dio HTTP + Sanctum Token)"]
        V <--> VM
        VM <--> R
        R <--> Local
        R <--> Remote
    end

    subgraph Backend["Laravel PHP Backend (RESTful MVC)"]
        MW["Sanctum Auth & Role Middleware"]
        Ctrl["API Controllers + FormRequests"]
        Svc["Business Logic / Policies / Resources"]
        ORM["Eloquent ORM"]
        DB[("MySQL Database")]
        MW --> Ctrl --> Svc --> ORM <--> DB
    end

    Remote <== "HTTPS JSON (Bearer Token)" ==> MW
```

### 12.2 Stack-by-Stack Justification

| Technology | Role in CineTrack | Justification & Why Selected Over Alternatives |
| :--- | :--- | :--- |
| **Flutter & Dart** | Cross-platform mobile frontend | Compiles to native ARM code from a single codebase for both Android and iOS, offering 60 fps rendering, rich Material 3 widgets, null safety, and fast iteration via Hot Reload. More predictable UI consistency than React Native and half the development effort of separate Kotlin/Swift apps. |
| **MVVM Architecture** | Client software architecture | Decouples presentation (`View`), UI state & commands (`ViewModel`), and data orchestration (`Model / Repository`). Makes offline/online repository switching invisible to the UI and enables isolated unit testing of ViewModels without spinning up widgets. |
| **Riverpod** | State management & dependency injection | Compile-time safe, context-independent, and testable reactive state management. Naturally implements MVVM ViewModels via `Notifier` / `AsyncNotifier` and handles async loading/error/data states cleanly—avoiding `BuildContext` fragility in `Provider` and excessive event/state boilerplate in `BLoC`. |
| **SQLite (`sqflite`)** | Local offline relational database | Mirrors the relational structure of the MySQL backend (movies, genres, watchlist, collections, reviews) with full SQL support for offline search, filtering, joins, and ACID transactions for the sync queue—superior to key-value stores like `SharedPreferences` or unstructured boxes like `Hive` for relational queries. |
| **Laravel PHP** | Backend REST API framework | Industry-proven MVC framework with built-in Eloquent ORM, database migrations, seeders, FormRequest validation, Authorization Policies, and API Resources. Dramatically reduces backend boilerplate while enforcing clean, secure engineering practices. |
| **Laravel Sanctum** | API authentication & authorization | Lightweight, official Laravel token authentication purpose-built for mobile apps and SPAs. Supports personal access tokens, token revocation on logout, and role/ability checks without the heavy OAuth2 server complexity of Laravel Passport. |
| **MySQL** | Primary relational database | Robust ACID-compliant RDBMS ideal for structured entertainment data with clear relational constraints (many-to-many `movie_genre` and `collection_movie` pivot tables, unique `(user_id, movie_id)` constraints on reviews/watchlist). Universally supported across local dev environments and standard hosting. |

---

## 13. Use Case Descriptions

### 13.1 Use Case Summary

```mermaid
flowchart LR
    U["Standard User"]
    A["Administrator"]

    UC1["UC-01: Register & Authenticate"]
    UC2["UC-02: Browse, Search & Filter Catalog"]
    UC3["UC-03: Manage Watchlist & Watch Log"]
    UC4["UC-04: Manage Ratings & Reviews"]
    UC5["UC-05: Manage Custom Collections"]
    UC6["UC-06: Offline Tracking & Auto-Sync"]
    UC7["UC-07: View Insights & Edit Profile"]
    UC8["UC-08: Manage Catalog & Moderate Reviews"]

    U --> UC1
    U --> UC2
    U --> UC3
    U --> UC4
    U --> UC5
    U --> UC6
    U --> UC7

    A --> UC1
    A --> UC2
    A --> UC8
```

### 13.2 Detailed Use Case Specifications

#### UC-01: Register and Authenticate User
- **Primary Actor:** Guest / Standard User / Administrator
- **Preconditions:** User has installed CineTrack and has an active internet connection.
- **Main Success Scenario:**
  1. User opens CineTrack and selects **Register** (or **Login**).
  2. User enters name, email, and password (or credentials for Login) and submits.
  3. Flutter ViewModel validates form inputs locally and sends a POST request to Laravel (`/api/v1/auth/register` or `/login`).
  4. Laravel validates credentials, creates/retrieves the user record in MySQL, and issues a Sanctum Bearer token plus user role metadata.
  5. Client stores the token in `flutter_secure_storage`, initializes the local SQLite database for the user, and navigates to the **Home / Discovery Dashboard**.
- **Alternative / Exception Flows:**
  - *3a. Validation Error:* Client displays inline field errors without making a network call.
  - *4a. Invalid Credentials / Duplicate Email:* Laravel returns HTTP 401/422; UI shows a clear contextual error message.
- **Postconditions:** User is authenticated with an active Sanctum session.

#### UC-02: Browse, Search, and Filter Movie Catalog
- **Primary Actor:** Standard User / Administrator
- **Preconditions:** User is authenticated.
- **Main Success Scenario:**
  1. User navigates to **Explore & Search Catalog**.
  2. App loads paginated movies via the Repository (fetching from Laravel API when online and updating SQLite cache).
  3. User enters a search term (e.g., *"Inception"*) or applies filters (Genre: *Sci-Fi*, Rating >= 4.0, Sort: *Highest Rated*).
  4. ViewModel debounces input and requests filtered results.
  5. Matching movies render in a responsive grid/list; tapping any movie opens the **Movie Detail Screen**.
- **Alternative / Exception Flows:**
  - *2a. Device is Offline:* Repository detects offline state, queries SQLite `movies_cache` with matching SQL `WHERE` / `ORDER BY` clauses, and displays an offline indicator banner.
  - *5a. No Matches:* Screen renders a clear empty state with a *"Reset Filters"* button.
- **Postconditions:** Catalog results are displayed and cached locally.

#### UC-03: Manage Personal Watchlist and Watch Log
- **Primary Actor:** Standard User
- **Preconditions:** User is viewing a movie on the **Movie Detail Screen** or **My Watchlist & Watch Log Screen**.
- **Main Success Scenario:**
  1. User taps **Add to Watchlist** and chooses status (`Want to Watch`, `Watching`, or `Watched`), optional priority, and personal note.
  2. Repository saves the record to SQLite immediately and queues/dispatches a `POST /api/v1/watchlist` request.
  3. Later, user opens **My Watchlist & Watch Log**, switches to `Want to Watch`, and marks a movie as **Watched** (recording the watch date).
  4. Repository updates SQLite and sends `PUT /api/v1/watchlist/{id}`.
  5. User may optionally swipe or tap delete to remove an item (`DELETE /api/v1/watchlist/{id}`).
- **Alternative / Exception Flows:**
  - *2a/4a. Offline Mode:* Mutation is stored in SQLite with `sync_status = pending` and added to `sync_queue` (see UC-06).
- **Postconditions:** Watchlist state and personal viewing statistics reflect the updated tracking status.

#### UC-04: Create, Edit, and Delete Movie Ratings & Reviews
- **Primary Actor:** Standard User
- **Preconditions:** User is authenticated and viewing **Movie Detail** or **My Reviews & Ratings**.
- **Main Success Scenario:**
  1. On **Movie Detail**, user taps **Write Review**, selects a 1–5 star rating, enters review text, and submits.
  2. Repository persists locally and posts to `POST /api/v1/movies/{id}/reviews`.
  3. Laravel validates uniqueness (one review per user per movie), saves to MySQL, recalculates the movie's average rating, and returns the updated review.
  4. User navigates to **My Reviews & Ratings**, edits an existing review (`PUT /api/v1/reviews/{id}`), or deletes it (`DELETE /api/v1/reviews/{id}`) after confirming a dialog.
- **Alternative / Exception Flows:**
  - *1a. User already reviewed this movie:* Button dynamically displays **Edit Your Review** instead of creating a duplicate.
  - *2a. Offline Mode:* Review is saved locally with a *"Pending Sync"* badge and synchronized when online.
- **Postconditions:** User review and movie average rating are updated accurately.

#### UC-05: Create and Manage Custom Movie Collections
- **Primary Actor:** Standard User
- **Preconditions:** User is authenticated.
- **Main Success Scenario:**
  1. User opens **Custom Collections** and taps **New Collection**.
  2. User inputs title (e.g., *"Mind-Bending Thrillers"*) and description, then saves (`POST /api/v1/collections`).
  3. From a **Movie Detail** screen (or inside the collection), user taps **Add to Collection** and selects one or more collections (`POST /api/v1/collections/{id}/movies`).
  4. User opens a collection to browse its movies, rename the collection (`PUT`), remove a movie (`DELETE`), or delete the entire collection (`DELETE`).
- **Alternative / Exception Flows:**
  - *3a. Movie already in collection:* Checkbox appears pre-selected to prevent duplicates.
- **Postconditions:** Custom collections and movie memberships are persisted in SQLite and MySQL.

#### UC-06: Offline Tracking and Automatic Synchronization
- **Primary Actor:** Standard User
- **Preconditions:** User is authenticated and has previously loaded cached data while online; device loses internet connectivity.
- **Main Success Scenario:**
  1. App detects connectivity loss and displays a non-intrusive *"Offline Mode"* banner.
  2. User browses cached movies, updates watchlist statuses, edits a collection, and drafts a movie review.
  3. Each write operation commits to SQLite and appends a job to `sync_queue`, marking affected records as `pending`.
  4. Device regains internet connectivity; the **Sync Manager** wakes automatically.
  5. Sync Manager processes `sync_queue` sequentially against the Laravel API, reconciles server IDs and timestamps, clears completed jobs, and pulls delta changes.
  6. UI refreshes automatically and removes *"Pending Sync"* badges.
- **Alternative / Exception Flows:**
  - *5a. Token Expired (HTTP 401):* Sync pauses gracefully without discarding local data and prompts re-authentication.
  - *5b. Transient Network Error:* Sync pauses, increments retry counter, and retries upon next connectivity event or manual *"Sync Now"* tap.
- **Postconditions:** Local SQLite state and remote MySQL database are fully consistent with zero data loss.

#### UC-07: View Personal Insights and Manage Profile
- **Primary Actor:** Standard User
- **Preconditions:** User is authenticated and has logged watched movies and ratings.
- **Main Success Scenario:**
  1. User opens **Viewing Insights & Profile**.
  2. ViewModel loads aggregated statistics (movies watched, total watch hours, average rating, top genres chart, monthly watch counts) from API or local SQLite fallback.
  3. User taps **Edit Profile**, updates their display name or favorite genres, and saves (`PUT /api/v1/profile`).
  4. User toggles dark/light mode or taps **Sync Now** to inspect sync status.
- **Alternative / Exception Flows:**
  - *2a. New User (Zero Watched Movies):* Analytics charts show clean empty-state prompts encouraging the user to log their first film.
- **Postconditions:** Profile changes are saved and accurate viewing metrics are presented.

#### UC-08: Admin Manage Movie Catalog and Moderate Reviews
- **Primary Actor:** Administrator (`role = admin`)
- **Preconditions:** User is authenticated with an Admin account and has an active internet connection.
- **Main Success Scenario:**
  1. Admin navigates to the **Admin Catalog & Moderation Screen** (hidden from standard users).
  2. In the **Catalog** tab, Admin taps **Add Movie**, enters title, synopsis, release year, runtime, director, cast, poster URL, and genres, and submits (`POST /api/v1/admin/movies`).
  3. Admin can edit an existing movie (`PUT`) or delete an obsolete entry (`DELETE`).
  4. In the **Moderation** tab, Admin reviews recent community reviews and removes an abusive/spam review (`DELETE /api/v1/reviews/{id}`).
- **Alternative / Exception Flows:**
  - *1a. Standard User attempts to call Admin API directly:* Laravel Role Middleware / Policy blocks the request with HTTP 403 Forbidden.
- **Postconditions:** Master catalog and community reviews remain accurate and clean for all users.

---

## 14. Development Feasibility

### 14.1 Feasibility Assessment

| Dimension | Assessment | Justification |
| :--- | :---: | :--- |
| **Technical Feasibility** | **High** | Every selected technology (Flutter, Riverpod, `sqflite`, Laravel, Sanctum, MySQL) is mature, stable, and extensively documented. Offline sync complexity is tightly bounded by using a deterministic FIFO outbox queue and Last-Write-Wins timestamp resolution rather than complex real-time CRDTs. |
| **Operational Feasibility** | **High** | The interface follows familiar mobile entertainment UX conventions (bottom navigation, card grids, segmented tabs, bottom sheets), ensuring zero learning curve for end users and straightforward catalog maintenance for administrators. |
| **Economic Feasibility** | **High** | Total software licensing cost is **\$0**. Flutter, Dart, Laravel, MySQL, SQLite, VS Code, Android Studio, Postman, and Git/GitHub are all free and open-source. The backend can be demonstrated locally (e.g., Laravel Sail / XAMPP / MAMP / Herd) or deployed to an inexpensive student cloud tier. |
| **Schedule Feasibility** | **High** | A single student developer can realistically deliver all 8 functional screens, full backend API, offline SQLite sync, testing, and final report within a standard **12-week university semester**, including dedicated buffer time for integration testing and bug fixing. |

### 14.2 Risk Register & Mitigation Plan

| Risk | Likelihood | Impact | Mitigation Strategy |
| :--- | :---: | :---: | :--- |
| **Offline Sync Edge Cases / Duplicate Records** | Medium | High | Use client-generated UUIDs (`local_id`) alongside `server_id`, enforce unique DB constraints (`(user_id, movie_id)`), and build sync integration tests early in Week 8. |
| **Scope Creep (e.g., adding social feeds or live streaming)** | Medium | High | Strictly enforce Section 11 (Out-of-Scope boundaries) and freeze feature scope upon SRS approval. |
| **Laravel ↔ Flutter Emulator Networking Issues** | Medium | Low | Document explicit base URL configuration (`10.0.2.2` for Android Emulator, `127.0.0.1` for iOS Simulator) via environment config constants from Week 2. |
| **Time Overrun on UI Polish** | Low | Medium | Use consistent Material 3 theme tokens and reusable widgets (movie cards, rating stars, empty/error states) built once in Week 4. |

---

## 15. Proposed Development Timeline (12-Week University Schedule)

```mermaid
flowchart LR
    P1["Phase 1: Wks 1–2<br/>Design & DB Schema"] --> P2["Phase 2: Wks 3–4<br/>Laravel API & Auth"]
    P2 --> P3["Phase 3: Wks 5–7<br/>Flutter MVVM & Core Screens"]
    P3 --> P4["Phase 4: Wks 8–9<br/>SQLite Offline & Sync + Admin"]
    P4 --> P5["Phase 5: Wks 10–11<br/>Testing, Polish & QA"]
    P5 --> P6["Phase 6: Wk 12<br/>Documentation & Final Demo"]
```

| Week | Phase | Key Activities & Deliverables | Milestone / Checkpoint |
| :---: | :--- | :--- | :--- |
| **Week 1** | **Requirements & System Design** | Finalize SRS approval, design MySQL ERD, SQLite mirror schema, REST API OpenAPI/Postman contract, and UI wireframes for all 8 screens. | **M1:** Approved SRS, ERD & Wireframes |
| **Week 2** | **Environment & Project Scaffolding** | Initialize Laravel project, configure MySQL migrations & seeders (60+ movies, genres, demo admin/user accounts), and scaffold Flutter MVVM folder structure with Riverpod. | **M2:** Running Skeleton Backend & Client |
| **Week 3** | **Backend Core: Auth & Catalog API** | Implement Laravel Sanctum registration/login/logout, Role middleware, Movie & Genre endpoints (search, filter, pagination), and Admin Catalog CRUD with PHPUnit feature tests. | **M3:** Auth & Catalog APIs Verified |
| **Week 4** | **Backend Core: User Entities & Sync API** | Implement Watchlist, Reviews (with average rating recalculation), Custom Collections, Profile/Viewing Stats endpoints, and delta `/sync/pull` endpoint + Postman test suite. | **M4:** Complete Laravel REST API |
| **Week 5** | **Flutter Core: Auth, Theme & Discovery** | Build Material 3 theme, Dio client + Sanctum interceptor, secure storage, Login/Register screens, Bottom Navigation shell, **Home Dashboard (S1)**, and **Explore & Search (S2)**. | **M5:** Authenticated Catalog Browsing |
| **Week 6** | **Flutter Features: Details & Watchlist** | Implement **Movie Detail Screen (S3)** and **My Watchlist & Watch Log Screen (S4)** with full Riverpod ViewModels and Repository integration. | **M6:** Core Tracking Flow Operational |
| **Week 7** | **Flutter Features: Collections & Reviews** | Implement **Custom Collections Screen (S5)** (with collection detail & movie membership management) and **My Reviews & Ratings Screen (S6)**. | **M7:** Full User CRUD Screens Complete |
| **Week 8** | **Offline Layer: SQLite & Sync Engine** | Implement local SQLite DAOs, offline read fallback, `sync_queue` outbox, connectivity listener, automatic FIFO sync, Last-Write-Wins handling, and pending-sync UI badges. | **M8:** Verified Offline-to-Online Sync |
| **Week 9** | **Analytics, Profile & Admin Suite** | Implement **Viewing Insights & Profile Screen (S7)** (with charts & Sync Center) and role-gated **Admin Catalog & Moderation Screen (S8)**. | **M9:** Feature Complete (All 8 Screens) |
| **Week 10** | **Testing & Defect Resolution** | Execute Flutter unit/ViewModel tests, Laravel feature tests, end-to-end offline/online scenario testing, and fix edge-case bugs. | **M10:** Test Report & Bug-Free RC |
| **Week 11** | **UI/UX Refinement & UAT** | Conduct small-group User Acceptance Testing (3–5 peers), refine visual polish, loading skeletons, accessibility contrast, and performance profiling. | **M11:** UAT Feedback Incorporated |
| **Week 12** | **Documentation & Submission** | Complete final coursework report, architecture diagrams, demo video/presentation slides, and code repository cleanup for grading. | **M12:** Final Coursework Submission |

---

## 16. How CineTrack Satisfies University Coursework Requirements

| Coursework Evaluation Criterion | How CineTrack Directly Satisfies the Requirement |
| :--- | :--- |
| **Clear Domain & Real-World Utility** | Solves a relatable Entertainment & Lifestyle problem (fragmented watchlists, review logging, offline access, and viewing analytics) with well-defined user personas and role boundaries. |
| **Minimum 6 Independent Functional Screens (Excl. Auth)** | Delivers **8 distinct, purpose-driven screens** (Home Dashboard, Explore & Search, Movie Detail, Watchlist & Watch Log, Custom Collections, My Reviews & Ratings, Viewing Insights & Profile, and Admin Catalog & Moderation) in addition to Login and Registration. |
| **Complete End-to-End CRUD Functionality** | Implements full Create, Read, Update, and Delete workflows across **four core user/admin entities** (Movies, Watchlist Items, Ratings & Reviews, Custom Collections) plus Profile management, persisted in both MySQL and SQLite. |
| **Robust Backend, Database & Security** | Uses **Laravel PHP + MySQL** with normalized relational tables, pivot tables, foreign keys, FormRequest validation, Authorization Policies, and **Laravel Sanctum** token-based authentication with role-based access control. |
| **Modern Mobile Architecture & State Management** | Enforces **MVVM** separation of concerns with **Riverpod** (`Notifier`/`AsyncNotifier`) and a Repository layer—demonstrating industry-standard Flutter engineering rather than tightly coupled stateful widgets. |
| **Meaningful Offline Functionality** | Goes beyond naive caching by implementing **SQLite (`sqflite`)** relational caching, an offline write outbox (`sync_queue`), automatic connectivity-triggered synchronization, Last-Write-Wins conflict resolution, and transparent UI sync indicators. |
| **Realistic Scope & Academic Rigor** | Explicitly documents In-Scope vs. Out-of-Scope boundaries, risk mitigation, TELOS feasibility, structured use cases, and a milestone-driven 12-week schedule suitable for single-student university delivery. |

---

## Next Steps (Awaiting Your Approval)

Please review this Software Requirements Specification and Project Planning Document. Once you approve (or request adjustments), the recommended next architectural deliverable before writing code is **Phase 1 Technical Design**:
1. Complete **MySQL ERD & SQLite Local Schema** (exact tables, columns, indexes, and foreign keys).
2. Detailed **Laravel REST API Contract** (request/response JSON payloads and status codes).
3. **Flutter MVVM Folder Structure & Riverpod Provider Architecture**.
