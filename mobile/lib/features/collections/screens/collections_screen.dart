import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/sync/sync_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/collection_model.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/collections_viewmodel.dart';

/// Screen 5: Custom Movie Collections (Poster Mosaic Cards)
class CollectionsScreen extends ConsumerWidget {
  const CollectionsScreen({super.key});

  Future<void> _openEditorDialog(
    BuildContext context,
    WidgetRef ref, {
    MovieCollectionModel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final formKey = GlobalKey<FormState>();
    const quickIdeas = [
      'Weekend Binge',
      'Sci-Fi Essentials',
      'Top Thrillers',
      'Comfort Films',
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
                constraints: const BoxConstraints(maxWidth: 540),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    4,
                    22,
                    MediaQuery.of(ctx).viewInsets.bottom + 26,
                  ),
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Sheet Header with Cinema Icon Badge
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.playlist_add_rounded,
                                  color: Color(0xFFFF8A8F),
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      existing == null
                                          ? 'Create Custom List'
                                          : 'Edit Custom List',
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    Text(
                                      'Organize films by mood, director, or marathon theme',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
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
                          const SizedBox(height: 22),

                          // List Name Field
                          Text(
                            'List Name',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: nameCtrl,
                            autofocus: existing == null,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              hintText: 'e.g. Mind-Bending Sci-Fi',
                              prefixIcon: Icon(
                                Icons.collections_bookmark_outlined,
                                size: 20,
                              ),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Please enter a list name'
                                : null,
                          ),

                          if (existing == null) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: quickIdeas
                                  .map(
                                    (idea) => ActionChip(
                                      label: Text(idea),
                                      onPressed: () {
                                        nameCtrl.text = idea;
                                        setModalState(() {});
                                      },
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],

                          const SizedBox(height: 18),

                          // Description Field
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Description',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                'Optional',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: descCtrl,
                            minLines: 3,
                            maxLines: 4,
                            style: const TextStyle(height: 1.45),
                            decoration: const InputDecoration(
                              hintText:
                                  'What kind of movies belong in this collection?',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Cancel'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: FilledButton.icon(
                                  onPressed: () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
                                    Navigator.pop(ctx);
                                    if (existing == null) {
                                      await ref
                                          .read(
                                            collectionsViewModelProvider
                                                .notifier,
                                          )
                                          .createCollection(
                                            name: nameCtrl.text,
                                            description: descCtrl.text,
                                          );
                                    } else {
                                      await ref
                                          .read(
                                            collectionsViewModelProvider
                                                .notifier,
                                          )
                                          .updateCollection(
                                            collection: existing,
                                            name: nameCtrl.text,
                                            description: descCtrl.text,
                                          );
                                    }
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.primarySeed,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: Icon(
                                    existing == null
                                        ? Icons.add_rounded
                                        : Icons.check_rounded,
                                    size: 19,
                                  ),
                                  label: Text(
                                    existing == null
                                        ? 'Create List'
                                        : 'Save Changes',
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
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colAsync = ref.watch(collectionsViewModelProvider);
    final userId = ref.watch(authViewModelProvider).user?.id;

    final count = colAsync.asData?.value.length ?? 0;

    return Scaffold(
      appBar: CinemaAppBar(
        title: 'Custom Lists',
        subtitle: '$count curated ${count == 1 ? 'collection' : 'collections'}',
        leadingIcon: Icons.collections_bookmark_rounded,
        actions: [
          CinemaAppBarAction(
            icon: Icons.add_rounded,
            tooltip: 'New Custom List',
            onTap: () => _openEditorDialog(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primarySeed,
        foregroundColor: Colors.white,
        onPressed: () => _openEditorDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New List',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          OfflineSyncBanner(
            onSyncPressed: () async {
              await ref
                  .read(syncManagerProvider.notifier)
                  .syncNow(currentUserId: userId);
              ref.invalidate(collectionsViewModelProvider);
            },
          ),
          Expanded(
            child: colAsync.when(
              loading: () => const ListItemsSkeleton(),
              error: (err, _) => ErrorRetryView(
                message: err.toString(),
                onRetry: () =>
                    ref.read(collectionsViewModelProvider.notifier).refresh(),
              ),
              data: (collections) {
                if (collections.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.collections_bookmark_outlined,
                    title: 'No custom lists yet',
                    subtitle:
                        'Curate personal movie lists like "Mind-Bending Sci-Fi" or "Friday Night Thrillers".',
                    actionLabel: 'Create First List',
                    onAction: () => _openEditorDialog(context, ref),
                  );
                }

                return RefreshIndicator(
                  color: AppTheme.primarySeed,
                  onRefresh: () =>
                      ref.read(collectionsViewModelProvider.notifier).refresh(),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                        itemCount: collections.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (ctx, i) {
                          final col = collections[i];
                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () =>
                                  ctx.push('/collections/${col.localId}'),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    _PosterMosaicThumb(
                                      posters: col.previewPosters,
                                      fallbackTitle: col.name,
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
                                                  col.name,
                                                  style: Theme.of(ctx)
                                                      .textTheme
                                                      .titleMedium
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                ),
                                              ),
                                              if (col.isPendingSync)
                                                const PendingSyncBadge(),
                                            ],
                                          ),
                                          if (col.description != null &&
                                              col.description!.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              col.description!,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(ctx)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: Theme.of(ctx)
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                          const SizedBox(height: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Theme.of(ctx)
                                                  .colorScheme
                                                  .primaryContainer
                                                  .withValues(alpha: 0.7),
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              '${col.moviesCount} ${col.moviesCount == 1 ? 'film' : 'films'}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: Theme.of(ctx)
                                                    .colorScheme
                                                    .onPrimaryContainer,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (value) async {
                                        if (value == 'edit') {
                                          await _openEditorDialog(
                                            context,
                                            ref,
                                            existing: col,
                                          );
                                        } else if (value == 'delete') {
                                          await ref
                                              .read(
                                                collectionsViewModelProvider
                                                    .notifier,
                                              )
                                              .deleteCollection(col);
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit List'),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete List'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterMosaicThumb extends StatelessWidget {
  const _PosterMosaicThumb({
    required this.posters,
    required this.fallbackTitle,
  });

  final List<String> posters;
  final String fallbackTitle;

  @override
  Widget build(BuildContext context) {
    if (posters.isEmpty) {
      return Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: const Color(0xFF18181D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF27272E)),
        ),
        child: Icon(
          Icons.local_movies_rounded,
          color: Colors.white.withValues(alpha: 0.65),
          size: 28,
        ),
      );
    }

    if (posters.length == 1) {
      return MoviePosterImage(
        title: fallbackTitle,
        imageUrl: posters.first,
        width: 72,
        height: 72,
        borderRadius: 14,
      );
    }

    final tiles = List<String?>.generate(
      4,
      (i) => i < posters.length ? posters[i] : posters[i % posters.length],
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 72,
        height: 72,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 1.5,
            crossAxisSpacing: 1.5,
          ),
          itemCount: 4,
          itemBuilder: (_, i) => MoviePosterImage(
            title: fallbackTitle,
            imageUrl: tiles[i],
            borderRadius: 0,
          ),
        ),
      ),
    );
  }
}

/// Sub-view of Screen 5: Inspect & manage movies inside a collection
class CollectionDetailScreen extends ConsumerWidget {
  const CollectionDetailScreen({super.key, required this.localId});

  final String localId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colAsync = ref.watch(collectionsViewModelProvider);

    return colAsync.when(
      loading: () => const Scaffold(body: ListItemsSkeleton()),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Custom List')),
        body: ErrorRetryView(
          message: err.toString(),
          onRetry: () =>
              ref.read(collectionsViewModelProvider.notifier).refresh(),
        ),
      ),
      data: (list) {
        final col = list.where((c) => c.localId == localId).firstOrNull;
        if (col == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Custom List')),
            body: const EmptyStateView(
              icon: Icons.folder_off_outlined,
              title: 'List not found',
              subtitle: 'This custom list may have been removed.',
            ),
          );
        }

        return Scaffold(
          appBar: CinemaAppBar(
            title: col.name,
            subtitle:
                '${col.moviesCount} ${col.moviesCount == 1 ? 'film' : 'films'}',
            showBackButton: true,
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const OfflineSyncBanner(),
              if (col.description != null && col.description!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                  child: Text(
                    col.description!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              Expanded(
                child: col.movies.isEmpty
                    ? EmptyStateView(
                        icon: Icons.local_movies_outlined,
                        title: 'No movies in this list yet',
                        subtitle:
                            'Open any movie and tap the Add to List button to curate this collection.',
                        actionLabel: 'Browse Movies',
                        onAction: () => context.go('/explore'),
                      )
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 820),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: col.movies.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (ctx, i) {
                              final movie = col.movies[i];
                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  leading: MoviePosterImage(
                                    title: movie.title,
                                    imageUrl: movie.posterUrl,
                                    width: 48,
                                    height: 72,
                                    borderRadius: 8,
                                  ),
                                  title: Text(
                                    movie.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${movie.releaseYear} · ${movie.formattedRuntime} · ★ ${movie.averageRating.toStringAsFixed(1)}',
                                  ),
                                  trailing: IconButton(
                                    tooltip: 'Remove from list',
                                    icon: const Icon(
                                      Icons.remove_circle_outline_rounded,
                                    ),
                                    onPressed: () => ref
                                        .read(collectionsViewModelProvider
                                            .notifier)
                                        .removeMovie(col, movie.id),
                                  ),
                                  onTap: () => ctx.push('/movies/${movie.id}'),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
