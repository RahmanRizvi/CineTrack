# Chapter 5: Third-Party Libraries and Tools

## 5.1 Library Selection Methodology

To maintain a clean, reliable, and easily auditable codebase, third-party dependencies in CineTrack were selected conservatively based on four engineering criteria:
1. **Official or Community Maturity:** Preference for packages maintained by the Flutter/Dart teams, Laravel core, or widely adopted open-source maintainers with active Dart 3 and Flutter 3.x support.
2. **Cross-Platform Consistency:** Compatibility across Android (primary Release APK target), iOS, macOS, and Flutter Web without fragile platform-specific hacks.
3. **Architectural Alignment:** Direct compatibility with CineTrack's MVVM pattern, reactive state updates, and offline-first SQLite synchronisation engine.
4. **Minimal Dependency Footprint:** Avoiding unnecessary UI wrappers where custom-built Flutter components (such as `StarRatingInput` and `MoviePosterCard`) provide better visual control and satisfy the coursework's custom-component requirement.

---

## 5.2 Flutter Client Packages (`mobile/pubspec.yaml`)

Table 5.1 documents every runtime and development package configured in the Flutter mobile application along with its role and selection justification.

*Table 5.1: Flutter Client Dependencies and Technical Justifications (`mobile/pubspec.yaml`)*

| Package Name | Version | Category | Role in CineTrack & Reason for Selection |
| :--- | :--- | :--- | :--- |
| `flutter_riverpod` | `^3.5.0` | State Management & DI | Powers all nine ViewModels (`AsyncNotifier`/`Notifier`) and core dependency injection (`core_providers.dart`). Chosen over `Provider` for compile-time safety without `BuildContext`, built-in `AsyncValue` error/loading handling, and effortless provider invalidation across tabs. |
| `go_router` | `^18.2.1` | Declarative Routing | Manages the 5-tab `StatefulShellRoute`, deep links (`/movie/:id`, `/collections/:id`), authentication redirects (`/login`), and role-based blocking of `/admin`. Selected over imperative `Navigator.push` because it preserves per-tab scroll state and centralises security guards. |
| `dio` | `^5.11.1` | HTTP Client & Networking | Executes all `/api/v1` REST calls (`GET`, `POST`, `PUT`, `DELETE`). Chosen over Dart's basic `http` package for built-in request interceptors (automatic Sanctum `Bearer` token injection), configurable timeouts, structured JSON parsing, and granular `DioExceptionType` network error detection. |
| `sqflite` | `^2.4.7` | Local Offline Database | Persists the 10-table SQLite database (`cinetrack_v1.db`) on Android, iOS, and macOS. Selected over key-value stores (`shared_preferences`) because CineTrack requires relational joins (`movie_genres_cache`), indexed offline search/filtering, and ACID transactions for `sync_queue`. |
| `sqflite_common_ffi_web` | `^1.3.2` | Web SQLite Compatibility | Bridges `sqflite` to WebAssembly (`sqlite3.wasm`) and browser IndexedDB so the exact same 10-table SQLite schema and offline repositories run seamlessly on Flutter Web as well as Android/iOS. |
| `path` | `^1.9.1` | Filesystem Path Utility | Safely joins platform-specific database directories with `cinetrack_v1.db` inside `AppDatabase` without hardcoding OS path separators. |
| `flutter_secure_storage` | `^11.2.0` | Security & Credential Storage | Stores the user's Sanctum authentication token in hardware-backed Android Keystore and iOS Keychain rather than plaintext preferences, protecting session credentials at rest. |
| `connectivity_plus` | `^7.3.2` | Network Monitoring | Exposes live Wi-Fi, mobile data, and offline connectivity streams (`ConnectivityProvider`), enabling automatic `OfflineSyncBanner` alerts and immediate FIFO queue replay when the device reconnects. |
| `uuid` | `^4.7.0` | Unique ID Generation | Generates collision-free UUID v4 `local_id` keys for watchlist entries, reviews, and custom collections created offline prior to receiving PostgreSQL server IDs. |
| `cached_network_image` | `^4.1.1` | Image Caching & Performance | Downloads and disk-caches movie posters and backdrops with smooth fade-ins and automatic fallback to CineTrack's bundled `default_movie_poster.jpg` when offline or when artwork URLs fail. |
| `fl_chart` | `^1.3.2` | Data Visualisation | Renders the interactive 6-month viewing activity bar chart on the Profile & Insights dashboard with custom monochrome dark styling and touch tooltips. |
| `intl` | `^0.20.3` | Date & Number Formatting | Formats review timestamps, watched dates, and sync timestamps consistently across locales. |
| `cupertino_icons` | `^1.0.8` | Platform Iconography | Supplies iOS-aligned icon assets alongside Material Symbols for native-feeling cross-platform UI polish. |
| `sqflite_common_ffi` *(dev)* | `^2.4.8` | Automated Testing | Enables headless in-memory SQLite execution during `flutter test` (`test/offline_sqlite_test.dart`) without needing an Android emulator. |
| `flutter_lints` *(dev)* | `^6.0.0` | Static Analysis | Enforces Dart/Flutter style and safety rules (`flutter analyze` verified with **0 issues**). |

