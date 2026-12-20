# CineTrack — Mobile UI/UX Design System & Screen Architecture
## Premium Dark-Theme Design Specification (Flutter & Dart · Material Design 3)

**Design System Name:** Obsidian Cinema (Material Design 3 Dark)  
**Target Platforms:** Android (Material 3) & iOS (Adaptive HIG-Respecting Flutter)  
**Design Baseline:** 8pt Spatial Grid · 4pt Micro-Grid · WCAG 2.1 AA Accessible  
**Scope:** Mobile UI/UX System Only (No Backend Changes)

---

## 1. Design Philosophy & Visual Direction

CineTrack is designed with a **cinema-first dark aesthetic** inspired by theatrical screening rooms and modern editorial streaming apps (Apple TV+, Letterboxd, MUBI). The visual language prioritizes **movie poster artwork**, **effortless scannability**, and **tactile Material Design 3 hierarchy**:

- **Poster-Forward Minimalism:** Neutral obsidian surfaces recede so colorful movie artwork, star ratings, and clear calls-to-action command immediate attention.
- **Tonal Surface Elevation (No Harsh Drop Shadows):** In dark mode, hierarchy is communicated through subtle tonal luminance steps (`#0B0D14` → `#121622` → `#181D2C` → `#21273A`) paired with `1px` translucent borders (`rgba(255, 255, 255, 0.07)`).
- **Zero-Friction Core Actions:** Logging a movie as *Watched*, adding to *Watchlist*, or giving a *1–5 Star Rating* requires no more than 1–2 taps from any discovery surface.
- **Offline-Aware Transparency:** Cached imagery, graceful typographic poster fallbacks, and subtle sync status indicators make offline states feel intentional rather than broken.

---

## 2. Colour Palette (Material Design 3 Dark Tokens)

### 2.1 Core Surface & Neutral Scale

| Token Name | Hex | Flutter Mapping (`ColorScheme` / Theme) | Usage |
| :--- | :--- | :--- | :--- |
| `bg.canvas` | `#0B0D14` | `scaffoldBackgroundColor` / `surface` | Primary app background behind all screens |
| `surface.lowest` | `#080A10` | `surfaceContainerLowest` | Bottom navigation bar base, deep wells |
| `surface.low` | `#121622` | `surfaceContainerLow` | Secondary containers, grouped list panels |
| `surface.base` | `#181D2C` | `surfaceContainer` | Primary cards, text fields, bottom sheets |
| `surface.high` | `#21273A` | `surfaceContainerHigh` | Active chips, dialogs, pressed card surfaces |
| `surface.highest` | `#2A3148` | `surfaceContainerHighest` | Shimmer highlights, progress tracks, avatar wells |
| `border.subtle` | `#262D42` | `outlineVariant` (at 60% alpha) | Card outlines, hairline dividers (`1dp`) |
| `border.strong` | `#3B4563` | `outline` | Focused inputs, outlined buttons |

### 2.2 Brand, Accent & Semantic Colours

| Token Name | Hex | On-Token Ink | Contrast Ratio | Usage |
| :--- | :--- | :--- | :---: | :--- |
| `brand.primary` | `#E50914` | `#FFFFFF` | 5.2 : 1 (AA) | Primary CTAs, active nav indicator, brand mark |
| `brand.primaryContainer` | `#3D1217` | `#FFB3B6` | 8.4 : 1 (AAA) | Tonal primary buttons, selected genre chips, "You" badge |
| `brand.secondary` | `#4F8BFF` | `#081124` | 6.1 : 1 (AA) | Secondary actions, sync active indicators, links |
| `brand.secondaryContainer` | `#172747` | `#BDD6FF` | 9.2 : 1 (AAA) | Informational pills, filter count badges |
| `accent.ratingGold` | `#F5B400` | `#141000` | 10.9 : 1 (AAA) | Star ratings, top-rated badges, featured ribbons |
| `status.success` | `#22C55E` | `#052210` | 8.8 : 1 (AAA) | "Watched" status pills, sync complete snackbars |
| `status.warning` | `#F59E0B` | `#1F1300` | 10.4 : 1 (AAA) | Offline mode banner, "Pending Sync" badges |
| `status.error` | `#F87171` | `#2B0A0A` | 7.6 : 1 (AAA) | Form validation errors, destructive delete actions |
| `accent.favorite` | `#FB7185` | `#2B0810` | 7.4 : 1 (AAA) | Favorite heart toggle active state |

