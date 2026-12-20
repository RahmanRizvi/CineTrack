# Chapter 6: UI/UX Design, Navigation, and Custom Components

## 6.1 Design Philosophy and Material Design 3 Principles

CineTrack's interface was designed around a **distraction-free monochrome cinema aesthetic** built on **Material Design 3 (`useMaterial3: true`)** with cross-platform responsiveness for Android and iOS. Because movie posters and theatrical backdrops already carry rich, saturated colours, using loud gradients or multi-coloured interface chrome creates visual clutter. Instead, CineTrack adopts a flat matte obsidian dark theme by default (paired with a clean high-contrast light theme toggle in Profile settings), allowing film artwork, gold ratings, and primary actions to command immediate focus.

Key usability and platform guidelines applied across all screens include:
* **Visual Hierarchy & Low-Glare Contrast:** Matte black backgrounds (`#09090B`) paired with flat charcoal cards (`#121216`) separated by crisp `1 px` hairline borders (`#23232A`) reduce eye strain during evening use while keeping every section clearly delineated.
* **Touch Ergonomics & Accessibility:** All primary buttons enforce a minimum `48 dp` height (`Size(0, 48)`), consistent rounded corners (`10–16 px`), readable body sizes, and `FontFeature.tabularFigures()` on numerical ratings and counters so columns align cleanly without jitter.
* **Graceful State Feedback:** Every asynchronous view renders dedicated shimmer loading skeletons (`HomeFeedSkeleton`, `PosterGridSkeleton`, `ListItemsSkeleton`), clear empty states with action hints (`EmptyStateView`), retryable error views (`ErrorRetryView`), and a persistent `OfflineSyncBanner` whenever connectivity drops.
* **Custom Cinema Branding & Reliable Imagery:** A custom monochrome film-camera emblem (`app_logo.png`) was packaged into all 32 platform icon slots (Android adaptive mipmaps, iOS AppIcons, macOS AppIcons, and Web PWA icons). Authentication screens feature a dark cinema poster-wall backdrop (`cinema_wall_bg.jpg`), and any film with a missing or unreachable poster gracefully displays a bundled obsidian 35mm film-reel placeholder (`default_movie_poster.jpg`)—eliminating broken image icons.

---

## 6.2 Colour Scheme and Design Tokens

Table 6.1 documents the exact colour palette implemented in `mobile/lib/core/theme/app_theme.dart` and explains the psychological and functional rationale behind each choice.

*Table 6.1: CineTrack Design System Colour Palette and Rationale (`app_theme.dart`)*

| Token Name | Hex Code | Usage in CineTrack | Design Rationale |
| :--- | :--- | :--- | :--- |
| **Dark Canvas** (`darkCanvas`) | `#09090B` | Main scaffold background and flat bottom navigation bar | Deep matte obsidian eliminates screen glare and frames colourful theatrical posters like a cinema auditorium. |
| **Dark Card Surface** (`darkCard`) | `#121216` | Movie list rows, review cards, analytics KPI tiles, modal sheets | Subtle tonal lift separates cards cleanly without heavy drop shadows or distracting gradients. |
| **Input Surface** (`darkSurfaceHigh`) | `#18181D` | Search inputs, form text fields, filter chips | Visually signals interactive input fields and distinguishes them from passive card surfaces. |
| **Hairline Border** (`darkBorder`) | `#23232A` | `1 px` borders on cards, dividers, and filter chips | Provides crisp geometric precision in flat monochrome dark mode. |
| **Action Crimson** (`primarySeed`) | `#E50914` | Primary CTA buttons (Sign In, Submit Review, Add Movie), Top-10 rank badges, active tab indicators | Disciplined, iconic cinema-red accent reserved strictly for high-priority actions so users spot CTAs instantly. |
| **Rating Gold** (`goldAccent`) | `#F5B400` | `StarRatingInput`, `StarRatingDisplay`, poster rating pills | Universally recognised visual cue for film ratings, creating immediate scannability across grids and reviews. |
| **Neutral Secondary** (`cobaltAccent`) | `#A1A1AA` | Metadata subtitles (year, runtime, director, timestamps) | Establishes clear typographic hierarchy between primary titles (`#FFFFFF`) and supporting metadata. |
| **Light Mode Canvas & Cards** | `#FAFAFA` / `#FFFFFF` | Light theme scaffold and bordered white cards (`#E4E4E7`) | Ensures high daylight legibility for users who switch themes via the Profile screen toggle. |

