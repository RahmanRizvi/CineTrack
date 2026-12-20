import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/review_model.dart';
import '../viewmodels/my_reviews_viewmodel.dart';

/// Screen 6: My Reviews & Ratings Journal
class MyReviewsScreen extends ConsumerWidget {
  const MyReviewsScreen({super.key});

  Future<void> _editReview(
    BuildContext context,
    WidgetRef ref,
    ReviewModel review,
  ) async {
    var rating = review.rating;
    String? ratingError;
    final titleCtrl = TextEditingController(text: review.title ?? '');
    final bodyCtrl = TextEditingController(text: review.body ?? '');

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
                            child: Text(
                              'Edit Review · ${review.movie?.title ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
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
                          hintText: 'Headline',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Your Review (optional)',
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
                          hintText: 'Share your thoughts...',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primarySeed,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          if (rating < 0.5) {
                            setModalState(() {
                              ratingError =
                                  'Please select a star rating before saving.';
                            });
                            return;
                          }
                          Navigator.pop(ctx);
                          await ref
                              .read(myReviewsViewModelProvider.notifier)
                              .updateReview(
                                review: review,
                                rating: rating,
                                title: titleCtrl.text,
                                body: bodyCtrl.text,
                              );
                        },
                        child: const Text('Save Changes'),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(myReviewsViewModelProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: CinemaAppBar(
        title: 'My Reviews & Ratings',
        subtitle:
            '${state.reviews.length} published ${state.reviews.length == 1 ? 'review' : 'reviews'}',
        showBackButton: true,
      ),
      body: Column(
        children: [
          const OfflineSyncBanner(),
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('All'),
                    selected: state.ratingFilter == null,
                    onSelected: (_) => ref
                        .read(myReviewsViewModelProvider.notifier)
                        .load(ratingFilter: null, keepFilter: false),
                  ),
                ),
                for (final star in [5, 4, 3, 2, 1])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text('$star ★'),
                      selected: state.ratingFilter == star,
                      onSelected: (_) => ref
                          .read(myReviewsViewModelProvider.notifier)
                          .load(ratingFilter: star, keepFilter: false),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: state.isLoading
                ? const ListItemsSkeleton()
                : state.reviews.isEmpty
                    ? EmptyStateView(
                        icon: Icons.rate_review_outlined,
                        title: 'No reviews yet',
                        subtitle: state.ratingFilter == null
                            ? 'Open any movie to log your star rating and written review.'
                            : 'You have no ${state.ratingFilter}-star reviews yet.',
                      )
                    : RefreshIndicator(
                        color: AppTheme.primarySeed,
                        onRefresh: () =>
                            ref.read(myReviewsViewModelProvider.notifier).load(),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 820),
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: state.reviews.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (ctx, i) {
                                final review = state.reviews[i];
                                final movie = review.movie;
                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              onTap: () => ctx.push(
                                                '/movies/${review.movieId}',
                                              ),
                                              child: MoviePosterImage(
                                                title: movie?.title ??
                                                    'Movie #${review.movieId}',
                                                imageUrl: movie?.posterUrl,
                                                width: 52,
                                                height: 78,
                                                borderRadius: 8,
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          movie?.title ??
                                                              'Movie #${review.movieId}',
                                                          style: theme.textTheme
                                                              .titleSmall
                                                              ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            fontSize: 15,
                                                          ),
                                                        ),
                                                      ),
                                                      if (review.isPendingSync)
                                                        const PendingSyncBadge(),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 5),
                                                  StarRatingDisplay(
                                                    rating: review.rating,
                                                    size: 17,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Edit',
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 20,
                                              ),
                                              onPressed: () => _editReview(
                                                context,
                                                ref,
                                                review,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Delete',
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                                size: 20,
                                              ),
                                              onPressed: () async {
                                                final confirmed =
                                                    await showDialog<bool>(
                                                  context: context,
                                                  builder: (dCtx) =>
                                                      AlertDialog(
                                                    title: const Text(
                                                      'Delete Review?',
                                                    ),
                                                    content: const Text(
                                                      'This removes your rating and review from this movie.',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                          dCtx,
                                                          false,
                                                        ),
                                                        child: const Text(
                                                          'Cancel',
                                                        ),
                                                      ),
                                                      FilledButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                          dCtx,
                                                          true,
                                                        ),
                                                        child: const Text(
                                                          'Delete',
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (confirmed == true) {
                                                  await ref
                                                      .read(
                                                        myReviewsViewModelProvider
                                                            .notifier,
                                                      )
                                                      .deleteReview(review);
                                                }
                                              },
                                            ),
                                          ],
                                        ),
                                        if (review.title != null &&
                                            review.title!.isNotEmpty) ...[
                                          const SizedBox(height: 12),
                                          Text(
                                            review.title!,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                        if (review.body != null &&
                                            review.body!.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            review.body!,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              color: theme
                                                  .colorScheme.onSurfaceVariant,
                                              height: 1.45,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