### 2.3 Text & Icon Ink Hierarchy (on `#0B0D14` / `#181D2C`)

| Token Name | Hex | Opacity Feel | Contrast on `#181D2C` | Usage |
| :--- | :--- | :---: | :---: | :--- |
| `text.primary` | `#F8FAFC` | 100% | 15.6 : 1 | Screen titles, movie titles, primary metrics |
| `text.secondary` | `#A3ADC2` | 72% | 7.8 : 1 | Metadata (year, runtime), subtitles, synopses |
| `text.tertiary` | `#69758F` | 48% | 4.5 : 1 | Captions, timestamps, inactive nav labels |
| `text.disabled` | `#475166` | 32% | — | Disabled buttons and form controls |

### 2.4 Poster & Hero Scrim Gradients
- **Hero Backdrop Scrim:** Vertical linear gradient from `rgba(11, 13, 20, 0.15)` (0%) → `rgba(11, 13, 20, 0.55)` (55%) → `#0B0D14` (100%).
- **Poster Rating Pill Backdrop:** `rgba(8, 10, 16, 0.78)` with subtle `1px` border `rgba(255, 255, 255, 0.14)`.
- **Category Card Tints:** Each genre receives a curated 2-stop diagonal gradient (e.g., Sci-Fi `#1D4ED8 → #0F172A`, Thriller `#7C2D12 → #18181B`, Romance `#BE185D → #1F1224`, Animation `#0D9488 → #0F172A`, Horror `#7F1D1D → #09090B`) at 85% saturation cap to stay sophisticated in dark mode.

---

## 3. Typography System

### 3.1 Font Pairing
- **Display & Headings:** **Plus Jakarta Sans** (`SemiBold 600`, `Bold 700`, `ExtraBold 800`) — modern geometric proportions with editorial warmth suited to movie titles.
- **Body, Metadata & Controls:** **Inter** (`Regular 400`, `Medium 500`, `SemiBold 600`) — crisp legibility on dense movie metadata at `12–14sp`.
- **Tabular Numerals:** Enable `FontFeature.tabularFigures()` on ratings (`4.8`), years (`2024`), runtimes (`2h 28m`), and KPI counts so numbers align cleanly across grids and lists.

### 3.2 Material Design 3 Type Scale

| M3 Style | Font Family | Size | Weight | Line Height | Letter Spacing | CineTrack Usage |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| `displaySmall` | Plus Jakarta Sans | `32sp` | 800 | `38sp` (1.19) | `-0.5` | Auth hero title, Featured spotlight title |
| `headlineMedium` | Plus Jakarta Sans | `24sp` | 800 | `30sp` (1.25) | `-0.3` | Movie Details title, Analytics hero KPI |
| `headlineSmall` | Plus Jakarta Sans | `20sp` | 700 | `26sp` (1.30) | `-0.2` | Top AppBar screen titles, modal headers |
| `titleLarge` | Plus Jakarta Sans | `18sp` | 700 | `24sp` (1.33) | `-0.1` | Home carousel section headings |
| `titleMedium` | Inter | `16sp` | 700 | `22sp` (1.38) | `0.0` | List card movie titles, collection names |
| `titleSmall` | Inter | `14sp` | 600 | `20sp` (1.43) | `0.0` | Poster grid card titles, review headlines |
| `bodyLarge` | Inter | `15sp` | 400 | `23sp` (1.53) | `0.1` | Movie synopsis, full written reviews |
| `bodyMedium` | Inter | `14sp` | 400 | `20sp` (1.43) | `0.1` | Settings descriptions, form input text |
| `bodySmall` | Inter | `12sp` | 400 | `16sp` (1.33) | `0.2` | Year/runtime metadata, review dates |
| `labelLarge` | Inter | `14sp` | 600 | `18sp` (1.29) | `0.1` | Primary buttons, segmented tab labels |
| `labelMedium` | Inter | `12sp` | 600 | `16sp` (1.33) | `0.3` | Filter chips, bottom nav labels |
| `labelSmall` | Inter | `10sp` | 700 | `14sp` (1.40) | `0.5` | Status badges (`WATCHED`, `PENDING SYNC`) |

---

## 4. Layout, Spacing, Iconography & Responsive Rules