---

## 6.3 Navigation Architecture and User Flow

Navigation is managed declaratively using **GoRouter (`mobile/lib/core/routing/app_router.dart`)**. Once authenticated, members land inside a persistent 5-tab `StatefulShellRoute` (*Home*, *Explore*, *Watchlist*, *Lists*, and *Profile*) that preserves each tab's scroll position and navigation stack independently. Unauthenticated users are automatically redirected to `/login`, while non-administrator accounts attempting to reach `/admin` are redirected safely back to `/home`.

Figure 6.1 illustrates the complete screen navigation map and route guards.

```mermaid
flowchart TD
    classDef auth fill:#FEFCE8,stroke:#A16207,stroke-width:1.5px,color:#713F12
    classDef tab fill:#EFF6FF,stroke:#1D4ED8,stroke-width:1.5px,color:#1E3A8A
    classDef detail fill:#F0FDF4,stroke:#15803D,stroke-width:1.5px,color:#14532D
    classDef admin fill:#FDF2F8,stroke:#BE185D,stroke-width:1.5px,color:#831843
    classDef guard fill:#F3F4F6,stroke:#1F2937,stroke-width:1.5px,color:#111827

    START(["App Launch<br/>Check Sanctum Token"]):::guard
    LOGIN["Login Screen (/login)"]:::auth
    REG["Register Screen (/register)"]:::auth

    SHELL["5-Tab Persistent Bottom Navigation<br/>(StatefulShellRoute)"]:::guard

    T1["Tab 1: Home Dashboard<br/>(/home)"]:::tab
    T2["Tab 2: Explore Movies<br/>(/explore)"]:::tab
    T3["Tab 3: My Watchlist<br/>(/watchlist)"]:::tab
    T4["Tab 4: Custom Lists<br/>(/lists)"]:::tab
    T5["Tab 5: Profile & Insights<br/>(/profile)"]:::tab

    DETAIL["Movie Detail Screen<br/>(/movie/:id)<br/>+ Half-Star Review Sheet"]:::detail
    LIST_DET["Collection Detail Screen<br/>(/lists/:id)"]:::detail
    MY_REV["My Ratings & Reviews<br/>(/my-reviews)"]:::detail

    ROLE{"Role == 'admin'?"}:::guard
    ADMIN["Curator Studio (/admin)<br/>Catalog Tab & Grouped Reviews Tab"]:::admin
    EDITOR["Movie Editor Screen<br/>(Add / Edit Film + Live Preview)"]:::admin

    START -->|"No Token"| LOGIN
    LOGIN <--> REG
    LOGIN -->|"Authenticated"| SHELL
    START -->|"Valid Token / Offline Cache"| SHELL

    SHELL --> T1
    SHELL --> T2
    SHELL --> T3
    SHELL --> T4
    SHELL --> T5

    T1 --> DETAIL
    T2 --> DETAIL
    T3 --> DETAIL
    T4 --> LIST_DET --> DETAIL
    T5 --> MY_REV --> DETAIL
    T5 --> ROLE
    ROLE -->|"Yes"| ADMIN --> EDITOR
    ROLE -->|"No (Guard Redirect)"| T1
```

*Figure 6.1: CineTrack Declarative Navigation Flow and Role-Based Route Guards (`app_router.dart`).*

---

## 6.4 Wireframes of Core Application Screens

Before final implementation, low-fidelity structural wireframes were designed to establish clear visual hierarchy, thumb-reachable navigation, and consistent top bars (`CinemaAppBar`) across mobile viewports. Figure 6.2 illustrates the core structural wireframes for the Home Dashboard, Explore Movies, Movie Detail with Half-Star Review Sheet, and Watchlist screens.

