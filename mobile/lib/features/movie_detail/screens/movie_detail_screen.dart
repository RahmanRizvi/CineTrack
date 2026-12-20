import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/models/review_model.dart';
import '../../collections/viewmodels/collections_viewmodel.dart';
import '../viewmodels/movie_detail_viewmodel.dart';

/// Screen 3: Movie Detail Screen (Immersive Theatrical Showcase)
class MovieDetailScreen extends ConsumerWidget {
  const MovieDetailScreen({super.key, required this.movieId});

  final int movieId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(movieDetailViewModelProvider(movieId));

    return Scaffold(
      body: detailAsync.when(
        loading: () => const _DetailSkeleton(),
        error: (err, _) => Scaffold(
          appBar: AppBar(title: const Text('Movie Details')),
          body: ErrorRetryView(
            message: err.toString(),
            onRetry: () => ref
                .read(movieDetailViewModelProvider(movieId).notifier)
                .refresh(),
          ),
        ),
        data: (detail) => _MovieDetailBody(detail: detail),
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        CinemaShimmerBox(height: 290, borderRadius: 0),
        Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CinemaShimmerBox(width: 112, height: 168, borderRadius: 14),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CinemaShimmerBox(height: 24, borderRadius: 6),
                        SizedBox(height: 10),
                        CinemaShimmerBox(width: 120, height: 16, borderRadius: 6),
                        SizedBox(height: 12),
                        CinemaShimmerBox(width: 160, height: 22, borderRadius: 8),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),
              CinemaShimmerBox(height: 48, borderRadius: 12),
              SizedBox(height: 20),
              CinemaShimmerBox(height: 90, borderRadius: 14),
            ],
          ),
        ),
      ],
    );
  }
}

class _MovieDetailBody extends ConsumerWidget {
  const _MovieDetailBody({required this.detail});

  final MovieDetailModel detail;