### 4.1 Spatial Grid & Radii
- **Spacing Scale:** `xxs: 4dp`, `xs: 8dp`, `sm: 12dp`, `md: 16dp` (standard screen horizontal margin), `lg: 24dp` (section vertical gap), `xl: 32dp`.
- **Corner Radius Tokens:**
  - `radius.xs` = `6dp` (micro status pills)
  - `radius.sm` = `10dp` (compact thumbnails, chips)
  - `radius.md` = `14dp` (movie posters, buttons, text inputs)
  - `radius.lg` = `18dp` (content cards, category tiles)
  - `radius.xl` = `24dp` (hero featured cards, modal bottom sheets)
  - `radius.pill` = `999dp` (search bar, floating filters)

### 4.2 Iconography Standards
- **Icon Set:** Material Symbols Rounded (`Icons.*_rounded` in Flutter) for a cohesive modern dark aesthetic.
- **Sizes:** `24dp` (navigation & AppBar actions), `20dp` (button leading icons & list actions), `16dp` (inline rating stars & metadata), `48–56dp` (empty state emblems inside tinted circular wells).
- **State Pairing:** Outlined icons for inactive nav/toggle states (`Icons.bookmark_border_rounded`, `Icons.favorite_border_rounded`) transitioning to filled icons when active (`Icons.bookmark_rounded`, `Icons.favorite_rounded`).

### 4.3 Responsive Breakpoints (Android & iOS)

| Viewport Width | Device Class | Poster Grid Columns | Category Grid Columns | Navigation Pattern |
| :--- | :--- | :---: | :---: | :--- |
| `< 360dp` | Compact Android / iPhone SE | `2` (aspect `0.60`) | `2` | Bottom `NavigationBar` (`68dp`) |
| `360–430dp` | Standard Android & iPhone 15/16 | `2` (aspect `0.58`) | `2` | Bottom `NavigationBar` (`72dp`) |
| `431–599dp` | Large Phones / Foldables (folded) | `3` (aspect `0.59`) | `2` | Bottom `NavigationBar` (`72dp`) |
| `>= 600dp` | Tablets / Foldables (unfolded) | `4` (max content `960dp`) | `3` | Side `NavigationRail` (`80dp`) |

### 4.4 Android vs. iOS Platform Adaptations
- **Safe Areas:** Strict `SafeArea` respect for iOS Dynamic Island, home indicator (`34pt` bottom inset), and Android edge-to-edge gesture bar (`SystemUiMode.edgeToEdge`).
- **Scroll & Transitions:** `BouncingScrollPhysics` + interactive edge swipe-back gesture on iOS; `ClampingScrollPhysics` + predictive back transition + Material 3 ink ripple on Android.
- **Touch Targets:** Minimum `48 × 48dp` interactive hit area on every icon button, star selector, and chip (exceeding Apple HIG `44 × 44pt` and Material `48 × 48dp`).

### 4.5 Movie Poster & Placeholder Strategy
- **Strict Aspect Ratios:** `2:3` (`0.667`) for vertical movie posters; `16:9` (`1.778`) for hero backdrops and Movie Details header banners.
- **Progressive Loading:** `CachedNetworkImage` displays an animated dark shimmer (`#181D2C` → `#2A3148`) while fetching, then cross-fades in over `220ms`.
- **Offline / Missing Image Fallback:** Never display a broken image icon. Render a **deterministic cinema poster card** generated from the movie title's hash (subtle 2-stop dark cinematic gradient + soft film-reel watermark + crisp bottom-aligned movie title & release year) so offline grids still look editorial and cohesive.

---

## 5. Navigation Architecture & User Flow

CineTrack uses a **5-Tab Persistent Bottom Navigation Shell** (`StatefulShellRoute` in `go_router`) preserving scroll position per tab, with detail views and secondary hubs pushed cleanly over the shell and quick editing flows handled via **Modal Bottom Sheets**.

```mermaid
flowchart TD
    Splash["Splash & Session Check"] --> AuthCheck{"Authenticated?"}
    AuthCheck -- "No" --> Login["Login Screen"]
    Login <--> Register["Registration Screen"]
    Login -- "Success" --> Shell["Main Bottom Navigation Shell"]
    Register -- "Success" --> Shell
    AuthCheck -- "Yes" --> Shell

    Shell --> Tab1["Tab 1: Home Dashboard"]
    Shell --> Tab2["Tab 2: Explore Movies"]
    Shell --> Tab3["Tab 3: Categories & Genres"]
    Shell --> Tab4["Tab 4: My Watchlist"]
    Shell --> Tab5["Tab 5: Profile & Settings"]

    Tab1 --> Detail["Movie Details Screen"]
    Tab2 --> Detail
    Tab3 -- "Tap Genre" --> Tab2
    Tab4 --> Detail

    Detail --> SheetWL["Modal: Track Watch Status"]
    Detail --> SheetRev["Modal: Write / Edit Review"]
    Detail --> SheetList["Modal: Add to Collection"]

    Tab5 --> MyRev["My Reviews & Ratings Screen"]
    Tab5 --> EditProf["Modal: Edit Profile"]
    MyRev --> Detail
    Tab5 -- "Sign Out" --> Login
```

