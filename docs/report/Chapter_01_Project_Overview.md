# Formatting Reference (Apply in Word / Google Docs / PDF Export)
- **Font Family:** Times New Roman throughout the entire document
- **Main Chapter Headings (H1):** 16 pt, Bold
- **Subheadings (H2 / H3):** 14 pt, Bold (12 pt Bold Italic for H3 if needed)
- **Body Text:** 11 pt, Regular, Justified alignment, 1.15–1.5 line spacing
- **Table & Figure Captions:** 10 pt, Italic/Bold, numbered sequentially per chapter (e.g., *Table 1.1*, *Figure 2.1*)
- **Page Numbers:** Bottom-right or bottom-centre on all pages after the Cover Page (Roman numerals *i, ii* for front matter; Arabic numerals *1, 2, 3…* from Chapter 1 onward)

---

# COVER PAGE

**[University Name / Logo]**  
**[Faculty / School of Computing]**  

<br>

## **CineTrack – Movie & Entertainment Management Application**
### **Technical Report and Implementation Documentation**

<br>

**Module Code & Title:** [Insert Module Code and Module Name]  
**Project Category:** Entertainment and Lifestyle  
**Student Name:** [Insert Full Name]  
**Student ID:** [Insert Student ID]  
**Supervisor / Module Leader:** [Insert Supervisor Name]  
**Submission Date:** [Insert Submission Date]  

<br>

*Submitted in partial fulfilment of the requirements for the undergraduate coursework assessment.*

---

# TABLE OF CONTENTS

- **List of Figures** .......................................................................................................... ii
- **List of Tables** ............................................................................................................ iii
- **Chapter 1: Project Overview and Application Features** ........................................... 1
  - 1.1 Introduction and Domain Background ................................................................... 1
  - 1.2 Problem Statement and Motivation ...................................................................... 2
  - 1.3 Aim and Objectives ............................................................................................. 3
  - 1.4 Uniqueness, Creativity, and System Scope ......................................................... 4
  - 1.5 Target Users and User Roles ............................................................................... 5
  - 1.6 Core Application Features and Functional Screens ............................................. 6
  - 1.7 Alignment with Core Coursework Requirements .................................................. 9
- **Chapter 2: Application Architecture and State Management** ................................. [TBD]
- **Chapter 3: Online and Offline Implementation** ....................................................... [TBD]
- **Chapter 4: Backend Integration, Database Design, and API Implementation** ......... [TBD]
- **Chapter 5: Third-Party Libraries and Tools** ............................................................ [TBD]
- **Chapter 6: UI/UX Design, Navigation, and Custom Components** ............................ [TBD]
- **Chapter 7: Testing and Quality Assurance** ............................................................. [TBD]
- **Chapter 8: Development Issues, Errors, and Fixes** ................................................ [TBD]
- **Chapter 9: Version Control and Progressive Development** .................................... [TBD]
- **Chapter 10: Conclusion, Critical Evaluation, and References** ................................. [TBD]
- **Appendices** ............................................................................................................... [TBD]
  - Appendix A – Demonstration Video (Google Drive Link)
  - Appendix B – Release APK (Google Drive Link)
  - Appendix C – Source Code Repository (GitHub / GitLab / Bitbucket Link)
  - Appendix D – Final Presentation (Google Drive Link)
  - Appendix E – Additional Evidence

---

# Chapter 1: Project Overview and Application Features

## 1.1 Introduction and Domain Background

Digital entertainment consumption has expanded rapidly over the past decade, driven by the proliferation of subscription video-on-demand (SVOD) platforms, digital storefronts, and theatrical releases. While audiences now have unprecedented access to films across multiple genres and eras, managing personal viewing habits across fragmented ecosystems has become increasingly cumbersome. Users frequently maintain scattered watchlists across separate streaming applications, record film recommendations in unstructured note-taking tools, or rely on passive catalogue websites that require continuous Internet connectivity to function.