  Future<void> _showWatchlistSheet(BuildContext context, WidgetRef ref) async {
    final existing = detail.userWatchlist;
    var status = existing?.status ?? 'want_to_watch';
    var priority = existing?.priority ?? 'medium';
    var isFav = existing?.isFavorite ?? false;
    final noteCtrl = TextEditingController(text: existing?.personalNote ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Track Movie' : 'Update Watch Status',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'want_to_watch',
                      label: Text('Watchlist'),
                    ),
                    ButtonSegment(value: 'watching', label: Text('Watching')),
                    ButtonSegment(value: 'watched', label: Text('Watched')),
                  ],
                  selected: {status},
                  onSelectionChanged: (s) =>
                      setModalState(() => status = s.first),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(
                      value: 'high',
                      child: Text('High Priority'),
                    ),
                    DropdownMenuItem(
                      value: 'medium',
                      child: Text('Medium Priority'),
                    ),
                    DropdownMenuItem(value: 'low', child: Text('Low Priority')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => priority = v);
                  },
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mark as Favorite'),
                  value: isFav,
                  onChanged: (v) => setModalState(() => isFav = v),
                ),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Personal Note (optional)',
                    hintText: 'e.g. Watch with surround sound...',
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (existing != null) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await ref
                                .read(
                                  movieDetailViewModelProvider(detail.movie.id)
                                      .notifier,
                                )
                                .removeWatchlist();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Removed from watchlist'),
                                ),
                              );
                            }
                          },
                          child: const Text('Remove'),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await ref
                              .read(
                                movieDetailViewModelProvider(detail.movie.id)
                                    .notifier,
                              )
                              .saveWatchlist(
                                status: status,
                                priority: priority,
                                isFavorite: isFav,
                                personalNote: noteCtrl.text,
                              );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Watch status saved'),
                              ),
                            );
                          }
                        },
                        child: const Text('Save'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showReviewSheet(BuildContext context, WidgetRef ref) async {
    final existing = detail.userReview;
    // Start blank (0.0) for new reviews so user explicitly chooses their star rating
    var rating = existing?.rating ?? 0.0;
    String? ratingError;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final bodyCtrl = TextEditingController(text: existing?.body ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final theme = Theme.of(ctx);
          return Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  existing == null
                                      ? 'Rate & Review'
                                      : 'Edit Your Review',
                                  style: theme.textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  detail.movie.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      StarRatingInput(
                        rating: rating,
                        errorText: ratingError,
                        onChanged: (v) => setModalState(() {
                          rating = v;
                          ratingError = null;
                        }),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Headline (optional)',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Sum up your impression in a few words...',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Your Thoughts (optional)',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: bodyCtrl,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          hintText:
                              'Share your take on direction, pacing, and cast...',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          if (existing != null) ...[
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  Navigator.pop(ctx);
                                  await ref
                                      .read(
                                        movieDetailViewModelProvider(
                                          detail.movie.id,
                                        ).notifier,
                                      )
                                      .deleteOwnReview();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Review deleted'),
                                      ),
                                    );
                                  }
                                },
                                child: const Text('Delete'),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            flex: 2,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.primarySeed,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                if (rating < 0.5) {
                                  setModalState(() {
                                    ratingError =
                                        'Please select a star rating before submitting.';
                                  });
                                  return;
                                }
                                Navigator.pop(ctx);
                                await ref
                                    .read(
                                      movieDetailViewModelProvider(
                                        detail.movie.id,
                                      ).notifier,
                                    )
                                    .saveReview(
                                      rating: rating,
                                      title: titleCtrl.text,
                                      body: bodyCtrl.text,
                                    );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Review saved'),
                                    ),
                                  );
                                }
                              },
                              child: Text(
                                existing == null
                                    ? 'Submit Review'
                                    : 'Update Review',
                              ),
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
      ),
    );
  }

  Future<void> _showAddToCollectionSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await ref
        .read(collectionsViewModelProvider.future)
        .catchError((_) => <MovieCollectionModel>[]);
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, modalRef, _) {
          final colAsync = modalRef.watch(collectionsViewModelProvider);
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add to Custom List',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                colAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text(e.toString()),
                  data: (list) {
                    if (list.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'You have no custom lists yet. Create one from the Lists tab.',
                          style: Theme.of(ctx).textTheme.bodyMedium,
                        ),
                      );
                    }
                    return Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final col = list[i];
                          final hasMovie =
                              col.movieIds.contains(detail.movie.id);
                          return CheckboxListTile(
                            value: hasMovie,
                            activeColor: AppTheme.primarySeed,
                            title: Text(
                              col.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text('${col.moviesCount} movie(s)'),
                            onChanged: (checked) async {
                              if (checked == true) {
                                await modalRef
                                    .read(collectionsViewModelProvider.notifier)
                                    .addMovie(col, detail.movie);
                              } else {
                                await modalRef
                                    .read(collectionsViewModelProvider.notifier)
                                    .removeMovie(col, detail.movie.id);
                              }
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movie = detail.movie;
    final wl = detail.userWatchlist;
    final theme = Theme.of(context);
    final isWatched = wl?.status == 'watched';

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 300,
          pinned: true,
          backgroundColor: const Color(0xFF0D101A),
          leadingWidth: 58,
          leading: Padding(
            padding: const EdgeInsets.only(left: 14, top: 8, bottom: 8),
            child: CinemaAppBarAction(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14, top: 8, bottom: 8),
              child: CinemaAppBarAction(
                icon: wl?.isFavorite == true
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                iconColor:
                    wl?.isFavorite == true ? const Color(0xFFFB7185) : Colors.white,
                isActive: wl?.isFavorite == true,
                tooltip: 'Toggle Favorite',
                onTap: () => ref
                    .read(movieDetailViewModelProvider(movie.id).notifier)
                    .saveWatchlist(
                      status: wl?.status ?? 'want_to_watch',
                      priority: wl?.priority ?? 'medium',
                      isFavorite: !(wl?.isFavorite ?? false),
                      personalNote: wl?.personalNote,
                      watchedAt: wl?.watchedAt,
                    ),
              ),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                MoviePosterImage(
                  title: movie.title,
                  imageUrl: movie.backdropUrl ?? movie.posterUrl,
                  borderRadius: 0,
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.4, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.45),
                        Colors.black.withValues(alpha: 0.25),
                        theme.scaffoldBackgroundColor,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const OfflineSyncBanner(),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.55),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: MoviePosterImage(
                            title: movie.title,
                            imageUrl: movie.posterUrl,
                            width: 116,
                            height: 174,
                            borderRadius: 13,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                movie.title,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.4,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${movie.releaseYear} · ${movie.formattedRuntime}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.goldAccent
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppTheme.goldAccent
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      color: AppTheme.goldAccent,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      movie.averageRating > 0
                                          ? '${movie.averageRating.toStringAsFixed(1)} / 5.0'
                                          : 'Not Rated',
                                      style: const TextStyle(
                                        color: AppTheme.goldAccent,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '(${movie.reviewsCount})',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: movie.genres
                                    .map(
                                      (g) => Chip(
                                        label: Text(
                                          g.name,
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Primary 3-Button Action Dock
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _showWatchlistSheet(context, ref),
                            style: FilledButton.styleFrom(
                              backgroundColor: isWatched
                                  ? const Color(0xFF15803D)
                                  : AppTheme.primarySeed,
                              foregroundColor: Colors.white,
                            ),
                            icon: Icon(
                              wl == null
                                  ? Icons.bookmark_add_outlined
                                  : isWatched
                                      ? Icons.check_circle_rounded
                                      : Icons.bookmark_rounded,
                            ),
                            label: Text(
                              wl == null ? 'Add to Watchlist' : wl.statusLabel,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton.filledTonal(
                            tooltip: 'Favorite',
                            onPressed: () => ref
                                .read(
                                  movieDetailViewModelProvider(movie.id)
                                      .notifier,
                                )
                                .saveWatchlist(
                                  status: wl?.status ?? 'want_to_watch',
                                  priority: wl?.priority ?? 'medium',
                                  isFavorite: !(wl?.isFavorite ?? false),
                                  personalNote: wl?.personalNote,
                                  watchedAt: wl?.watchedAt,
                                ),
                            icon: Icon(
                              wl?.isFavorite == true
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: wl?.isFavorite == true
                                  ? const Color(0xFFFB7185)
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton.filledTonal(
                            tooltip: 'Add to Custom List',
                            onPressed: () =>
                                _showAddToCollectionSheet(context, ref),
                            icon: const Icon(Icons.playlist_add_rounded),
                          ),
                        ),
                      ],
                    ),
                    if (wl != null && wl.isPendingSync) ...[
                      const SizedBox(height: 10),
                      const PendingSyncBadge(),
                    ],
                    const SizedBox(height: 24),

                    Text(
                      'Synopsis',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      movie.synopsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        height: 1.55,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _MetaRow(
                              icon: Icons.movie_filter_outlined,
                              label: 'Director',
                              value: movie.director,
                            ),
                            const Divider(height: 22),
                            _MetaRow(
                              icon: Icons.groups_outlined,
                              label: 'Starring',
                              value: movie.castSummary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Community Reviews (${detail.recentReviews.length})',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => _showReviewSheet(context, ref),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          icon: Icon(
                            detail.userReview == null
                                ? Icons.rate_review_outlined
                                : Icons.edit_outlined,
                            size: 17,
                          ),
                          label: Text(
                            detail.userReview == null
                                ? 'Write Review'
                                : 'Edit Mine',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (detail.recentReviews.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Center(
                            child: Text(
                              'Be the first to rate and review ${movie.title}.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      ...detail.recentReviews.map((r) => _ReviewCard(review: r)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: const Color(0xFFFF8A8F)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final ReviewModel review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    review.authorName.isNotEmpty
                        ? review.authorName[0].toUpperCase()
                        : 'C',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            review.authorName,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (review.isMine) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'YOU',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      StarRatingDisplay(rating: review.rating, size: 15),
                    ],
                  ),
                ),
                if (review.isPendingSync) const PendingSyncBadge(),
              ],
            ),
            if (review.title != null && review.title!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                review.title!,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
            if (review.body != null && review.body!.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                review.body!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