### Bottom Navigation Bar Specification
- **Height:** `72dp` + bottom safe-area inset, background `#080A10` with top `1dp` hairline `#262D42`.
- **Active Pill Indicator:** Material 3 capsule (`64 × 32dp`, radius `16dp`) in `brand.primaryContainer` (`#3D1217`) with `brand.primary` (`#E50914`) filled icon and `#F8FAFC` bold label.
- **Tabs (5):** `Home`, `Explore`, `Genres`, `Watchlist`, `Profile`.

---

## 6. Screen-by-Screen UI/UX Specifications (9 Screens)

### 6.1 Login Screen
- **Purpose:** Frictionless return authentication with clear visual brand identity.
- **Layout Hierarchy:**
  1. Subtle radial crimson ambient glow (`#E50914` at 12% opacity) behind a centered CineTrack emblem and `displaySmall` wordmark.
  2. Concise tagline (*"Track every film. Curate your cinema."*).
  3. Inline error banner (appears smoothly when credentials fail or server is unreachable).
  4. Email input field + Password input field (with show/hide visibility toggle and keyboard `done` submit).
  5. Full-width `CustomButton` (`primaryFilled`: **Sign In**) with inline loading spinner.
  6. Footer link: *"New to CineTrack? Create an account"* → routes to **Registration**.
  7. Subtle demo quick-fill card for academic presentation/evaluation.
- **States:** Default, Input Focus, Validation Error (inline per-field messages), Submitting (`LoadingWidget` inside button), Network Error Banner.

### 6.2 Registration Screen
- **Purpose:** Clean, single-scroll account onboarding without overwhelming steps.
- **Layout Hierarchy:**
  1. Minimal AppBar with back button to Login.
  2. Header (*"Create your CineTrack account"*) + 1-line value proposition.
  3. Form fields (spaced `14dp` apart): Full Name, Email Address, Password (with live 8-char strength hint), Confirm Password.
  4. Full-width `CustomButton` (`primaryFilled`: **Create Account**).
  5. Footer link: *"Already have an account? Sign In"*.
- **UX Details:** Real-time password match feedback; `ScrollView` with `keyboardDismissBehavior: onDrag` so small screens never overflow when the keyboard opens.

### 6.3 Home Dashboard
- **Purpose:** High-impact editorial discovery hub + instant jump back into personal tracking.
- **Layout Hierarchy:**
  1. Compact AppBar: CineTrack brand mark + personalized greeting (*"Good evening, Alex"*) + Search icon shortcut (routes to Explore) + subtle offline/sync dot indicator.
  2. Conditional **Offline / Sync Banner** (`status.warning` strip, slides in only when offline or pending sync > 0).
  3. **Featured Spotlight Carousel:** Horizontal `PageView` (`viewportFraction: 0.90`, `216dp` height, `radius.xl`) showing `16:9` backdrop, scrim gradient, Gold rating pill, title, year, genres, and subtle page indicator dots.
  4. **Quick Genre Strip:** Horizontal scrollable genre chips (`Action`, `Sci-Fi`, `Thriller`, `Drama`, etc.) that deep-link into **Explore Movies** pre-filtered.
  5. **Up Next (Your Watchlist):** Horizontal rail of `MovieCard` (`horizontalCarousel`) with priority badge (`HIGH` / `WATCHING`) and *"See All"* link to Watchlist.
  6. **Top Rated Movies:** Horizontal rail of `MovieCard` (`140dp` wide, `2:3` poster).
  7. **Recently Added:** Horizontal rail of latest catalog entries.
- **States:** Shimmer skeleton matching Hero + 2 rails (`LoadingWidget`), Offline cached banner, Pull-to-refresh.

