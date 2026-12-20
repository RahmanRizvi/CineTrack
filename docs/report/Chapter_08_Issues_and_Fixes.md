# Chapter 8: Development Issues, Errors, and Fixes

## 8.1 Overview

Developing a full-stack, offline-first mobile application across Flutter, Laravel, SQLite, MySQL, and cloud Supabase PostgreSQL surfaced several genuine engineering challenges involving platform permissions, database dialect portability, responsive Flutter layout constraints, and offline cache reconciliation. Documenting these defects and their root-cause resolutions demonstrates systematic debugging and iterative engineering discipline.

---

## 8.2 Summary of Significant Development Issues and Fixes

Table 8.1 summarises the seven most significant technical problems encountered during CineTrack's development, their underlying root causes, and the verified fixes implemented.

*Table 8.1: Major Development Issues, Root Causes, and Verified Resolutions*

| Issue ID | Technical Problem / Error Observed | Root Cause | Implemented Fix & Verification |
| :--- | :--- | :--- | :--- |
| **ISS-01** | **MySQL-Specific SQL Failures on Supabase PostgreSQL Migration** (`FIELD()`, `DATE_FORMAT()`, `is_favorite = 1`, case-sensitive `LIKE`) | Queries initially authored for local MySQL used non-standard SQL functions and integer-to-boolean comparisons that PostgreSQL rejects strictly. | Rewrote queries to portable ANSI SQL (`CASE priority WHEN ...`, `is_favorite = TRUE`, `LOWER(...) LIKE`) and moved 6-month grouping to PHP Carbon in `UserStatsService`. Verified against both Supabase PostgreSQL and local MySQL. |
| **ISS-02** | **Missing `pdo_pgsql` Driver in Default CLI PHP Runtime** (`could not find driver` during `artisan migrate`) | The default shell PHP binary (`8.3`) lacked the compiled PostgreSQL PDO extension required to connect to Supabase. | Switched backend execution and Artisan commands to Homebrew PHP `8.5.12` (`/opt/homebrew/bin/php`) with native `pdo_pgsql`, `pdo_mysql`, and `pdo_sqlite` drivers; migrations and seeders succeeded cleanly. |
| **ISS-03** | **Platform Network Sandbox & Secure Storage Keychain Crash** (`Unable to reach server`; `PlatformException -34018`) | macOS App Sandbox blocked outgoing HTTP without `com.apple.security.network.client`; Android lacked `INTERNET`/`usesCleartextTraffic`; unsigned macOS builds rejected `keychain-access-groups` needed by `flutter_secure_storage`. | Added network client entitlements and `NSAppTransportSecurity` / Android manifest permissions; added graceful `try / on PlatformException` fallback to SQLite `app_meta` inside `SecureTokenStorage` while retaining native Android Keystore and iOS Keychain. |
| **ISS-04** | **`FilledButton` Infinite Width Crash & Narrow-Screen `RenderFlex` Overflows** | `AppTheme` configured `minimumSize: Size.fromHeight(48)` (infinite width), causing `BoxConstraints forces an infinite width` inside `Row` layouts on `MovieDetailScreen`; poster cards overflowed by `3–11 px` on narrow screens. | Changed button `minimumSize` to `Size(0, 48)` in `app_theme.dart`; updated Login options to responsive `Wrap` and wrapped `MoviePosterCard` in `LayoutBuilder` + `Expanded` when height is bounded. |
| **ISS-05** | **Flutter Web Compatibility (`dart:io`, `sqflite`, and CORS Blocks)** | Importing `dart:io` `Platform` crashed web builds; standard `sqflite` is mobile/desktop-only; browsers blocked cross-origin API requests from Chrome to Laravel. | Replaced `dart:io` platform checks with `defaultTargetPlatform`; integrated `sqflite_common_ffi_web` (`sqflite_sw.js` + `sqlite3.wasm`); added `backend/config/cors.php` permitting API origins cleanly. |
| **ISS-06** | **Integer Rating Truncation Preventing Half-Star Reviews** | The initial `reviews.rating` column used an integer type (`1–5`), which rounded or rejected granular half-star scores such as `3.5` and `4.5`. | Added migration `2026_12_19_120000_alter_reviews_rating_to_decimal.php` altering `reviews.rating` to `DECIMAL(2,1)`, updated SQLite `reviews_local.rating` to `REAL`, and added `0.5`-increment validation in `ReviewController` and `StarRatingInput`. |
| **ISS-07** | **Stale Local Watchlist Cache After Direct Server Deletions** | When records were deleted directly on the server or from another client, `upsertWatchlistFromServer()` only inserted or updated rows without removing missing synced rows from SQLite. | Added `pruneMissing: true` reconciliation in `LocalCacheService.upsertWatchlistFromServer()` and soft-delete tombstone arrays (`deleted_*_ids`) in `SyncService`, keeping SQLite strictly aligned with server truth. |

---

## 8.3 Closer Look at Key Technical Resolutions

### Cross-Database Portability (MySQL to Cloud Supabase PostgreSQL)
Migrating the live backend database from local XAMPP MySQL to cloud-hosted **Supabase PostgreSQL** exposed subtle dialect assumptions—particularly PostgreSQL's strict boolean typing (`is_favorite = TRUE` instead of `1`), case-sensitive `LIKE`, and absence of MySQL's `FIELD()` and `DATE_FORMAT()` helpers. Refactoring `WatchlistController`, `MovieController`, and `UserStatsService` to ANSI-compliant SQL and Carbon date bucketing resolved every error permanently while preserving 100% compatibility with the local MySQL PHPUnit suite. Additionally, enabling **Row Level Security (RLS)** on all 17 `public` schema tables resolved Supabase's security advisor warnings without impacting server-side Laravel PDO connections.

### Platform Security Entitlements and Graceful Fallback
During cross-platform testing, `flutter_secure_storage` failed on unsigned desktop builds with Apple Keychain error `-34018` (`A required entitlement is not present`), while adding `keychain-access-groups` broke unsigned Xcode compilation. Rather than compromising security on mobile devices, `SecureTokenStorage` was engineered to use hardware-backed Android Keystore and iOS Keychain first and transparently catch `PlatformException` to fall back to `AppDatabase`'s `app_meta` table only on restricted local desktop environments.

### Visual Media Reliability and UI Consistency
Early seed data relied on random external stock URLs (`picsum.photos`), which displayed off-topic images (such as fruit or landscapes) and degraded the cinema user experience. Replacing those placeholders with 43 verified theatrical movie posters in `movie_posters.json`, a custom bundled cinema poster-wall background (`cinema_wall_bg.jpg`), and an obsidian 35mm film-reel default fallback (`default_movie_poster.jpg`) eliminated broken or off-theme visuals across both online and offline modes.

---

## 8.4 Lessons Learned

* **Write Portable SQL Early:** Avoiding database-specific SQL helpers from day one prevents costly refactoring when transitioning from local development to managed cloud PostgreSQL.
* **Test Narrow Viewports and Bounded Constraints:** Testing on compact widths (`360 dp`) and inside `Row`/`GridView` constraints catches infinite-width and pixel-overflow bugs immediately.
* **Design Cache Pruning Alongside Upserts:** Offline caches must handle both additions and server-side deletions explicitly via tombstones or `pruneMissing` reconciliation to prevent stale "ghost" records.

---

## 8.5 Summary

Every major error encountered across database portability, platform entitlements, web/mobile compatibility, layout constraints, half-star precision, and offline cache reconciliation was diagnosed to its root cause and verified through automated tests and live runs. Chapter 9 documents CineTrack's Git version-control workflow and progressive development history.