**CineTrack – Movie & Entertainment Management Application** is a cross-platform mobile application developed within the *Entertainment and Lifestyle* domain using **Flutter** and **Dart**, integrated with a custom **Laravel PHP** RESTful backend API and a cloud-hosted **Supabase PostgreSQL** relational database (with full portability to MySQL for local development and automated testing). Designed around an offline-first architecture powered by local **SQLite** persistence, CineTrack serves as a unified, personal cinema companion that enables film enthusiasts to discover curated movies, organise personal watchlists and thematic film lists, publish granular half-star reviews, and analyse their viewing patterns—even when travelling or operating without network connectivity.

In addition to member-facing entertainment workflows, CineTrack incorporates **Role-Based Access Control (RBAC)** through a dedicated **Curator Studio** restricted to administrator accounts. This dual-role design demonstrates complete full-stack engineering across authentication, relational data modelling, CRUD lifecycle management, offline-to-online synchronisation, and responsive Material Design 3 user experience.

---

## 1.2 Problem Statement and Motivation

Despite the popularity of commercial movie databases and streaming apps, everyday film viewers face four recurring practical limitations:

1. **Fragmented Watchlist Management:** Viewers commonly subscribe to several streaming services simultaneously. Each platform isolates its own "My List" feature, leaving users without a single, platform-independent space to track films they intend to watch, mark films as watched, prioritise titles, and log personal viewing notes.
2. **Poor Offline Reliability:** Most mainstream movie discovery applications become unusable or display blank error screens during flights, underground commutes, or areas with unstable mobile coverage. Users cannot consult their saved watchlists, browse previously loaded catalogues, or draft reviews offline with confidence that their changes will synchronise automatically once connectivity returns.
3. **Coarse Rating Granularity and Generic Interfaces:** Many entry-level movie trackers restrict ratings to basic integer values (1 to 5), failing to capture nuanced viewer opinions (such as 3.5 or 4.5 stars). Furthermore, cluttered interfaces overloaded with promotional banners distract from focused personal film logging.
4. **Lack of Personal Viewing Insights:** Casual film enthusiasts rarely receive structured feedback on their own watching behaviour—such as total hours watched, average rating given, preferred genres, or month-by-month viewing trends—without exporting data manually into spreadsheets.

CineTrack directly addresses these shortcomings by combining a focused, cinema-grade dark interface with local SQLite caching, an automatic offline mutation outbox, half-star interactive reviewing, custom poster-mosaic collections, and real-time personal viewing analytics.

---

## 1.3 Aim and Objectives

### Project Aim
To design, implement, test, and document a robust, offline-capable Flutter mobile application (**CineTrack**) integrated with a secure RESTful backend API and relational cloud database, enabling users to discover, track, review, organise, and analyse their film consumption seamlessly across online and offline environments.

### Project Objectives
Aligned directly with the module's learning outcomes (LO1, LO4, and LO5), the specific objectives of the project are:

1. **Architect a Maintainable Mobile Application (LO1):** Implement a clean **Model–View–ViewModel (MVVM)** architecture combined with **Riverpod 3** reactive state management to enforce clear separation between UI presentation, business logic, state notifiers, and data repositories.
2. **Deliver Full-Stack Backend Integration and Complete CRUD Operations (LO1):** Build a versioned **Laravel RESTful API (`/api/v1`)** protected by **Laravel Sanctum** bearer-token authentication and connected to a cloud **Supabase PostgreSQL** database, supporting validated Create, Read, Update, and Delete (CRUD) operations across movies, watchlists, reviews, custom collections, user profiles, and administrative moderation.
3. **Engineer Reliable Offline-First Synchronisation (LO1):** Integrate local **SQLite** storage with an ordered FIFO `sync_queue` outbox, temporary local ID dependency resolution, delta pull synchronisation (`/api/v1/sync/pull`), Last-Write-Wins (LWW) conflict detection, and graceful network error handling.
4. **Craft a Polished, Accessible Mobile UI with Custom Components (LO4):** Design an intuitive, responsive dark-mode interface adhering to **Material Design 3** principles for Android and iOS, featuring meaningful custom-developed reusable Flutter widgets (including a gesture-driven half-star `StarRatingInput`, `MoviePosterCard`, `CinemaAppBar`, `OfflineSyncBanner`, and shimmer loading skeletons).
5. **Verify Quality Through Systematic Testing and Engineering Practices (LO1, LO5):** Validate backend API endpoints, SQLite offline workflows, and UI widgets through automated PHPUnit and Flutter tests alongside structured manual test cases, supported by progressive Git version control, a signed Release APK, and comprehensive technical documentation.