### 6.4 Explore Movies
- **Purpose:** Powerful catalog browsing, live search, and multi-facet discovery.
- **Layout Hierarchy:**
  1. AppBar (*"Explore Movies"*) with **Filter & Sort** icon button carrying a numeric badge when filters are active.
  2. Sticky `SearchBar` (*"Search title, director, or cast..."*) with `350ms` debounce and clear icon.
  3. Horizontal active-filter strip: Genre chips + removable chips for active Year / Min Rating / Sort filters + *"Clear all"* action.
  4. Result summary bar (`"60 titles"` or `"42 titles · Cached offline"`).
  5. Responsive **2-Column (Phone) / 3–4 Column (Tablet) Poster Grid** of `MovieCard` (`posterGrid`) with infinite scroll pagination spinner at the bottom.
  6. **Filter & Sort Bottom Sheet:** Genre dropdown/chips, Sort selector (*Highest Rated*, *Newest Year*, *Oldest Year*, *Title A–Z*, *Recently Added*), Min Rating chips (`3.0+`, `4.0+`, `4.5+`), Release Decade chips (`2020s`, `2010s`, `2000s`, `Classic`), plus `Reset` and `Apply` buttons.
- **States:** Grid shimmer skeleton, Empty search result (`EmptyState` with *"Reset Filters"* CTA), Offline SQLite search indicator.

### 6.5 Movie Details
- **Purpose:** Immersive film showcase and primary hub for watchlist tracking, rating, and reviewing.
- **Layout Hierarchy:**
  1. **Sliver Collapsing Hero Header (`260dp`):** Full-bleed `16:9` backdrop with gradient scrim dissolving seamlessly into `#0B0D14`, floating translucent Back button and Share/Favorite action.
  2. **Overlapping Poster + Identity Block:** `112 × 168dp` (`2:3`) elevated poster alongside Movie Title (`headlineMedium`), Year · Runtime metadata, `RatingWidget` (`badgeCompact` + review count), and scrollable Genre pills.
  3. **Primary Action Dock (3-Button Row):**
     - Expanded `CustomButton` (`primaryFilled` or green tonal when Watched): **Add to Watchlist / Watched / Watching** (opens Watch Status Modal Sheet).
     - `iconSquare` Tonal Button: **Favorite Heart** (instant optimistic toggle with subtle scale animation).
     - `iconSquare` Tonal Button: **Add to Collection** (opens collection checklist sheet).
  4. **Synopsis Section:** Readable `bodyLarge` plot summary with expandable *"Read more"* if > 4 lines.
  5. **Cast & Crew Card (`surface.base`):** Structured Director row + Primary Cast chips/list.
  6. **Community Reviews Section:** Header with review count + `CustomButton` (`secondaryTonal`: **Write Review** / **Edit Mine**). User's own review pinned first with a `"You"` pill and `"Pending Sync"` badge if created offline, followed by community review cards.
- **States:** Detail skeleton shimmer, Offline cache notice if opened offline, Modal Bottom Sheets for Watch Status & Review entry.

### 6.6 Categories and Genres
- **Purpose:** Visual genre-first browsing for mood-based movie discovery.
- **Layout Hierarchy:**
  1. AppBar (*"Categories & Genres"*) + concise subtitle (*"Browse cinema by mood and genre"*).
  2. **Featured Collections / Moods Strip (Optional top row):** Curated horizontal banners (e.g., *"Critically Acclaimed 4.5+ ★"*, *"Modern Classics (2010+)"*, *"Under 2 Hours"*).
  3. **2-Column (Phone) / 3-Column (Tablet) Grid of `CategoryCard`:** Visually rich `16:10` gradient tiles for all 12 genres (`Action`, `Adventure`, `Animation`, `Comedy`, `Crime`, `Drama`, `Fantasy`, `Horror`, `Mystery`, `Romance`, `Sci-Fi`, `Thriller`), each featuring a distinct genre tint, subtle angled poster preview or thematic icon watermark, genre title, and movie count badge.
  4. Tapping any `CategoryCard` navigates seamlessly to **Explore Movies** with that genre filter pre-applied.
- **States:** 2-column tile shimmer skeleton, Offline cached genres list.

