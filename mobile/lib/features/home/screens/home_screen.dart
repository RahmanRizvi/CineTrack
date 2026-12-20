import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/sync/sync_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/movie_model.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../catalog/viewmodels/catalog_viewmodel.dart';
import '../viewmodels/home_viewmodel.dart';

/// Screen 1: Home / Discovery Dashboard (Netflix-style Spotlight + Rails)
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _heroController = PageController();
  int _heroPage = 0;

  @override
  void dispose() {
    _heroController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(homeViewModelProvider);
    final auth = ref.watch(authViewModelProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final heroHeight = screenWidth >= 800 ? 440.0 : 390.0;

    final firstName = auth.user?.name.split(' ').first;

    return Scaffold(
      appBar: CinemaAppBar(
        title: 'CINETRACK',
        subtitle:
            firstName != null ? 'Welcome back, $firstName' : 'Discover cinema',
        showAppLogo: true,
        brandTitle: true,
        actions: [
          CinemaAppBarAction(
            icon: Icons.search_rounded,
            tooltip: 'Search Catalog',
            onTap: () => context.go('/explore'),
          ),
          CinemaAppBarAction(
            icon: Icons.bookmark_outline_rounded,
            tooltip: 'My Watchlist',
            onTap: () => context.go('/watchlist'),
          ),
        ],
      ),
      body: Column(
        children: [
          OfflineSyncBanner(
            onSyncPressed: () async {
              await ref
                  .read(syncManagerProvider.notifier)
                  .syncNow(currentUserId: auth.user?.id);
              ref.invalidate(homeViewModelProvider);
            },
          ),
          Expanded(
            child: homeAsync.when(
              loading: () => const HomeFeedSkeleton(),
              error: (err, _) => ErrorRetryView(
                message: err.toString(),
                onRetry: () =>
                    ref.read(homeViewModelProvider.notifier).refresh(),
              ),
              data: (feed) => RefreshIndicator(
                color: AppTheme.primarySeed,
                onRefresh: () =>
                    ref.read(homeViewModelProvider.notifier).refresh(),
                child: CustomScrollView(
                  slivers: [
                    // Full-bleed Netflix-style Hero Spotlight
                    SliverToBoxAdapter(
                      child: Stack(
                        children: [
                          if (feed.featured.isNotEmpty)
                            SizedBox(
                              height: heroHeight - 40,
                              child: PageView.builder(
                                controller: _heroController,
                                itemCount: feed.featured.length,
                                onPageChanged: (i) =>
                                    setState(() => _heroPage = i),
                                itemBuilder: (ctx, i) => _NetflixHeroBanner(
                                  movie: feed.featured[i],
                                  onDetails: () =>
                                      ctx.push('/movies/${feed.featured[i].id}'),
                                  onExplore: () => ctx.go('/explore'),
                                ),
                              ),
                            )
                          else
                            const SizedBox(height: 40),

                          // Hero Page Indicator Dots
                          if (feed.featured.length > 1)
                            Positioned(
                              bottom: 12,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  feed.featured.length,
                                  (i) {
                                    final active = i == _heroPage;
                                    return AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      width: active ? 20 : 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: active
                                            ? AppTheme.primarySeed
                                            : Colors.white
                                                .withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Genre Quick Pills Strip
                    if (feed.genres.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: SizedBox(
                            height: 40,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: feed.genres.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (ctx, i) {
                                final g = feed.genres[i];
                                return ActionChip(
                                  label: Text(g.name),
                                  onPressed: () {
                                    ref
                                        .read(catalogViewModelProvider.notifier)
                                        .applyGenreFilter(g.id);
                                    ctx.go('/explore');
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ),

                    // Up Next in Your Watchlist
                    if (feed.upNext.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Column(
                          children: [
                            CinemaSectionHeader(
                              title: 'Continue & Up Next',
                              subtitle: 'Queued in your personal watchlist',
                              actionLabel: 'Watchlist',
                              onAction: () => context.go('/watchlist'),
                            ),
                            SizedBox(
                              height: 264,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: feed.upNext.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (ctx, i) {
                                  final item = feed.upNext[i];
                                  if (item.movie == null) {
                                    return const SizedBox.shrink();
                                  }
                                  return MoviePosterCard(
                                    movie: item.movie!,
                                    badgeText: item.status == 'watching'
                                        ? 'WATCHING'
                                        : item.priority.toUpperCase(),
                                    onTap: () =>
                                        ctx.push('/movies/${item.movieId}'),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Top 10 Rated Movies
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          CinemaSectionHeader(
                            title: 'Top Rated Cinema',
                            subtitle: 'Highest rated titles on CineTrack',
                            actionLabel: 'Explore',
                            onAction: () => context.go('/explore'),
                          ),
                          if (feed.topRated.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('No movies available yet.'),
                            )
                          else
                            SizedBox(
                              height: 264,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: feed.topRated.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (ctx, i) => MoviePosterCard(
                                  movie: feed.topRated[i],
                                  rankNumber: i < 10 ? i + 1 : null,
                                  onTap: () => ctx
                                      .push('/movies/${feed.topRated[i].id}'),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Recently Added
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          CinemaSectionHeader(
                            title: 'Recently Added',
                            subtitle: 'Fresh arrivals in the catalog',
                            actionLabel: 'Browse All',
                            onAction: () => context.go('/explore'),
                          ),
                          SizedBox(
                            height: 264,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: feed.recentlyAdded.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (ctx, i) => MoviePosterCard(
                                movie: feed.recentlyAdded[i],
                                onTap: () => ctx.push(
                                  '/movies/${feed.recentlyAdded[i].id}',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NetflixHeroBanner extends StatelessWidget {
  const _NetflixHeroBanner({
    required this.movie,
    required this.onDetails,
    required this.onExplore,
  });

  final MovieModel movie;
  final VoidCallback onDetails;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return GestureDetector(
      onTap: onDetails,
      child: Stack(
        fit: StackFit.expand,
        children: [
          MoviePosterImage(
            title: movie.title,
            imageUrl: movie.backdropUrl ?? movie.posterUrl,
            borderRadius: 0,
          ),
          // Top + Bottom Editorial Cinema Scrim
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.30, 0.72, 1.0],
                colors: [
                  Colors.black.withValues(alpha: 0.72),
                  Colors.black.withValues(alpha: 0.12),
                  bg.withValues(alpha: 0.78),
                  bg,
                ],
              ),
            ),
          ),
          // Bottom Hero Metadata & CTAs
          Positioned(
            left: 18,
            right: 18,
            bottom: 32,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.goldAccent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: Colors.black,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            movie.averageRating > 0
                                ? movie.averageRating.toStringAsFixed(1)
                                : 'FEATURED',
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${movie.releaseYear} · ${movie.formattedRuntime}',
                      style: const TextStyle(
                        color: Color(0xFFD5DAE8),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  movie.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    height: 1.12,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  movie.genres.map((g) => g.name).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFB3BBD0),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onDetails,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primarySeed,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                        ),
                        icon: const Icon(Icons.info_outline_rounded, size: 19),
                        label: const Text('View Details'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: onExplore,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                        ),
                        icon: const Icon(Icons.explore_outlined, size: 19),
                        label: const Text('Browse All'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
