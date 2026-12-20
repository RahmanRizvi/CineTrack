# Chapter 7: Testing and Quality Assurance

## 7.1 Testing Strategy and Verification Methodology

To ensure CineTrack operates reliably across online, offline, authenticated, and role-gated workflows, a four-layer quality assurance strategy was applied throughout development:

1. **Static Code Analysis:** Continuous verification via `flutter analyze` (enforcing `flutter_lints: ^6.0.0`) to eliminate type errors, dead code, null-safety hazards, and unused imports before runtime.
2. **Backend Automated Feature Testing (`PHPUnit 12`):** End-to-end HTTP integration tests in `backend/tests/Feature/Api/CineTrackApiTest.php` executing against an isolated relational test database (`cinetrack_test`) to verify authentication, CRUD operations, half-star validation, LWW `409` conflicts, RBAC `403` enforcement, and delta sync payloads.
3. **Mobile Automated Persistence & Widget Testing (`flutter test`):** Headless SQLite unit tests (`test/offline_sqlite_test.dart` powered by `sqflite_common_ffi`) verifying offline caching, local search/filter queries, and FIFO `sync_queue` ordering, alongside widget tests (`test/widget_test.dart`) validating `LoginScreen` and `MoviePosterCard`.
4. **Systematic Manual End-to-End Testing:** Structured execution of 10 comprehensive functional and non-functional test cases (`TC-01` through `TC-10`) against the live Laravel API connected to cloud **Supabase PostgreSQL**, including simulated network disconnection and reconnection.

---

## 7.2 Functional and Non-Functional Test Cases (`TC-01` – `TC-10`)

Table 7.1 documents ten meaningful test cases validating authentication, CRUD completeness, half-star validation, offline-to-online synchronisation, conflict resolution, analytics, and role-based access control.

*Table 7.1: Systematic Test Cases and Execution Results for CineTrack*

| Test ID | Test Scenario | Input | Expected Result | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- | :-: |
| **TC-01** | User Registration | Enter name, valid email, password (`Password@123`), and matching confirmation; tap **Sign Up**. | Account is created (`201 Created`), token is saved, and Home screen opens. | Account created in Supabase and navigated to Home screen. | **Pass** |
| **TC-02** | Login & Auth Guard | Log in with `user@cinetrack.app` and `Password@123`; also test accessing `/watchlist` without a token. | Valid login opens Home screen (`200 OK`); unauthenticated request returns `401 Unauthorized`. | Valid login succeeded; unauthenticated request was blocked with `401`. | **Pass** |
| **TC-03** | Search & Genre Filter | Search `"Inception"` in Explore, select `"Sci-Fi"` genre chip, and switch between Grid and List views. | Matching Sci-Fi film is displayed cleanly in both Grid and List layouts. | *Inception (2010)* displayed accurately in both views with no overflow. | **Pass** |
| **TC-04** | Add & Update Watchlist | Add *Interstellar* to Watchlist, then mark it as **Watched** and tap **Favourite**. | Film is added (`POST`), moved to the Watched & Favourites tabs (`PUT`), and tab counts update. | Status, favourite flag, and tab counts updated immediately. | **Pass** |
| **TC-05** | Delete Watchlist Item | Tap **Remove** on a film inside Watchlist and confirm deletion. | `DELETE /watchlist/{id}` removes the item from UI, SQLite, and Supabase. | Item removed cleanly from Watchlist and database. | **Pass** |
| **TC-06** | Half-Star Review & Validation | 1) Tap Submit with blank stars.<br>2) Select `4.5 ★`, enter review comment, and tap **Submit**. | Blank rating shows inline `"Required"` warning; `4.5 ★` saves (`201`) and updates movie average rating. | Blank submit blocked; `4.5 ★` saved and movie score recalculated. | **Pass** |
| **TC-07** | Custom List CRUD | Create list `"Sci-Fi Classics"`, add 4 movies, rename list, then delete it. | List creates with a 2×2 poster mosaic, updates name, and deletes cleanly. | All CRUD actions worked and 2×2 mosaic updated dynamically. | **Pass** |
| **TC-08** | Offline Mode & Auto Sync | Turn off Internet, search cached movies, mark a film Watched offline, then reconnect. | Offline banner appears, change saves to SQLite `sync_queue`, and syncs automatically on reconnect. | Offline edit queued and synced to Supabase automatically upon reconnect. | **Pass** |
| **TC-09** | Profile Edit & Analytics | Update profile bio and view KPI cards and 6-month viewing bar chart on Profile screen. | Bio saves (`PUT /profile`) and analytics chart displays accurate watch totals. | Bio persisted after restart and KPI/chart matched database counts. | **Pass** |
| **TC-10** | Admin RBAC & Movie CRUD | Try admin route as member; then log in as admin, add a movie, and delete a review in Curator Studio. | Member receives `403 Forbidden`; admin creates movie (`201`) and deletes review (`204`). | Member blocked with `403`; admin movie creation and review moderation succeeded. | **Pass** |