### 6.7 My Watchlist
- **Purpose:** Personal movie queue, watch history log, and favorites organizer.
- **Layout Hierarchy:**
  1. AppBar (*"My Watchlist"*) + summary count pill.
  2. **Material 3 Segmented Tab Bar:** 3 tabs — `Want to Watch` (includes `Watching`), `Watched`, `Favorites` — with item count badges.
  3. Conditional **Offline / Sync Banner**.
  4. **Watchlist List Cards (`MovieCard` compactList variant):** `68 × 102dp` poster, title, year/runtime, status badge (`Want to Watch` / `Watching` / `Watched`), priority tag (`HIGH` / `MEDIUM` / `LOW`), logged watch date (on Watched tab), personal note preview, and `"Pending Sync"` chip if modified offline.
  5. **Quick Inline Actions:** One-tap *"Mark Watched"* / *"Move to Watchlist"* button, Favorite heart toggle, and Remove icon (with Undo snackbar or swipe-to-dismiss).
- **States:** Per-tab tailored `EmptyState` (e.g., *"No watched movies yet"* with *"Explore Catalog"* CTA), Shimmer list skeleton.

### 6.8 My Reviews and Ratings
- **Purpose:** Personal film journal to review, filter, edit, or delete all user-authored ratings and reviews.
- **Layout Hierarchy:**
  1. AppBar (*"My Reviews & Ratings"*) with back navigation from Profile.
  2. **Star Rating Filter Strip:** Horizontal chips (`All`, `5 ★`, `4 ★`, `3 ★`, `2 ★`, `1 ★`) showing active crimson container highlight.
  3. **Personal Review Cards (`surface.base`):** Tappable mini movie poster (`52 × 78dp`), movie title, `RatingWidget` (`starRowReadOnly`), review headline, body text, updated date, `"Pending Sync"` badge (if edited offline), and trailing `Edit` + `Delete` icon buttons.
  4. **Edit Review Bottom Sheet:** Interactive `RatingWidget` (`interactiveStarPicker`) + Headline & Review text fields + Save button.
  5. **Delete Confirmation Dialog:** Material 3 alert dialog preventing accidental deletion.
- **States:** Filtered empty state (*"No 5-star reviews yet"*), Full empty state (*"You haven't reviewed any movies yet"*), Offline edits queued gracefully.

### 6.9 Profile and Settings
- **Purpose:** Personal viewing identity, entertainment analytics overview, app preferences, offline sync center, and account controls.
- **Layout Hierarchy:**
  1. AppBar (*"Profile & Settings"*) with quick Theme Toggle icon.
  2. **Profile Identity Card:** Initials/photo avatar (`56dp`), user display name, email, role badge (`ADMIN` if applicable), bio snippet, and Edit Profile pencil button (opens Edit Profile Bottom Sheet).
  3. **Viewing Insights KPI Grid (2 × 2):** Movies Watched (Green), Total Watch Hours (Cobalt), Avg Rating Given (Gold), Watchlist Count (Crimson).
  4. **Monthly Activity & Top Genres Cards:** Clean dark-themed `fl_chart` bar chart (last 6 months) and horizontal progress bars for top watched genres.
  5. **Personal Library Shortcuts Card:** ListTiles for **My Reviews & Ratings** (navigates to Screen 6.8), **Custom Collections**, and role-gated **Admin Panel** (if Admin).
  6. **Offline Storage & Sync Center Card:** Displays pending mutation count, last sync timestamp, and a tonal **Sync Now** button with progress spinner.
  7. **App Preferences & Account Section:** Theme switch (Dark Cinema default / Light), Clear Image Cache option, App Version footer, and outlined **Sign Out** button.

---

## 7. Reusable Component Specifications (7 Core Components)

### 7.1 `MovieCard`
- **Variants:**
  - `posterGrid`: Full column width, `2:3` poster (`radius.md`), top-right glass rating badge (`★ 4.8`), optional bottom-left status pill, 1-line title (`titleSmall`), 1-line `year · runtime` (`bodySmall`).
  - `horizontalCarousel`: Fixed `136dp` width (phone) / `156dp` (tablet), identical vertical anatomy to `posterGrid`.
  - `compactList`: Full width card (`surface.base`, `radius.lg`, `12dp` padding), left `68 × 102dp` poster, right column with title, metadata, status/priority chips, and action row.
  - `heroBackdrop`: `16:9` wide card (`216dp` height, `radius.xl`), full-bleed backdrop + scrim gradient + bottom-left editorial text overlay.
- **Flutter Props:** `movie`, `variant`, `onTap`, `badgeText?`, `trailingAction?`, `showPendingSync`.
- **Interactions:** Material 3 ink splash clipped to border radius; optional subtle `0.98` press scale.