```text
+---------------------------+  +---------------------------+  +---------------------------+
| [Logo] CineTrack   [Sync] |  | Explore Movies  [Grid][=] |  | <-  [Backdrop Hero]  [♥]  |
+---------------------------+  +---------------------------+  |  +------+  Inception      |
| +-----------------------+ |  | [Q Search titles, cast..] |  |  |Poster|  2010 • 148m    |
| |   HERO SPOTLIGHT      | |  | [4.5+ ★] [2020+] [Fresh]  |  |  +------+  ★ 4.8 (12)     |
| |   Interstellar (2014) | |  | (All)(Action)(Sci-Fi)...  |  +---------------------------+
| |   [Details] [+ List]  | |  +---------------------------+  | [+Watchlist] [List] [Rate]|
| +-----------------------+ |  | +---------+   +---------+ |  +---------------------------+
| (Action)(Sci-Fi)(Drama).. |  | |  ★ 5.0  |   |  ★ 4.8  | |  | Synopsis                  |
|                           |  | | Poster  |   | Poster  | |  | Director • Cast           |
| Up Next             See > |  | |  2:3    |   |  2:3    | |  +---------------------------+
| [Card] [Card] [Card]      |  | +---------+   +---------+ |  | Community Reviews  [Write]|
|                           |  | Inception     Blade Run.  |  | +-----------------------+ |
| Top 10 Rated        See > |  | 2010 • Sci-Fi 2017 • Sci  |  | | YOUR RATING *  [4.5★] | |
| [#1]   [#2]   [#3]        |  |                           |  | | [★][★][★][★][⯪]       | |
+---------------------------+  +---------------------------+  | | [-0.5]  4.5  [+0.5]   | |
| Home Expl Watch Lists Pro |  | Home Expl Watch Lists Pro |  | | [Submit Review CTA]   | |
+---------------------------+  +---------------------------+  +---------------------------+
     (a) Home Dashboard             (b) Explore Movies          (c) Movie Detail & Rating
```

*Figure 6.2: Low-Fidelity Wireframes Establishing Layout Structure for (a) Home Dashboard, (b) Explore Catalogue, and (c) Movie Details with Half-Star Rating Sheet.*

---

## 6.5 Custom Reusable UI Components (`shared_widgets.dart`)

To ensure visual consistency, reduce code duplication, and satisfy the coursework's custom-component requirement, CineTrack implements a library of purpose-built reusable Flutter components inside `mobile/lib/core/widgets/shared_widgets.dart`. Table 6.2 summarises these custom widgets.

*Table 6.2: Custom-Developed Reusable UI Components in CineTrack (`shared_widgets.dart`)*

| Component Name | Type | Description & Reuse Scope |
| :--- | :--- | :--- |
| **`StarRatingInput`** *(Signature Custom Control)* | Interactive Gesture Widget | Custom half-star (`0.5–5.0`) rating selector supporting left/right-half tap, horizontal drag-sliding, `−0.5`/`+0.5` stepper chips, 10 descriptive cinema labels (*Unwatchable* to *Masterpiece*), blank-start mandatory validation, and inline error highlighting. Used on Movie Detail and My Reviews edit sheets. |
| **`StarRatingDisplay`** | Custom Visual Indicator | Renders full (`star_rounded`), half (`star_half_rounded`), and empty (`star_outline_rounded`) gold stars alongside tabular numeric labels across reviews and movie cards. |
| **`MoviePosterCard`** | Interactive Stateful Card | Displays `2:3` theatrical posters with smooth hover scale/border feedback, top-right frosted gold rating pill, optional crimson `#1–#10` rank badge, and adaptive `LayoutBuilder` sizing to prevent grid overflow across screen sizes. |
| **`MoviePosterImage`** | Resilient Media Widget | Wraps `CachedNetworkImage` with shimmer loading placeholder and automatic fallback to CineTrack's bundled `default_movie_poster.jpg` when artwork is null or offline. |
| **`CinemaAppBar` & `CinemaAppBarAction`** | Navigation Header | Consistent flat top bar shared across all screens with title, subtitle metadata, cinema emblem or back navigation, and cleanly bordered circular action buttons. |
| **`OfflineSyncBanner` & `PendingSyncBadge`** | Sync Status Indicators | Automatically displays connectivity state, queued offline mutation count, and a one-tap **Sync** trigger whenever the device is offline or has unsynced edits. |
| **`CinemaShimmerBox` & Screen Skeletons** | Custom Animation | Smooth pulsing shimmer placeholders (`HomeFeedSkeleton`, `PosterGridSkeleton`, `ListItemsSkeleton`) replacing jarring blank spinners during data loading. |
| **`EmptyStateView` & `ErrorRetryView`** | State Feedback Views | Consistent iconography, concise guidance text, and retry/CTA actions for empty watchlists, zero search matches, or API errors. |

### Selected Custom Component Code Snippet: `StarRatingInput`

