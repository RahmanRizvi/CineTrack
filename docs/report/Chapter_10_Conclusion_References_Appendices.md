# Chapter 10: Conclusion, Critical Evaluation, and References

## 10.1 Conclusion

This project set out to design, build, test, and document **CineTrack – Movie & Entertainment Management Application**, a cross-platform mobile companion within the *Entertainment and Lifestyle* domain that unifies movie discovery, personal watchlist management, granular half-star reviewing, custom film lists, viewing analytics, and role-based catalogue curation across both online and offline environments.

Every core project objective has been fulfilled:
* **Architectural Discipline and State Management:** The Flutter mobile client enforces clean separation of concerns via **MVVM** and the **Repository Pattern**, powered by **Riverpod 3** (`Notifier` and `AsyncNotifier`) and declarative **GoRouter** navigation with role-based route guards.
* **Complete Full-Stack CRUD and Cloud Persistence:** A custom **Laravel 13 PHP** REST API exposes **35 versioned `/api/v1` endpoints** secured with **Laravel Sanctum** tokens, ownership policies, and administrator RBAC middleware, connected live to a cloud-hosted **Supabase PostgreSQL** database with Row Level Security (RLS) enabled across all 17 tables while maintaining full SQL portability with MySQL.
* **Robust Online and Offline Data Synchronisation:** A **10-table local SQLite database** (`cinetrack_v1.db`), optimistic local writes using UUID v4 `local_id` identifiers, an ordered FIFO `sync_queue` outbox with dynamic `{server_id}` dependency resolution, HTTP `409` Last-Write-Wins conflict handling, and incremental `/api/v1/sync/pull` delta updates with soft-delete tombstones enable uninterrupted offline usability.
* **Polished Cinema UI and Custom Components:** Across **eight independent functional screens** (plus two sub-screens and two authentication screens), CineTrack applies Material Design 3 principles using a distraction-free matte monochrome palette (`#09090B` / `#121216`) with disciplined crimson (`#E50914`) and gold (`#F5B400`) accents, custom monochrome app iconography, and purpose-built reusable widgets led by the gesture-driven half-star `StarRatingInput`.
* **Verification and Software Engineering Quality:** Ten structured end-to-end manual test cases (`TC-01`–`TC-10`), 10 passing PHPUnit API feature tests (91 assertions), 4 passing Flutter SQLite/widget tests, 0 Dart static analyzer warnings, and a clean, modular public GitHub repository confirm production-minded execution.

---

## 10.2 Critical Evaluation and Future Enhancements

### Key Strengths
1. **True Offline Write Support:** Unlike basic apps that only cache read-only JSON responses, CineTrack supports genuine offline CRUD mutations—including chained dependent actions such as creating a custom list offline and immediately assigning movies to it.
2. **Cross-Database Portability and Security:** Refactoring queries to ANSI SQL enabled seamless migration from local MySQL to managed cloud Supabase PostgreSQL with zero regressions across the automated test suite and zero RLS security advisories.
3. **Thoughtful Domain-Specific UX:** Features such as blank-start required half-star rating selection (`0.5–5.0`), dynamic 2×2 poster mosaics, personal viewing analytics (`fl_chart`), and movie-grouped admin review moderation directly serve real cinema-tracking workflows.

### Current Limitations
1. **Backend Hosting Dependency for Standalone APK Demos:** While the PostgreSQL database is hosted in the cloud on Supabase, deploying the Laravel PHP API itself onto a public HTTPS host (such as Render or Railway) is required for external reviewers to run the Release APK outside a local network without running `php artisan serve`.
2. **External Metadata and Media Discovery:** The curated catalogue currently contains 60 seeded films with static poster URLs rather than live automated ingestion from an external cinema database API.
3. **Single-Account Offline Cache Scope:** Local SQLite tables are cleared upon sign-out and scoped to the active authenticated member session rather than maintaining simultaneous multi-account offline profiles on one device.

### Future Enhancements
* **Automated Cloud CI/CD & Live API Deployment:** Containerise `backend/` via Docker and add GitHub Actions workflows to run PHPUnit, `flutter analyze`, `flutter test`, and signed Release APK builds automatically on every push.
* **External Film Metadata Integration:** Integrate TMDB API lookups inside the Curator Studio's `MovieEditorScreen` so administrators can autofill cast, synopsis, trailers, and high-resolution posters with a single title search.
* **Social & Collaborative Features:** Introduce followable user profiles, shareable public collection links, and release-date reminder notifications via Firebase Cloud Messaging (FCM).

---

## 10.3 References (Harvard Format)

Conventional Commits (2023) *Conventional Commits 1.0.0 Specification*. Available at: https://www.conventionalcommits.org/en/v1.0.0/ (Accessed: 19 December 2026).

Dart Team (2026) *Dart Language Documentation*. Google. Available at: https://dart.dev/guides (Accessed: 18 December 2026).