### 7.2 `CategoryCard`
- **Variants:**
  - `featuredTile`: `16:10` aspect ratio, `radius.lg`, curated genre 2-stop diagonal gradient, subtle `1px` light edge highlight (`rgba(255,255,255,0.10)`), top-left genre icon inside translucent circle (`36dp`), large faint background icon watermark (`72dp` at 12% white), bottom-left `titleMedium` genre name + `bodySmall` count (e.g., *"14 films"*).
  - `compactPill`: `36dp` height chip (`radius.pill`), `surface.base` (default) or `brand.primaryContainer` (selected).
- **Flutter Props:** `genre`, `movieCount?`, `icon`, `gradientColors`, `variant`, `isSelected`, `onTap`.

### 7.3 `RatingWidget`
- **Variants:**
  - `badgeCompact`: Translucent pill (`rgba(8,10,16,0.78)`, `radius.sm`, `6 × 3dp` padding) with `14dp` Gold star (`#F5B400`) + tabular score (`4.8` or `NR`).
  - `starRowReadOnly`: Row of 5 rounded stars (`16–20dp`), filled `#F5B400` vs outlined `#475166`, optional numeric label (`4.5 (12)`).
  - `interactiveStarPicker`: Centered row of 5 `48 × 48dp` touch targets (`36dp` star icon) with light haptic feedback (`HapticFeedback.selectionClick()`) and live descriptor text (`1: Poor`, `2: Fair`, `3: Good`, `4: Great`, `5: Masterpiece`).
- **Flutter Props:** `rating`, `maxRating = 5`, `variant`, `reviewCount?`, `onChanged?`.

### 7.4 `SearchBar`
- **Anatomy:** Pill-shaped Material 3 search container (`50dp` height, `radius.pill`, `surface.base`, `1px` `border.subtle`, focusing to `1.5px` `brand.primary`).
- **Elements:** Leading `Icons.search_rounded` (`20dp`, `text.secondary`), hint text (`bodyMedium`, `text.tertiary`), animated trailing Clear (`Icons.close_rounded`) when non-empty, optional Filter button slot with active count badge.
- **Behavior:** Built-in `350ms` debounce callback so typing never floods the API or SQLite queries; supports offline placeholder hint (*"Search cached movies..."*).
- **Flutter Props:** `controller`, `hintText`, `onChangedDebounced`, `onClear`, `onFilterTap?`, `activeFilterCount`.

### 7.5 `CustomButton`
- **Variants:**
  - `primaryFilled`: Background `#E50914`, ink `#FFFFFF`, height `50dp`, `radius.md`, `labelLarge`.
  - `secondaryTonal`: Background `#21273A`, ink `#F8FAFC`, height `48dp`, `radius.md`.
  - `outlined`: Transparent fill, `1.2px` border `#3B4563`, ink `#F8FAFC`, height `48dp`, `radius.md`.
  - `destructive`: Background `#3D1518`, ink `#F87171`, `1px` border `#F87171` (30% alpha).
  - `iconSquare`: `48 × 48dp` tonal square (`radius.md`) for Favorite / Add-to-List actions.
- **States:** Default, Pressed (ripple + 90% luminance), Loading (preserves button width, swaps label for centered `18dp` `CircularProgressIndicator`), Disabled (`38%` opacity, non-interactive).
- **Flutter Props:** `label`, `onPressed`, `variant`, `leadingIcon?`, `isLoading`, `isFullWidth`.

### 7.6 `EmptyState`
- **Anatomy:** Centered vertical stack (`maxWidth: 300dp`, `28dp` padding):
  1. `72dp` circular container (`surface.high` with subtle radial tint) housing a `34dp` rounded icon (`text.secondary`).
  2. `16dp` gap → Title (`titleMedium`, bold, centered).
  3. `8dp` gap → Supportive body (`bodyMedium`, `text.secondary`, centered, max 3 lines).
  4. `20dp` gap → Optional `CustomButton` (`secondaryTonal` or `primaryFilled`) to recover immediately (e.g., *"Explore Catalog"*, *"Reset Filters"*, *"Retry"*).
- **Flutter Props:** `icon`, `title`, `subtitle`, `actionLabel?`, `onAction?`.