---

## 7.3 Automated Test Suite and Static Analysis Results

In addition to manual verification, CineTrack includes repeatable automated tests covering both backend and mobile layers. Table 7.2 summarises the latest verified execution outputs.

*Table 7.2: Summary of Automated Backend, Mobile, and Static Analysis Verification*

| Verification Suite | Command Executed | Scope Covered | Result |
| :--- | :--- | :--- | :--- |
| **Laravel API Feature Tests** (`CineTrackApiTest.php`) | `/opt/homebrew/bin/php artisan test` | 8 CineTrack API test methods (+ 2 framework baseline tests): Auth lifecycle, `401` guard, Catalogue browse/search/filter, Watchlist CRUD + `409` LWW conflict + soft-delete restore, Half-star (`4.5` pass / `4.3` `422`) review CRUD + average aggregation, Collections CRUD, Profile stats + `/sync/pull`, Admin RBAC `403` + Catalog/Review moderation. | **10 / 10 Passed** (91 Assertions, 0 Failures) |
| **Flutter Offline SQLite Unit Tests** (`offline_sqlite_test.dart`) | `flutter test` | In-memory SQLite (`sqflite_common_ffi`) verification of caching movies/genres, offline search & filtering, and strict FIFO `sync_queue` enqueue/dequeue ordering. | **2 / 2 Passed** |
| **Flutter UI Widget Tests** (`widget_test.dart`) | `flutter test` | Verifies `LoginScreen` renders clean cinema Sign In UI without technical clutter, and `MoviePosterCard` accurately renders title, release year, runtime, and gold rating pill. | **2 / 2 Passed** |
| **Dart Static Analyzer** (`flutter_lints`) | `flutter analyze` | Full lint, type-safety, and null-safety check across all files in `mobile/lib/` and `mobile/test/`. | **0 Issues Found** |
| **Supabase Security Advisor** | `supabase_mcp` `get_advisors(security)` | Audits Row Level Security (RLS) configuration across all 17 tables in the `public` schema on cloud Supabase PostgreSQL. | **0 Security Warnings / Errors** |

*(Note for Final PDF: Attach terminal output screenshots of `php artisan test`, `flutter test`, `flutter analyze`, and the Supabase Table Editor / Security Advisor in **Appendix E – Additional Evidence** as concrete proof of verification.)*

---

## 7.4 Usability and Cross-Platform Verification

During end-to-end testing across Android emulator, macOS desktop, and Chrome Web viewports, three targeted usability checks were confirmed:
* **Responsive Width Resilience:** Narrow smartphone widths (`360 dp`) were tested on Login, Explore Grid, and Curator Studio screens to ensure zero `RenderFlex` pixel overflows.
* **Image Fallback Reliability:** Films intentionally saved with empty or unreachable poster URLs rendered CineTrack's bundled `default_movie_poster.jpg` smoothly without throwing layout exceptions.
* **Cross-Database Portability:** All Laravel controllers, migrations, seeders, and `UserStatsService` aggregations were verified on both local MySQL (`cinetrack_test`) and live cloud Supabase PostgreSQL (`ap-south-1`).

---

## 7.5 Summary

Systematic manual testing across 10 end-to-end test cases (`TC-01` to `TC-10`), reinforced by 10 passing PHPUnit API feature tests (91 assertions), 4 passing Flutter unit and widget tests, 0 Dart analyzer warnings, and 0 Supabase security advisories, confirmed that CineTrack satisfies every functional, offline, security, and usability requirement reliably. Chapter 8 documents the major real-world technical challenges encountered during development and the engineering fixes applied to resolve them.