Dio Contributors (2026) *Dio – Powerful HTTP Networking Package for Dart/Flutter*. pub.dev. Available at: https://pub.dev/packages/dio (Accessed: 18 December 2026).

FL Chart Contributors (2026) *fl_chart – Highly Customisable Flutter Chart Library*. pub.dev. Available at: https://pub.dev/packages/fl_chart (Accessed: 18 December 2026).

Flutter Team (2026a) *App Architecture Guide and MVVM Recommendations*. Google. Available at: https://docs.flutter.dev/app-architecture (Accessed: 17 December 2026).

Flutter Team (2026b) *go_router – Declarative Routing Package for Flutter*. pub.dev. Available at: https://pub.dev/packages/go_router (Accessed: 17 December 2026).

Flutter Community (2026) *connectivity_plus – Network Connectivity Plugin for Flutter*. pub.dev. Available at: https://pub.dev/packages/connectivity_plus (Accessed: 18 December 2026).

Google (2025) *Material Design 3 Guidelines*. Available at: https://m3.material.io/ (Accessed: 17 December 2026).

Laravel LLC (2026a) *Laravel 13.x Documentation – Eloquent ORM, Validation, and Policies*. Available at: https://laravel.com/docs (Accessed: 19 December 2026).

Laravel LLC (2026b) *Laravel Sanctum – Lightweight API Token Authentication*. Available at: https://laravel.com/docs/sanctum (Accessed: 19 December 2026).

PHPUnit Contributors (2026) *PHPUnit 12 Manual – Feature and Integration Testing for PHP*. Available at: https://docs.phpunit.de/ (Accessed: 19 December 2026).

Rousselet, R. (2026) *Riverpod – Reactive Caching and Data-Binding Framework for Flutter*. Available at: https://riverpod.dev/ (Accessed: 17 December 2026).

Supabase Inc. (2026) *Supabase Documentation – Managed PostgreSQL, Connection Pooling, and Row Level Security*. Available at: https://supabase.com/docs (Accessed: 19 December 2026).

Tekartik (2026) *sqflite & sqflite_common_ffi_web – SQLite Plugin for Flutter*. pub.dev. Available at: https://pub.dev/packages/sqflite (Accessed: 18 December 2026).

---

# Appendices

## Appendix A – Demonstration Video
* **Google Drive Link (Anyone with the link – Viewer):** `[Insert Google Drive Demonstration Video Link Here]`
* **Contents:** End-to-end walkthrough of CineTrack showing authentication, Home & Explore discovery, Watchlist CRUD, half-star reviewing (`0.5–5.0`), Custom Lists 2×2 mosaics, Offline Mode + automatic FIFO synchronisation, Profile analytics chart, and Curator Studio administration.

---

## Appendix B – Release APK
* **Google Drive Link (Anyone with the link – Viewer):** `[Insert Google Drive Release APK Link Here]`
* **Build Command Used:** `flutter build apk --release`
* **Artifact File:** `mobile/build/app/outputs/flutter-apk/app-release.apk`

---

## Appendix C – Source Code Repository
* **Public GitHub Repository Link:** https://github.com/RahmanRizvi/CineTrack
* **Branch:** `main` (containing complete `backend/`, `mobile/`, `docs/`, and `README.md` with `.env` excluded)

---

## Appendix D – Final Presentation
* **Google Drive Link (Anyone with the link – Viewer):** `[Insert Google Drive Presentation Slides Link Here]`
* **10-Minute Presentation Outline:**
  1. *Minutes 0:00–1:30:* Problem Statement, Project Idea & Unique Features
  2. *Minutes 1:30–3:00:* Main Functionalities & UI/UX Design Walkthrough
  3. *Minutes 3:00–5:30:* Technical Implementation (MVVM + Riverpod, Laravel Sanctum REST API, Supabase PostgreSQL, Offline SQLite FIFO Sync & Third-Party Libraries)
  4. *Minutes 5:30–8:00:* Live Mobile Application Demo (Online CRUD + Offline Queue & Auto-Sync + Curator Studio)
  5. *Minutes 8:00–10:00:* Focused Code Walkthrough (`WatchlistViewModel`, `SyncManager`, `ReviewController`, `StarRatingInput`) & Conclusion

---

## Appendix E – Additional Evidence
Attach the following supporting screenshots cleanly in this appendix before exporting your final PDF:
1. **Figure E.1:** Terminal output of Laravel PHPUnit API test suite (`10 passed, 91 assertions`).
2. **Figure E.2:** Terminal output of `flutter test -r expanded` (`4 passed`) and `flutter analyze` (`No issues found!`).
3. **Figure E.3:** Cloud Supabase PostgreSQL Table Editor (`public` schema — 17 tables) and Security Advisor (`0` security advisories / RLS enabled).
4. **Figure E.4:** GitHub Commits history (`https://github.com/RahmanRizvi/CineTrack/commits/main`) and `git log --graph --oneline --decorate`.
5. **Figure E.5:** Additional high-resolution screenshots of Light Theme mode and Offline Mode banner in action.
