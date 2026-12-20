import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/movie_model.dart';
import '../viewmodels/catalog_viewmodel.dart';

/// Screen 2: Explore & Search Catalog (Editorial Cinema Discovery UI)
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;
  bool _isListView = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 260) {
      ref.read(catalogViewModelProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(catalogViewModelProvider.notifier).updateSearch(value);
    });
  }

  String _sortLabel(String sort) {
    return switch (sort) {
      'year_desc' => 'Newest Year',
      'year_asc' => 'Classic First',
      'title_asc' => 'Title A–Z',
      'newest' => 'Recently Added',
      _ => 'Highest Rated',
    };
  }

  int _activeFilterCount(CatalogState s) {
    var count = 0;
    if (s.selectedGenreId != null) count++;
    if (s.minRating != null) count++;
    if (s.yearFrom != null) count++;
    if (s.sort != 'rating_desc') count++;
    return count;
  }

  Future<void> _openFilterSheet() async {
    final state = ref.read(catalogViewModelProvider);
    int? genreId = state.selectedGenreId;
    double? minRating = state.minRating;
    int? yearFrom = state.yearFrom;
    String sort = state.sort;

    const sortOptions = [
      ('rating_desc', 'Highest Rated', Icons.star_rounded),
      ('year_desc', 'Newest Year', Icons.new_releases_outlined),
      ('newest', 'Recently Added', Icons.schedule_rounded),
      ('title_asc', 'Title A–Z', Icons.sort_by_alpha_rounded),
      ('year_asc', 'Oldest Classics', Icons.history_rounded),
    ];

    const ratingOptions = <(double?, String)>[
      (null, 'Any'),
      (3.0, '3.0+ ★'),
      (4.0, '4.0+ ★'),
      (4.5, '4.5+ ★'),
    ];

    const yearOptions = <(int?, String)>[
      (null, 'Any Era'),
      (2020, '2020s'),
      (2010, '2010+'),
      (2000, '2000+'),
      (1990, '1990+'),
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.tune_rounded,
                                color: Color(0xFFFF8A8F),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Filter & Sort',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Refine the CineTrack catalog',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Sort By Chips
                        const _FilterSectionTitle('SORT BY'),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: sortOptions.map((opt) {
                            final selected = sort == opt.$1;
                            return ChoiceChip(
                              avatar: Icon(
                                opt.$3,
                                size: 16,
                                color: selected
                                    ? const Color(0xFFFFB3B6)
                                    : const Color(0xFF9EA7BD),
                              ),
                              label: Text(opt.$2),
                              selected: selected,
                              onSelected: (_) =>
                                  setModalState(() => sort = opt.$1),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),

                        // Minimum Rating Chips
                        const _FilterSectionTitle('MINIMUM RATING'),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: ratingOptions.map((opt) {
                            return ChoiceChip(
                              label: Text(opt.$2),
                              selected: minRating == opt.$1,
                              onSelected: (_) =>
                                  setModalState(() => minRating = opt.$1),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),

                        // Release Era Chips
                        const _FilterSectionTitle('RELEASE ERA'),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: yearOptions.map((opt) {
                            return ChoiceChip(
                              label: Text(opt.$2),
                              selected: yearFrom == opt.$1,
                              onSelected: (_) =>
                                  setModalState(() => yearFrom = opt.$1),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),

                        // Genre Chips
                        if (state.genres.isNotEmpty) ...[
                          const _FilterSectionTitle('GENRE'),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('All Genres'),
                                selected: genreId == null,
                                onSelected: (_) =>
                                    setModalState(() => genreId = null),
                              ),
                              ...state.genres.map(
                                (g) => ChoiceChip(
                                  label: Text(g.name),
                                  selected: genreId == g.id,
                                  onSelected: (_) =>
                                      setModalState(() => genreId = g.id),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                        ],

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _searchCtrl.clear();
                                  setState(() {});
                                  ref
                                      .read(catalogViewModelProvider.notifier)
                                      .resetFilters();
                                },
                                child: const Text('Reset All'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.primarySeed,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  ref
                                      .read(catalogViewModelProvider.notifier)
                                      .applyFilters(
                                        genreId: genreId,
                                        minRating: minRating,
                                        yearFrom: yearFrom,
                                        sort: sort,
                                      );
                                },
                                child: const Text('Apply Filters'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(catalogViewModelProvider);
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final columns =
        width >= 960 ? 5 : (width >= 720 ? 4 : (width >= 540 ? 3 : 2));
    final filterCount = _activeFilterCount(state);

    return Scaffold(
      appBar: CinemaAppBar(
        title: 'Explore Movies',
        subtitle:
            '${state.total} curated films${state.isFromCache ? ' · Offline' : ''}',
        leadingIcon: Icons.explore_rounded,
        actions: [
          CinemaAppBarAction(
            icon: _isListView
                ? Icons.grid_view_rounded
                : Icons.view_agenda_outlined,
            tooltip:
                _isListView ? 'Switch to Grid View' : 'Switch to List View',
            onTap: () => setState(() => _isListView = !_isListView),
          ),
          CinemaAppBarAction(
            icon: Icons.tune_rounded,
            tooltip: 'Filter & Sort',
            badgeCount: filterCount,
            isActive: filterCount > 0,
            onTap: _openFilterSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineSyncBanner(),

          // Sleek Cinema Search Pill
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search titles, directors, or actors...',
                prefixIcon: const Icon(Icons.search_rounded, size: 21),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: 0.10)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: 0.10)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(
                    color: AppTheme.primarySeed,
                    width: 1.6,
                  ),
                ),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear Search',
                        icon: const Icon(Icons.close_rounded, size: 19),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                          ref
                              .read(catalogViewModelProvider.notifier)
                              .updateSearch('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Clean Flat Quick Filter Pills (Zero AI Gradients)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _QuickFilterPill(
                  label: 'Top Rated 4.5+ ★',
                  icon: Icons.star_rounded,
                  selected: state.minRating == 4.5,
                  onTap: () => ref
                      .read(catalogViewModelProvider.notifier)
                      .applyFilters(
                        genreId: state.selectedGenreId,
                        minRating: state.minRating == 4.5 ? null : 4.5,
                        yearFrom: state.yearFrom,
                        sort: 'rating_desc',
                      ),
                ),
                const SizedBox(width: 8),
                _QuickFilterPill(
                  label: '2020 & Newer',
                  icon: Icons.calendar_today_outlined,
                  selected: state.yearFrom == 2020,
                  onTap: () => ref
                      .read(catalogViewModelProvider.notifier)
                      .applyFilters(
                        genreId: state.selectedGenreId,
                        minRating: state.minRating,
                        yearFrom: state.yearFrom == 2020 ? null : 2020,
                        sort: 'year_desc',
                      ),
                ),
                const SizedBox(width: 8),
                _QuickFilterPill(
                  label: 'Recently Added',
                  icon: Icons.schedule_rounded,
                  selected: state.sort == 'newest',
                  onTap: () => ref
                      .read(catalogViewModelProvider.notifier)
                      .applyFilters(
                        genreId: state.selectedGenreId,
                        minRating: state.minRating,
                        yearFrom: state.yearFrom,
                        sort:
                            state.sort == 'newest' ? 'rating_desc' : 'newest',
                      ),
                ),
                const SizedBox(width: 8),
                _QuickFilterPill(
                  label: 'A–Z',
                  icon: Icons.sort_by_alpha_rounded,
                  selected: state.sort == 'title_asc',
                  onTap: () => ref
                      .read(catalogViewModelProvider.notifier)
                      .applyFilters(
                        genreId: state.selectedGenreId,
                        minRating: state.minRating,
                        yearFrom: state.yearFrom,
                        sort: state.sort == 'title_asc'
                            ? 'rating_desc'
                            : 'title_asc',
                      ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Genre Filter Pill Strip
          if (state.genres.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text('All'),
                      selected: state.selectedGenreId == null,
                      onSelected: (_) => ref
                          .read(catalogViewModelProvider.notifier)
                          .applyGenreFilter(null),
                    ),
                  ),
                  ...state.genres.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(g.name),
                        selected: state.selectedGenreId == g.id,
                        onSelected: (_) => ref
                            .read(catalogViewModelProvider.notifier)
                            .applyGenreFilter(
                              state.selectedGenreId == g.id ? null : g.id,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Active Sort & Filter Summary Strip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Row(
              children: [
                Icon(
                  Icons.sort_rounded,
                  size: 15,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Text(
                  _sortLabel(state.sort),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (state.minRating != null) ...[
                  const SizedBox(width: 8),
                  _ActiveFilterDot(
                    label: '${state.minRating!.toStringAsFixed(1)}+ ★',
                  ),
                ],
                if (state.yearFrom != null) ...[
                  const SizedBox(width: 6),
                  _ActiveFilterDot(label: '${state.yearFrom}+'),
                ],
                const Spacer(),
                if (state.hasActiveFilters ||
                    state.search.isNotEmpty ||
                    state.sort != 'rating_desc')
                  GestureDetector(
                    onTap: () {
                      _searchCtrl.clear();
                      setState(() {});
                      ref
                          .read(catalogViewModelProvider.notifier)
                          .resetFilters();
                    },
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        color: Color(0xFFFF8A8F),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Catalog Content (Poster Grid or Editorial List)
          Expanded(
            child: state.isLoading
                ? (_isListView
                    ? const ListItemsSkeleton()
                    : PosterGridSkeleton(crossAxisCount: columns))
                : state.movies.isEmpty
                    ? EmptyStateView(
                        icon: Icons.movie_filter_outlined,
                        title: 'No matching movies',
                        subtitle:
                            'Try a different keyword or clear your active genre and rating filters.',
                        actionLabel: 'Reset Filters',
                        onAction: () {
                          _searchCtrl.clear();
                          setState(() {});
                          ref
                              .read(catalogViewModelProvider.notifier)
                              .resetFilters();
                        },
                      )
                    : RefreshIndicator(
                        color: AppTheme.primarySeed,
                        onRefresh: () => ref
                            .read(catalogViewModelProvider.notifier)
                            .loadFirstPage(),
                        child: _isListView
                            ? Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 860),
                                  child: ListView.separated(
                                    controller: _scrollCtrl,
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      6,
                                      16,
                                      28,
                                    ),
                                    itemCount: state.movies.length +
                                        (state.isLoadingMore ? 1 : 0),
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (ctx, i) {
                                      if (i >= state.movies.length) {
                                        return const CinemaShimmerBox(
                                          height: 120,
                                          borderRadius: 18,
                                        );
                                      }
                                      final movie = state.movies[i];
                                      return _ExploreListMovieCard(
                                        movie: movie,
                                        onTap: () =>
                                            ctx.push('/movies/${movie.id}'),
                                      );
                                    },
                                  ),
                                ),
                              )
                            : GridView.builder(
                                controller: _scrollCtrl,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 6, 16, 28),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  childAspectRatio: 0.54,
                                  crossAxisSpacing: 14,
                                  mainAxisSpacing: 16,
                                ),
                                itemCount: state.movies.length +
                                    (state.isLoadingMore ? 2 : 0),
                                itemBuilder: (ctx, i) {
                                  if (i >= state.movies.length) {
                                    return const CinemaShimmerBox(
                                      borderRadius: 14,
                                    );
                                  }
                                  final movie = state.movies[i];
                                  return MoviePosterCard(
                                    movie: movie,
                                    width: double.infinity,
                                    onTap: () =>
                                        ctx.push('/movies/${movie.id}'),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _QuickFilterPill extends StatelessWidget {
  const _QuickFilterPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = selected
        ? (isDark ? Colors.white : const Color(0xFF09090B))
        : (isDark ? const Color(0xFF121216) : Colors.white);
    final fg = selected
        ? (isDark ? const Color(0xFF09090B) : Colors.white)
        : (isDark ? const Color(0xFFE4E4E7) : const Color(0xFF18181B));
    final border = selected
        ? Colors.transparent
        : (isDark ? const Color(0xFF23232A) : const Color(0xFFE4E4E7));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExploreListMovieCard extends StatelessWidget {
  const _ExploreListMovieCard({
    required this.movie,
    required this.onTap,
  });

  final MovieModel movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MoviePosterImage(
                title: movie.title,
                imageUrl: movie.posterUrl,
                width: 76,
                height: 114,
                borderRadius: 11,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            movie.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.goldAccent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: AppTheme.goldAccent,
                                size: 13,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                movie.averageRating > 0
                                    ? movie.averageRating.toStringAsFixed(1)
                                    : 'NR',
                                style: const TextStyle(
                                  color: AppTheme.goldAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${movie.releaseYear} · ${movie.formattedRuntime} · ${movie.director}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      movie.synopsis,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    if (movie.genres.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: movie.genres
                            .take(3)
                            .map(
                              (g) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.07),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  g.name,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterSectionTitle extends StatelessWidget {
  const _FilterSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF9EA7BD),
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _ActiveFilterDot extends StatelessWidget {
  const _ActiveFilterDot({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.primarySeed.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFFFB3B6),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
