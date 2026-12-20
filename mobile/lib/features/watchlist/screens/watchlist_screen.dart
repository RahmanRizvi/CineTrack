import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/sync/sync_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/watchlist_model.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/watchlist_viewmodel.dart';

/// Screen 4: My Watchlist & Watch History Screen
class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchlistAsync = ref.watch(watchlistViewModelProvider);
    final userId = ref.watch(authViewModelProvider).user?.id;
    final items = watchlistAsync.asData?.value ?? const <WatchlistItemModel>[];

    final toWatchCount = items
        .where((i) => i.status == 'want_to_watch' || i.status == 'watching')
        .length;
    final watchedCount = items.where((i) => i.status == 'watched').length;
    final favCount = items.where((i) => i.isFavorite).length;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: CinemaAppBar(
          title: 'My Watchlist',
          subtitle: '$watchedCount watched · $toWatchCount in queue',
          leadingIcon: Icons.bookmark_rounded,
          actions: [
            CinemaAppBarAction(
              icon: Icons.add_rounded,
              tooltip: 'Browse Movies to Add',
              onTap: () => context.go('/explore'),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'To Watch ($toWatchCount)'),
              Tab(text: 'Watched ($watchedCount)'),
              Tab(text: 'Favorites ($favCount)'),
            ],
          ),
        ),
        body: Column(
          children: [
            OfflineSyncBanner(
              onSyncPressed: () async {
                await ref
                    .read(syncManagerProvider.notifier)
                    .syncNow(currentUserId: userId);
                ref.invalidate(watchlistViewModelProvider);
              },
            ),
            Expanded(
              child: watchlistAsync.when(
                loading: () => const ListItemsSkeleton(),
                error: (err, _) => ErrorRetryView(
                  message: err.toString(),
                  onRetry: () =>
                      ref.read(watchlistViewModelProvider.notifier).refresh(),
                ),
                data: (allItems) {
                  final toWatch = allItems
                      .where(
                        (i) =>
                            i.status == 'want_to_watch' ||
                            i.status == 'watching',
                      )
                      .toList();
                  final watched =
                      allItems.where((i) => i.status == 'watched').toList();
                  final favorites =
                      allItems.where((i) => i.isFavorite).toList();

                  return TabBarView(
                    children: [
                      _WatchlistTabList(
                        items: toWatch,
                        emptyIcon: Icons.bookmark_add_outlined,
                        emptyTitle: 'Your watchlist is empty',
                        emptySubtitle:
                            'Explore the catalog and bookmark films you want to watch next.',
                      ),
                      _WatchlistTabList(
                        items: watched,
                        emptyIcon: Icons.check_circle_outline_rounded,
                        emptyTitle: 'No watched movies logged yet',
                        emptySubtitle:
                            'Mark movies as watched to build your watch history and insights.',
                      ),
                      _WatchlistTabList(
                        items: favorites,
                        emptyIcon: Icons.favorite_border_rounded,
                        emptyTitle: 'No favorite films yet',
                        emptySubtitle:
                            'Tap the heart icon on movies you love to keep them here.',
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WatchlistTabList extends ConsumerWidget {
  const _WatchlistTabList({
    required this.items,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
  });

  final List<WatchlistItemModel> items;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return EmptyStateView(
        icon: emptyIcon,
        title: emptyTitle,
        subtitle: emptySubtitle,
        actionLabel: 'Explore Movies',
        onAction: () => context.go('/explore'),
      );
    }

    return RefreshIndicator(
      color: AppTheme.primarySeed,
      onRefresh: () => ref.read(watchlistViewModelProvider.notifier).refresh(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (ctx, i) => _WatchlistItemCard(item: items[i]),
          ),
        ),
      ),
    );
  }
}

class _WatchlistItemCard extends ConsumerWidget {
  const _WatchlistItemCard({required this.item});

  final WatchlistItemModel item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movie = item.movie;
    final theme = Theme.of(context);
    final isWatched = item.status == 'watched';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/movies/${item.movieId}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: MoviePosterImage(
                  title: movie?.title ?? 'Movie #${item.movieId}',
                  imageUrl: movie?.posterUrl,
                  width: 72,
                  height: 108,
                  borderRadius: 10,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            movie?.title ?? 'Movie #${item.movieId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        if (item.isPendingSync) const PendingSyncBadge(),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (movie != null)
                      Text(
                        '${movie.releaseYear} · ${movie.formattedRuntime} · ★ ${movie.averageRating > 0 ? movie.averageRating.toStringAsFixed(1) : 'NR'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        _StatusPill(
                          label: item.statusLabel,
                          color: isWatched
                              ? const Color(0xFF22C55E)
                              : AppTheme.primarySeed,
                        ),
                        _StatusPill(
                          label: item.priority.toUpperCase(),
                          color: AppTheme.cobaltAccent,
                        ),
                        if (item.watchedAt != null)
                          _StatusPill(
                            label: item.watchedAt!,
                            color: Colors.tealAccent.shade400,
                          ),
                      ],
                    ),
                    if (item.personalNote != null &&
                        item.personalNote!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        item.personalNote!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () => ref
                              .read(watchlistViewModelProvider.notifier)
                              .updateStatus(
                                item,
                                status: isWatched ? 'want_to_watch' : 'watched',
                              ),
                          icon: Icon(
                            isWatched
                                ? Icons.replay_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 16,
                          ),
                          label: Text(
                            isWatched ? 'Watchlist' : 'Mark Watched',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Favorite',
                          icon: Icon(
                            item.isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: item.isFavorite
                                ? const Color(0xFFFB7185)
                                : null,
                            size: 21,
                          ),
                          onPressed: () => ref
                              .read(watchlistViewModelProvider.notifier)
                              .updateStatus(
                                item,
                                status: item.status,
                                isFavorite: !item.isFavorite,
                              ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Remove',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 21,
                          ),
                          onPressed: () => ref
                              .read(watchlistViewModelProvider.notifier)
                              .remove(item),
                        ),
                      ],
                    ),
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