```dart
// mobile/lib/core/widgets/shared_widgets.dart (Selected Excerpt)
class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
    this.errorText,
  });

  final double rating;
  final ValueChanged<double> onChanged;
  final String? errorText;

  static const double _starSize = 44;
  static const double _starSpacing = 6;
  static const double _totalStarsWidth = (_starSize * 5) + (_starSpacing * 4);

  static String _labelForRating(double value) {
    if (value <= 0) return 'Tap or slide stars to rate';
    if (value <= 1.0) return 'Poor';
    if (value <= 2.5) return 'Average';
    if (value <= 3.5) return 'Very Good';
    if (value <= 4.0) return 'Great';
    if (value <= 4.5) return 'Brilliant';
    return 'Masterpiece';
  }

  void _updateFromLocalX(double dx) {
    final clamped = dx.clamp(0.0, _totalStarsWidth);
    final rawStars = (clamped / _totalStarsWidth) * 5.0;
    // Snap upward to nearest 0.5 increment within [0.5, 5.0]
    final snapped = ((rawStars * 2).ceil() / 2.0).clamp(0.5, 5.0);
    if (snapped != rating) {
      onChanged(snapped);
    }
  }
  // Renders GestureDetector (onTapDown + onHorizontalDragUpdate) over 5 gold stars
  // plus -0.5 / +0.5 precision chips and inline required validation error state.
}
```

**Simple Explanation of `StarRatingInput`:**
* **Coordinate-to-half-star math (`_updateFromLocalX`):** Whenever the user taps or slides their finger horizontally across the 5-star row, the widget converts the horizontal touch offset (`dx`) relative to `_totalStarsWidth` into a `0.0–5.0` scale and snaps it cleanly to the nearest `0.5` step (`((rawStars * 2).ceil() / 2.0).clamp(0.5, 5.0)`).
* **Blank initial state & validation:** New review sheets initialise `rating` to `0.0`, displaying five empty star outlines and a `'Required'` pill. If the user taps Submit without choosing a rating, `errorText` switches the container border to amber and prompts them—eliminating accidental default scores.
* **Accessible precision controls:** Alongside touch sliding, dedicated `−0.5` and `+0.5` stepper buttons allow exact adjustments on smaller touchscreens, accompanied by live descriptive labels (such as `4.5 / 5.0 · Brilliant`).

---

## 6.6 Final Application Screenshots Checklist (For PDF Insertion)

To meet the coursework requirement that screenshots be *large enough to clearly demonstrate the application's functionality*, insert high-resolution captures of the final CineTrack mobile application into the final Word/PDF document according to Table 6.3 (2 side-by-side mobile screenshots per figure at full page width for crisp readability).

*Table 6.3: Final Application Screenshots to Embed in Chapter 6 of the PDF Report*

| Figure # | Screens to Capture | Key UI/UX Elements Demonstrated |
| :--- | :--- | :--- |
| **Figure 6.3** | Login Screen & Registration Screen | Full-bleed cinema poster-wall background, monochrome logo, clean form validation, Netflix-inspired card framing. |
| **Figure 6.4** | Home Dashboard & Explore Movies | Hero Spotlight carousel, genre pills, Top 10 ranked poster cards, Explore search bar, filter chips, and Grid/List toggle. |
| **Figure 6.5** | Movie Detail Screen & Half-Star Review Modal | Collapsing backdrop hero, Watchlist/Favourite/Collection dock, community reviews, and custom `StarRatingInput` (`0.5–5.0`). |
| **Figure 6.6** | My Watchlist & Custom Lists (2×2 Poster Mosaics) | Segmented To Watch / Watched / Favourites tabs with counts, offline/pending badges, and 2×2 poster collage cards. |
| **Figure 6.7** | My Reviews & Profile Analytics Dashboard | Star filter pills, 2×2 KPI summary grid, `fl_chart` 6-month viewing bar chart, Top Genres bars, Library Sync card, and Dark/Light theme switch. |
| **Figure 6.8** | Curator Studio (Catalog + Movie Editor + Grouped Reviews) | Role-gated Admin Studio, full-screen `MovieEditorScreen` with live poster preview, and expandable movie-grouped review moderation cards. |

---

## 6.7 Summary

This chapter presented CineTrack's UI/UX design system—justifying its flat matte monochrome cinema colour palette, Material Design 3 typography and ergonomics, GoRouter 5-tab navigation with role-based route guards, low-fidelity wireframes, and reusable custom widgets led by the interactive half-star `StarRatingInput`. Chapter 7 documents the systematic testing strategy, structured manual test cases, and automated PHPUnit and Flutter test verification.