---

## 5.3 Laravel Backend Packages (`backend/composer.json`)

Table 5.2 outlines the server-side PHP packages powering CineTrack's REST API, authentication, and automated backend test suite.

*Table 5.2: Laravel Backend Dependencies and Justifications (`backend/composer.json`)*

| Package Name | Version | Category | Role in CineTrack & Reason for Selection |
| :--- | :--- | :--- | :--- |
| `laravel/framework` | `^13.17` | Backend Web & API Framework | Provides versioned API routing, Eloquent ORM, portable schema migrations, form request validation, ownership policies, soft deletes, and API Resource serialisation out of the box. |
| `laravel/sanctum` | `^4.0` | Mobile API Authentication | Lightweight, official Laravel token authentication designed specifically for mobile apps and SPAs—avoiding the unnecessary complexity of a full OAuth2 server while hashing bearer tokens securely in `personal_access_tokens`. |
| `phpunit/phpunit` *(dev)* | `^12.5.12` | Automated Feature Testing | Executes CineTrack's 10 end-to-end API feature tests (91 assertions in `CineTrackApiTest.php`) covering registration, half-star validation, CRUD lifecycles, LWW `409` conflicts, RBAC `403` guards, and delta sync. |
| `fakerphp/faker` *(dev)* | `^1.23` | Test & Seed Data Generation | Supports realistic model factories and isolated database testing workflows. |
| `laravel/pint` *(dev)* | `^1.27` | Code Formatting | Maintains clean PSR-12 PHP formatting across controllers, services, policies, and models. |
| `laravel/tinker` | `^3.0` | Interactive REPL | Assists in live inspection of Eloquent models, database seed verification, and debugging against local and Supabase PostgreSQL databases. |

---

## 5.4 Cloud Infrastructure and Development Tools

In addition to application libraries, Table 5.3 summarises the core platforms and tooling used to develop, test, and host CineTrack.

*Table 5.3: Development Platforms and Database Infrastructure*

| Tool / Platform | Version / Tier | Purpose in Project |
| :--- | :--- | :--- |
| **Flutter SDK & Dart** | Flutter `3.47.7` / Dart `3.13.5` | Cross-platform UI compilation for Android Release APK, iOS, macOS, and Web. |
| **PHP Runtime** | PHP `8.5.12` (with `pdo_pgsql`, `pdo_mysql`, `pdo_sqlite`) | Executes the Laravel 13 API server, Artisan migrations, seeders, and PHPUnit tests. |
| **Supabase PostgreSQL** | Cloud Managed (`ap-south-1` Session Pooler, TLS) | Live cloud relational database hosting all 17 tables with Row Level Security (RLS) enabled and web Table Editor access. |
| **MySQL / phpMyAdmin** | Local XAMPP / MySQL 8 | Secondary relational database verified for local development and isolated PHPUnit testing (`cinetrack_test`), demonstrating portable SQL design. |
| **Git & GitHub** | Distributed Version Control | Tracks progressive feature development, branch hygiene, and public source code submission. |

---

## 5.5 Critical Evaluation of Key Package Choices

To highlight architectural rigour, four core dependency decisions merit brief comparison against common alternatives:

* **`dio` vs. `http`:** While Dart's `http` package is lighter, implementing token injection, request timeouts, and distinguishing network outages from HTTP `409`/`422` server responses would require custom wrapper boilerplate across all seven repositories. `dio` centralises these cross-cutting concerns cleanly in a single 106-line `DioClient`.
* **`sqflite` vs. `Hive` / `SharedPreferences`:** Key-value or NoSQL boxes simplify flat storage, but CineTrack's offline Explore screen requires multi-criteria filtering (title/director search + genre join + rating/year sort) and ordered FIFO queue draining (`ORDER BY id ASC`). SQLite provides native SQL indexing and atomic transactions with zero manual filtering loops in Dart memory.
* **`flutter_riverpod` vs. `Provider` / `BLoC`:** `Provider` relies on `BuildContext`, complicating repository-to-repository injection; `BLoC` introduces verbose event/state boilerplate for straightforward CRUD ViewModels. Riverpod 3 offers an ideal balance of concise `AsyncNotifier` code, strict type safety, and built-in dependency injection.
* **Custom `StarRatingInput` vs. Third-Party Rating Package:** Rather than importing an external star-rating library, CineTrack implements its own gesture-aware half-star component (`StarRatingInput`) in `shared_widgets.dart`, guaranteeing exact visual alignment with the monochrome cinema theme, blank-start mandatory validation, and direct satisfaction of the coursework's custom UI component requirement.

---

## 5.6 Summary

Every third-party library in CineTrack serves a clearly justified engineering purpose—combining battle-tested Flutter packages (`flutter_riverpod`, `go_router`, `dio`, `sqflite`, `flutter_secure_storage`, `connectivity_plus`, `cached_network_image`, `fl_chart`) with Laravel 13, Sanctum, and Supabase PostgreSQL. Chapter 6 details CineTrack's UI/UX design system, wireframes, navigation flow, colour and typography rationale, custom reusable widgets, and final application screenshots.