### 7.7 `LoadingWidget`
- **Variants:**
  - `posterGridSkeleton`: Matches `Explore Movies` 2-column grid with animated shimmer cards (`2:3` poster block + 2 rounded text bars).
  - `carouselSkeleton`: Matches `Home Dashboard` hero banner (`216dp`) + horizontal poster rail.
  - `listSkeleton`: Matches `Watchlist` / `Reviews` compact cards (`68 × 102dp` poster + 3 text bars).
  - `detailSkeleton`: Matches `Movie Details` backdrop, overlapping poster, button dock, and synopsis lines.
  - `inlineSpinner`: `24dp` crimson `CircularProgressIndicator` (`strokeWidth: 2.5`) for pagination footers and pull-to-refresh.
- **Animation:** Smooth `1400ms` horizontal shimmer sweep from `#181D2C` → `#262E45` → `#181D2C` (respecting `MediaQuery.disableAnimations` for reduced-motion accessibility).

---

## 8. Figma-Ready Design Guidance & Developer Handoff

### 8.1 Recommended Figma File Organization
Create one master Figma file named **`CineTrack — Mobile Design System (v1.0)`** with 5 clean pages:
1. `00 · Cover & Spec` — Project overview, version log, navigation flowchart.
2. `01 · Foundations` — Color Variables, Typography Styles, Spacing/Radius tokens, Icon library, Genre Gradients.
3. `02 · Components` — Master components (`MovieCard`, `CategoryCard`, `RatingWidget`, `SearchBar`, `CustomButton`, `EmptyState`, `LoadingWidget`, `BottomNavBar`, `OfflineBanner`) with Interactive Variants.
4. `03 · Mobile Screens (Dark)` — All 9 core screens + Modal Bottom Sheets arranged left-to-right by user flow.
5. `04 · Prototype & States` — Clickable prototype connections + Loading, Empty, Error, and Offline state frames.

### 8.2 Artboard & Layout Grid Setup
- **Primary Mobile Frame:** `393 × 852` (iPhone 16 Pro baseline) with secondary verification frames at `360 × 800` (Android Compact/Medium) and `834 × 1194` (Tablet).
- **Layout Grid (Mobile):** 4 Columns, `16px` Left/Right Margin, `12px` Gutter, Type: Stretch.
- **Baseline Grid:** `8px` vertical rhythm (`4px` sub-grid for chips, star rows, and badge padding).

### 8.3 Figma Variables Naming Convention (1-to-1 with Flutter Theme)
- **Collection `Color / Primitives`:** `neutral/950 (#0B0D14)` ... `crimson/500 (#E50914)`, `gold/500 (#F5B400)`.
- **Collection `Color / Semantic` (Mode: `Dark`):** `bg/canvas`, `surface/low`, `surface/base`, `surface/high`, `brand/primary`, `text/primary`, `text/secondary`, `status/success`, `status/warning`, `status/error`.
- **Collection `Metrics`:** `space/xs (8)` ... `space/xl (32)`, `radius/sm (10)` ... `radius/xl (24)`.

### 8.4 Auto Layout & Variant Best Practices
- Build every screen and card with **Auto Layout** (`Fill container` horizontally, `Hug contents` vertically) so frames resize cleanly between `360px` Android and `430px` iPhone Pro Max without manual nudging.
- Lock movie poster frames with **Aspect Ratio Lock (`2:3` or `16:9`)** and set image fill to `Fill (Crop)` so posters never stretch.
- Organize Figma variants using clean property axes:
  - `CustomButton`: `Variant=[Primary, Tonal, Outlined, Destructive, Icon]` × `State=[Default, Pressed, Loading, Disabled]`
  - `MovieCard`: `Variant=[PosterGrid, Carousel, CompactList, Hero]` × `SyncState=[Synced, PendingSync]`
  - `RatingWidget`: `Variant=[CompactBadge, ReadOnlyStars, InteractivePicker]` × `Value=[0..5]`

### 8.5 Flutter Design-to-Code Handoff Checklist
- Map semantic color tokens into a custom Flutter `ThemeExtension<CineTrackColors>` alongside `ColorScheme.fromSeed(..., brightness: Brightness.dark)` so every widget reads semantic tokens instead of hardcoded hex values.
- Export only vector SVGs (brand logo mark) if needed; use Material Symbols Rounded (`Icons.*_rounded`) directly in Flutter for zero asset bloat.
- Test every screen at `textScaler: 1.3x` (accessibility large text) and narrow `360dp` width to guarantee zero `RenderFlex` overflow warnings.
- Verify WCAG contrast (>= 4.5:1 for body text, >= 3:1 for large headings/icons) across all surface tiers and genre gradient cards.
