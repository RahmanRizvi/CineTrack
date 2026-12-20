# CineTrack — Movie & Entertainment Management Application

A cross-platform **Entertainment & Lifestyle** mobile application built with **Flutter & Dart** (MVVM + Riverpod + SQLite offline storage) and a **Laravel PHP** REST API backed by **MySQL** and **Laravel Sanctum**.

## Repository Layout

- `backend/` — Laravel 13 PHP REST API (`/api/v1`), Laravel Sanctum authentication, MySQL schema, Policies, Services, Seeders (60 curated movies across 12 genres), and PHPUnit feature tests.
- `mobile/` — Flutter & Dart cross-platform client structured under strict MVVM + Riverpod 3 + SQLite (`sqflite`) offline-first caching & FIFO synchronization queue.
- `docs/` — Software Requirements Specification (SRS), Project Plan, and Phase 1 Technical Design (MySQL ERD, SQLite schema, API contract, MVVM blueprint).

## Quick Start

### 1. Backend (Laravel + MySQL + Sanctum)

```bash
cd backend
# Ensure MySQL is running and databases `cinetrack` and `cinetrack_test` exist
php artisan migrate:fresh --seed
php artisan test
php artisan serve --host=0.0.0.0 --port=8000
```

### 2. Mobile App (Flutter + Riverpod + SQLite)

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

> **Networking Note:** By default, `ApiConfig` points to `http://10.0.2.2:8000/api/v1` on Android Emulator and `http://127.0.0.1:8000/api/v1` on iOS Simulator / macOS. Override anytime with `--dart-define=API_BASE_URL=http://<LAN_IP>:8000/api/v1`.

## Seeded Demo Accounts

| Role | Email | Password |
| :--- | :--- | :--- |
| **Standard Member** | `user@cinetrack.app` | `Password@123` |
| **Administrator** | `admin@cinetrack.app` | `Admin@1234` |

## Independent Functional Screens (8 Screens + Auth)

1. **Home / Discovery Dashboard** — Featured carousel, genre pills, Up Next watchlist, Top Rated, Recently Added.
2. **Explore & Search Catalog** — Debounced search, multi-facet filtering (genre, year, rating, sort), pagination, offline SQLite search fallback.
3. **Movie Detail** — Metadata, genres, watchlist/favorite toggles, add to custom collection, community reviews & write/edit/delete own review.
4. **My Watchlist & Watch Log** — Segmented tabs (`Want to Watch`, `Watched`, `Favorites`), status transitions, watch dates, offline mutation queue.
5. **Custom Collections (Lists)** — Create/edit/delete themed movie lists and add/remove movies (with Collection Detail sub-view).
6. **My Reviews & Ratings** — Manage personal reviews with 1–5 star filtering, inline editing, deletion, and pending-sync indicators.
7. **Viewing Insights & Profile** — Personal watch KPIs, 6-month `fl_chart` watch activity bar chart, top genres breakdown, profile editor, theme toggle, Offline Sync Center.
8. **Admin Catalog & Moderation** *(Role-gated)* — Create/edit/delete master catalog movies and moderate/remove community reviews.
