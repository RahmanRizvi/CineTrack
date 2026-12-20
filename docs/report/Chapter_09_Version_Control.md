# Chapter 9: Version Control and Progressive Development

## 9.1 Repository Overview

CineTrack's complete source code, technical documentation, automated tests, and database migrations are managed using **Git** and hosted publicly on **GitHub** to provide full transparency, reproducibility, and an auditable commit trail.

* **Public Repository URL:** https://github.com/RahmanRizvi/CineTrack
* **Primary Branch:** `main`
* **Repository Layout:** Unified full-stack monorepo containing:
  * `backend/` — Laravel 13 PHP REST API, database migrations, seeders, and PHPUnit feature tests
  * `mobile/` — Flutter & Dart MVVM mobile client, SQLite offline engine, branding assets, and automated unit/widget tests
  * `docs/` — Software Requirements Specification (SRS), Technical Design, UI/UX Design System, and Technical Report chapters
  * `README.md` — Setup, local/cloud database configuration, and testing instructions

---

## 9.2 Commit Conventions and Repository Hygiene

To avoid unmaintainable monolithic commits (such as a single `"Final Project"` upload), CineTrack follows the **Conventional Commits** specification (`<type>(<scope>): <concise summary>`):

* `docs:` — Planning specifications, architecture documentation, UI/UX guidelines, and README files.
* `feat(backend):` — Server-side Laravel migrations, models, Sanctum authentication, REST controllers, policies, sync services, seeders, and PHPUnit suites.
* `feat(mobile):` — Flutter client scaffolding, MVVM core layer, offline SQLite persistence, Riverpod ViewModels, screens, custom components, and automated tests.

### Security and `.gitignore` Discipline
Because the repository is public on GitHub and the live backend connects to cloud-hosted **Supabase PostgreSQL**, strict `.gitignore` rules are enforced at three levels (root `.gitignore`, `backend/.gitignore`, and `mobile/.gitignore`):
1. **Credentials Protection:** `backend/.env` (containing the live Supabase database host and password) is explicitly ignored and verified untracked via `git ls-files`. Instead, `backend/.env.example` provides a safe template documenting required environment keys.
2. **Build Artifact Exclusion:** Heavy generated directories (`backend/vendor/`, `backend/node_modules/`, `mobile/build/`, `.dart_tool/`, and OS metadata `.DS_Store`) are excluded to keep the repository lightweight (~2.1 MiB compressed) and fast to clone.

---

## 9.3 Commit History and Progressive Development Breakdown

CineTrack was built iteratively across planning, backend API, offline SQLite synchronisation, Flutter UI, and automated testing stages locally, and organised into nine scoped Conventional Commits when published to GitHub (followed by ongoing release and documentation commits). Table 9.1 documents the structured commit history on the `main` branch of `https://github.com/RahmanRizvi/CineTrack`, showing clear layer-by-layer modularity across the full stack.

*Table 9.1: Verified Git Commit History for CineTrack (`main` Branch)*

| # | Commit Hash | Commit Message | Key Modules & Deliverables Included |
| :-: | :--- | :--- | :--- |
| 1 | `3ef59ff` | `docs: add root gitignore, README, SRS, technical design, and UI/UX system` | Root `.gitignore`, `README.md`, SRS & Project Plan, Technical Design, UI/UX Design System, and report chapters. |
| 2 | `9ff47e6` | `feat(backend): scaffold Laravel 13 API, database migrations, and Eloquent models` | Laravel 13 configuration (`cors.php`, `sanctum.php`, `database.php`), 6 schema migrations (including `DECIMAL(2,1)` half-star rating migration), and 6 Eloquent ORM models. |
| 3 | `6f27016` | `feat(backend): implement REST API v1 controllers, Sanctum auth, RBAC policies, and sync services` | 35 API routes (`api.php`), 11 REST controllers (incl. Admin), `EnsureUserIsAdmin` middleware, 3 ownership policies, 6 API Resources, `RatingAggregationService`, `UserStatsService`, and `SyncService`. |
| 4 | `bb39ad3` | `feat(backend): add database seeders, verified movie posters dataset, and PHPUnit feature tests` | `GenreSeeder`, `MovieSeeder` (60 films + 43 verified theatrical posters in `movie_posters.json`), `DemoUserSeeder`, and `CineTrackApiTest.php` (10 tests, 91 assertions). |
| 5 | `8e1f7fa` | `feat(mobile): scaffold Flutter app, custom cinema app icons, and bundled media assets` | `pubspec.yaml`, Android/iOS/macOS/Web platform configs & network entitlements, 32 custom monochrome app icons, `cinema_wall_bg.jpg`, and `default_movie_poster.jpg`. |
| 6 | `aad06e9` | `feat(mobile): add MVVM core layer, monochrome cinema theme, GoRouter, and custom widgets` | `main.dart`, `app.dart`, `ApiConfig`, `DioClient`, `ConnectivityProvider`, `core_providers.dart`, `AppRouter` (5-tab shell + guards), `AppTheme`, and `shared_widgets.dart` (`StarRatingInput`, `MoviePosterCard`, `CinemaAppBar`). |
| 7 | `d798fec` | `feat(mobile): implement SQLite offline cache, FIFO sync queue, models, and repositories` | `AppDatabase` (10-table SQLite schema), `LocalCacheService`, `SecureTokenStorage`, `SyncManager`, `SyncQueueDao`, 5 Dart models, and 7 domain repositories. |
| 8 | `7d2a931` | `feat(mobile): implement auth, home dashboard, explore catalog, and movie detail screens` | `LoginScreen`, `RegisterScreen`, `HomeScreen`, `CatalogScreen`, `MovieDetailScreen`, and their respective Riverpod ViewModels. |
| 9 | `6a61793` | `feat(mobile): implement watchlist, custom lists, reviews, analytics, curator studio, and tests` | `WatchlistScreen`, `CollectionsScreen`, `MyReviewsScreen`, `InsightsProfileScreen`, `AdminScreen`, `MovieEditorScreen`, `offline_sqlite_test.dart`, and `widget_test.dart`. |

---

## 9.4 Version Control Evidence (Screenshots for Final PDF)

To provide clear visual verification of version control in the final PDF report:
* **Figure 9.1:** Capture a full-width screenshot of the GitHub Commits page at `https://github.com/RahmanRizvi/CineTrack/commits/main` showing all 9 structured commits clearly.
* **Figure 9.2 *(Optional — Appendix E)*:** Capture terminal output of `git log --graph --oneline --decorate` confirming a clean linear `main` branch synchronised with `origin/main`.

---

## 9.5 Summary

By adopting Conventional Commits, modular architectural commits, strict `.gitignore` credential hygiene, and public GitHub hosting at `https://github.com/RahmanRizvi/CineTrack`, CineTrack demonstrates disciplined software engineering practices ready for code walkthrough and evaluation. Chapter 10 presents the final project evaluation, conclusion, Harvard-formatted references, and Appendices A–E.