---

## 1.4 Uniqueness, Creativity, and System Scope

Rather than implementing a generic static movie list viewer, CineTrack introduces several distinctive, realistically scoped features tailored specifically to film enthusiasts and curators:

* **Precision Half-Star Interactive Rating System (`0.5` to `5.0`):** Unlike conventional whole-number star pickers, CineTrack implements a custom `StarRatingInput` widget supporting both left/right-half tapping, continuous horizontal drag gestures, and fine-grained `−0.5` / `+0.5` stepper controls. New reviews intentionally start blank (unrated) and enforce mandatory rating validation on both client and server (`DECIMAL(2,1)` column in PostgreSQL/MySQL), preventing accidental default ratings.
* **Offline-First FIFO Outbox with Chained Dependency Resolution:** Users can add, update, or remove watchlist entries, author or edit reviews, and create custom movie collections completely offline. If a user creates a new custom collection offline and immediately adds movies to it before reconnecting, CineTrack records a temporary negative local ID and dynamically substitutes the confirmed `{server_id}` placeholder during FIFO replay—preserving relational integrity without data loss.
* **Personal Cinema Analytics Dashboard:** CineTrack aggregates each member's watch history server-side (`UserStatsService`) and renders visual KPI metrics—films watched, total hours watched, active watchlist count, average rating, top genre breakdown bars, and a 6-month viewing activity bar chart powered by `fl_chart`.
* **2×2 Poster-Mosaic Custom Collections:** Beyond a standard "To Watch / Watched" list, users can curate thematic collections (for example, *Weekend Sci-Fi Marathon* or *Mind-Bending Thrillers*). Each collection dynamically composes a 2×2 poster collage thumbnail from its member films.
* **Role-Gated Curator Studio with Movie-Grouped Moderation:** Administrator accounts unlock an integrated in-app management workspace featuring a dedicated full-screen Movie Editor with live poster URL preview and genre chip selection, alongside a Reviews Moderation view that groups all community reviews by film inside expandable accordion cards for rapid auditing.
* **Distraction-Free Monochrome Cinema Aesthetic:** Guided by authentic cinema-room ergonomics, the application employs a flat matte obsidian palette (`#09090B` canvas, `#121216` surfaces) with a single disciplined crimson call-to-action accent (`#E50914`), gold rating highlights (`#F5B400`), custom cinema iconography, and a bundled obsidian film-reel fallback poster whenever artwork is unavailable or offline.

### System Scope and Boundaries
CineTrack is purposefully scoped to ensure complete, stable, end-to-end delivery within an undergraduate coursework timeframe:
* **In Scope:** User registration, login, and profile management; 60 curated movies across 12 genres with theatrical posters; search, multi-criteria filtering, sorting, and pagination; Watchlist & Watch Log CRUD (status, priority, favourites, notes); half-star Reviews & Ratings CRUD with real-time aggregate score recalculation; Custom Collections CRUD and film assignment; personal viewing analytics; offline SQLite caching and automatic background synchronisation; and administrator catalog/review moderation.
* **Out of Scope:** Video file hosting or copyrighted movie streaming playback, third-party payment processing, real-time chat messaging, and push notification marketing campaigns.

---

## 1.5 Target Users and User Roles

CineTrack serves two distinct user roles enforced securely on the backend via Laravel Sanctum token authentication, route middleware (`EnsureUserIsAdmin`), and model-level ownership policies (`WatchlistItemPolicy`, `ReviewPolicy`, `MovieCollectionPolicy`). Table 1.1 summarises each role's responsibilities and access scope.

*Table 1.1: CineTrack User Roles and Permissions Summary*

