import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/models/review_model.dart';
import '../viewmodels/admin_viewmodel.dart';
import 'movie_editor_screen.dart';

/// Screen 8: Catalog & Moderation Studio (Role-Gated)
class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _reviewSearchCtrl = TextEditingController();
  String _reviewQuery = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _reviewSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openMovieEditor({MovieModel? existing}) async {
    final genres = ref.read(adminViewModelProvider).genres;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => MovieEditorScreen(
          existing: existing,
          genres: genres,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteReview(ReviewModel review) async {
    if (review.serverId == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Remove Review?'),
        content: Text(
          'Remove ${review.authorName}\'s review for "${review.movie?.title ?? 'this movie'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref
          .read(adminViewModelProvider.notifier)
          .moderateDeleteReview(review.serverId!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review removed by moderator')),
        );
      }
    }
  }

  List<_MovieReviewGroup> _groupReviewsByMovie(List<ReviewModel> reviews) {
    final q = _reviewQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? reviews
        : reviews.where((r) {
            final movieTitle = (r.movie?.title ?? '').toLowerCase();
            final author = r.authorName.toLowerCase();
            final title = (r.title ?? '').toLowerCase();
            final body = (r.body ?? '').toLowerCase();
            return movieTitle.contains(q) ||
                author.contains(q) ||
                title.contains(q) ||
                body.contains(q);
          }).toList();

    final map = <int, List<ReviewModel>>{};
    for (final r in filtered) {
      map.putIfAbsent(r.movieId, () => []).add(r);
    }

    final groups = map.entries.map((entry) {
      final list = entry.value;
      final movie = list.first.movie;
      final avg = list.isEmpty
          ? 0.0
          : list.map((r) => r.rating).reduce((a, b) => a + b) / list.length;
      return _MovieReviewGroup(
        movieId: entry.key,
        movie: movie,
        reviews: list,
        averageRating: avg,
      );
    }).toList();

    groups.sort((a, b) => b.reviews.length.compareTo(a.reviews.length));
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminViewModelProvider);
    final reviewGroups = _groupReviewsByMovie(state.reviews);

    return Scaffold(
      appBar: CinemaAppBar(
        title: 'Curator Studio',
        subtitle: '${state.movies.length} movies · ${state.reviews.length} reviews',
        showBackButton: true,
        actions: [
          CinemaAppBarAction(
            icon: Icons.refresh_rounded,
            tooltip: 'Refresh Studio',
            onTap: () => ref.read(adminViewModelProvider.notifier).loadAll(),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: [
            Tab(text: 'Catalog (${state.movies.length})'),
            Tab(text: 'Reviews (${state.reviews.length})'),
          ],
        ),
      ),
      floatingActionButton: _tabCtrl.index == 0
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.primarySeed,
              foregroundColor: Colors.white,
              onPressed: () => _openMovieEditor(),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Add Movie',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: state.isLoading
          ? const ListItemsSkeleton()
          : state.error != null
              ? ErrorRetryView(
                  message: state.error!,
                  onRetry: () =>
                      ref.read(adminViewModelProvider.notifier).loadAll(),
                )
              : TabBarView(
                  controller: _tabCtrl,
                  children: [
                    // Tab 1: Movie Catalog CRUD
                    RefreshIndicator(
                      color: AppTheme.primarySeed,
                      onRefresh: () =>
                          ref.read(adminViewModelProvider.notifier).loadAll(),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 820),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                            itemCount: state.movies.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (ctx, i) {
                              final movie = state.movies[i];
                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  leading: MoviePosterImage(
                                    title: movie.title,
                                    imageUrl: movie.posterUrl,
                                    width: 46,
                                    height: 68,
                                    borderRadius: 8,
                                  ),
                                  title: Text(
                                    movie.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${movie.releaseYear} · ${movie.director} · ★ ${movie.averageRating.toStringAsFixed(1)}',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Edit Movie',
                                        icon: const Icon(Icons.edit_outlined),
                                        onPressed: () =>
                                            _openMovieEditor(existing: movie),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete Movie',
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Colors.redAccent,
                                        ),
                                        onPressed: () async {
                                          final ok = await showDialog<bool>(
                                            context: context,
                                            builder: (dCtx) => AlertDialog(
                                              title:
                                                  const Text('Delete Movie?'),
                                              content: Text(
                                                'Remove "${movie.title}" from the catalog?',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                    dCtx,
                                                    false,
                                                  ),
                                                  child: const Text('Cancel'),
                                                ),
                                                FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(dCtx, true),
                                                  child: const Text('Delete'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (ok == true) {
                                            await ref
                                                .read(
                                                  adminViewModelProvider
                                                      .notifier,
                                                )
                                                .deleteMovie(movie.id);
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),

                    // Tab 2: Movie-Grouped Review Moderation
                    Column(
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 820),
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 12, 16, 6),
                              child: TextField(
                                controller: _reviewSearchCtrl,
                                onChanged: (v) =>
                                    setState(() => _reviewQuery = v),
                                decoration: InputDecoration(
                                  hintText:
                                      'Filter reviews by movie or reviewer...',
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    size: 20,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(999),
                                    borderSide: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.10),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(999),
                                    borderSide: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.10),
                                    ),
                                  ),
                                  suffixIcon: _reviewQuery.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                          onPressed: () {
                                            _reviewSearchCtrl.clear();
                                            setState(() => _reviewQuery = '');
                                          },
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: RefreshIndicator(
                            color: AppTheme.primarySeed,
                            onRefresh: () => ref
                                .read(adminViewModelProvider.notifier)
                                .loadAll(),
                            child: reviewGroups.isEmpty
                                ? EmptyStateView(
                                    icon: Icons.verified_user_outlined,
                                    title: _reviewQuery.isEmpty
                                        ? 'No reviews yet'
                                        : 'No matching reviews',
                                    subtitle: _reviewQuery.isEmpty
                                        ? 'Community reviews grouped by movie will appear here.'
                                        : 'Try searching for a different movie or reviewer.',
                                  )
                                : Center(
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 820),
                                      child: ListView.separated(
                                        padding: const EdgeInsets.fromLTRB(
                                          16,
                                          8,
                                          16,
                                          28,
                                        ),
                                        itemCount: reviewGroups.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(height: 12),
                                        itemBuilder: (ctx, i) =>
                                            _MovieReviewsAccordionCard(
                                          group: reviewGroups[i],
                                          initiallyExpanded: i == 0,
                                          onDeleteReview: _confirmDeleteReview,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}

class _MovieReviewGroup {
  const _MovieReviewGroup({
    required this.movieId,
    required this.movie,
    required this.reviews,
    required this.averageRating,
  });

  final int movieId;
  final MovieModel? movie;
  final List<ReviewModel> reviews;
  final double averageRating;
}

class _MovieReviewsAccordionCard extends StatelessWidget {
  const _MovieReviewsAccordionCard({
    required this.group,
    required this.initiallyExpanded,
    required this.onDeleteReview,
  });

  final _MovieReviewGroup group;
  final bool initiallyExpanded;
  final ValueChanged<ReviewModel> onDeleteReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final movie = group.movie;
    final title = movie?.title ?? 'Movie #${group.movieId}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          leading: MoviePosterImage(
            title: title,
            imageUrl: movie?.posterUrl,
            width: 46,
            height: 68,
            borderRadius: 8,
          ),
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (movie != null)
                  Text(
                    '${movie.releaseYear}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.goldAccent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: AppTheme.goldAccent,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        group.averageRating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: AppTheme.goldAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer
                        .withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${group.reviews.length} ${group.reviews.length == 1 ? 'review' : 'reviews'}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          children: [
            Divider(color: Colors.white.withValues(alpha: 0.08), height: 18),
            ...List.generate(group.reviews.length, (idx) {
              final review = group.reviews[idx];
              return Container(
                margin: EdgeInsets.only(
                  bottom: idx == group.reviews.length - 1 ? 0 : 10,
                ),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.035),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            review.authorName.isNotEmpty
                                ? review.authorName[0].toUpperCase()
                                : 'U',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                review.authorName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              StarRatingDisplay(
                                rating: review.rating,
                                size: 14,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove Review',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                          onPressed: () => onDeleteReview(review),
                        ),
                      ],
                    ),
                    if (review.title != null && review.title!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        review.title!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    if (review.body != null && review.body!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        review.body!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