| User Role | Target Persona | Key Permissions and Capabilities |
| :--- | :--- | :--- |
| **Standard Member (`user`)** | Everyday film enthusiasts, students, and cinephiles tracking personal viewing habits | Register and authenticate securely; browse Home spotlight and Explore catalogue; search, filter, and sort films; perform full CRUD on their own Watchlist items, half-star Reviews, and Custom Collections; view personal viewing statistics; edit profile bio and theme preferences; operate seamlessly offline with automatic sync. |
| **Administrator / Curator (`admin`)** | Platform content curators and moderators maintaining catalogue quality | Inherits all Standard Member capabilities, plus role-gated access to the **Curator Studio**: create, update, and soft-delete movies in the global catalogue (`MovieEditorScreen`); manage genre metadata; inspect community reviews grouped by film; and remove inappropriate reviews with automatic rating recalculation. |

---

## 1.6 Core Application Features and Functional Screens

The coursework specification mandates a minimum of **five independent functional screens**, excluding user login and registration. CineTrack delivers **eight independent functional screens** (plus two dedicated sub-screens: *Collection Detail* and *Movie Editor*), in addition to dedicated *Login* and *Registration* authentication screens. Every screen is connected to live backend API endpoints and backed by Riverpod state management.

*Table 1.2: Summary of CineTrack Application Screens, Functionalities, and CRUD Coverage*

| # | Screen Name | Type | Core Functionalities | CRUD & Offline Support |
| :-: | :--- | :--- | :--- | :--- |
| A1 | **Login Screen** (`LoginScreen`) | Auth (Excluded from minimum count) | Full-bleed cinema poster-wall layout, email/password form validation, password visibility toggle, "Remember Me" session option, and Sanctum token persistence via secure storage. | **Create** session token (`POST /auth/login`); cached session restoration offline. |
| A2 | **Registration Screen** (`RegisterScreen`) | Auth (Excluded from minimum count) | New member onboarding with name, email, password, and password confirmation validation, server-side uniqueness checks, and automatic sign-in. | **Create** user account (`POST /auth/register`). |
| 1 | **Home Dashboard** (`HomeScreen`) | Independent Functional Screen | Auto-sliding Hero Spotlight carousel, horizontal genre quick-filter pills, personalised *Up Next* watchlist rail, *Top 10 Rated* ranked film carousel, and *Recently Added* strip. | **Read** home feed (`GET /movies/home`); full offline fallback from SQLite cache. |
| 2 | **Explore Movies & Genres** (`CatalogScreen`) | Independent Functional Screen | Debounced live search across titles, directors, and cast; quick-filter chips (*Critics Choice 4.5+*, *2020 & Newer*, *Fresh Arrivals*); 12 genre filter pills; Grid vs. Editorial List toggle; Filter & Sort bottom sheet; infinite pagination. | **Read** filtered/paginated catalogue (`GET /movies`, `GET /genres`); offline SQLite search & filtering. |
| 3 | **Movie Details & Reviews** (`MovieDetailScreen`) | Independent Functional Screen | Collapsing cinema backdrop hero, poster, gold aggregate rating badge, synopsis, director/cast metadata, Watchlist/Favourite/Collection action dock, community reviews list, and interactive half-star review modal. | **Read** movie & reviews; **Create/Update** watchlist status, collection membership, and user review (`POST/PUT`); offline write queueing. |
| 4 | **My Watchlist & Watch Log** (`WatchlistScreen`) | Independent Functional Screen | Segmented *To Watch*, *Watched*, and *Favourites* tabs with live counters; priority badges; one-tap toggle between To Watch and Watched; favourite toggle; personal note editing; item removal. | **Create, Read, Update, Delete** watchlist items (`GET/POST/PUT/DELETE /watchlist`); full offline CRUD + FIFO sync. |
| 5 | **Custom Lists & Collection Detail** (`CollectionsScreen` & `CollectionDetailScreen`) | Independent Functional Screen (+ Sub-screen) | Create, rename, and delete thematic movie lists; 2×2 poster mosaic cards; quick-idea suggestion chips; dedicated detail screen to browse, add, or remove films from a list. | **Create, Read, Update, Delete** collections & movie memberships (`GET/POST/PUT/DELETE /collections`); offline creation with `{server_id}` replay. |
| 6 | **My Ratings & Reviews** (`MyReviewsScreen`) | Independent Functional Screen | Personal review journal filterable by star rating (All, 5★ to 1★); displays poster thumbnails, half-star rating displays, headlines, comments, and timestamps; inline half-star edit sheet and confirmation delete dialog. | **Read, Update, Delete** user reviews (`GET /my-reviews`, `PUT/DELETE /reviews/{id}`); offline update/delete queue. |
| 7 | **Profile, Insights & Settings** (`InsightsProfileScreen`) | Independent Functional Screen | Member profile card with inline bio/name editor; 2×2 KPI analytics grid (Films Watched, Hours Watched, Watchlist Count, Average Rating); 6-month `fl_chart` viewing bar chart; Top Genres distribution; manual Library Sync & pending-queue indicator; Dark/Light theme toggle; Curator Studio entry (admin only); Logout. | **Read & Update** profile (`GET/PUT /profile`, `GET /profile/stats`); trigger manual delta sync (`GET /sync/pull`). |
| 8 | **Curator Studio & Movie Editor** (`AdminScreen` & `MovieEditorScreen`) | Independent Functional Screen (+ Sub-screen, Admin Only) | Role-gated administration hub with two tabs: **Catalog** (search, add, edit, and delete films via full-screen `MovieEditorScreen` with live poster preview and multi-genre chips) and **Reviews** (all community reviews grouped by movie in expandable accordion cards with instant search and moderation delete). | **Create, Read, Update, Delete** catalogue movies (`POST/PUT/DELETE /admin/movies`) and **Read/Delete** moderated reviews (`GET/DELETE /admin/reviews`). |

---

## 1.7 Alignment with Core Coursework Requirements

Table 1.3 demonstrates how CineTrack directly satisfies every mandatory core application requirement stipulated in the coursework brief.

*Table 1.3: Mapping of Coursework Brief Requirements to CineTrack Implementation*

| Coursework Requirement | CineTrack Implementation Evidence |
| :--- | :--- |
| **Flutter Framework & Dart** | Built entirely using **Flutter 3.47** and **Dart 3.13**, targeting Android (Release APK), iOS, macOS, and Web from a single clean codebase. |
| **Backend Integration** | Custom **Laravel 13 PHP** REST API exposing **35 versioned `/api/v1` endpoints** secured with **Laravel Sanctum** and connected to a live cloud **Supabase PostgreSQL** database with Row Level Security (RLS) enabled. |
| **Offline Capability** | Local **10-table SQLite** cache (`sqflite` / `sqflite_common_ffi_web`), persistent FIFO `sync_queue` outbox, automatic connectivity detection (`connectivity_plus`), delta pull synchronisation, and Last-Write-Wins conflict resolution. |
| **Minimum 5 Independent Screens** | **8 independent functional screens** (plus 2 sub-screens), excluding the Login and Registration screens (detailed in Table 1.2). |
| **Complete CRUD Operations** | Full HTTP `GET`, `POST`, `PUT`, and `DELETE` CRUD implemented with client-side and server-side validation across Watchlists, Reviews, Custom Collections, User Profiles, and Admin Movie/Review management. |
| **Custom Reusable Components** | Multiple purpose-built Flutter components in `shared_widgets.dart`, notably `StarRatingInput` (gesture + half-star picker), `StarRatingDisplay`, `MoviePosterCard` (hover/press animation), `CinemaAppBar`, `OfflineSyncBanner`, `PendingSyncBadge`, and custom shimmer skeletons. |
| **State Management & Architecture** | Structured **MVVM** architecture with **Riverpod 3** (`Notifier` / `AsyncNotifier` providers) and declarative **GoRouter** navigation separating Views, ViewModels, Repositories, and Services cleanly. |

---

## 1.8 Summary

This chapter established the domain context, problem motivation, project objectives, distinctive creative features, user roles, and functional scope of **CineTrack**. By pairing an 8-screen cinema management experience with precision half-star reviewing, personal viewing analytics, role-based curation, and offline-first SQLite synchronisation backed by Laravel and Supabase PostgreSQL, CineTrack satisfies and exceeds the coursework functional baseline. Chapter 2 details the software architecture, folder organisation, and Riverpod state-management design that underpin these features.
