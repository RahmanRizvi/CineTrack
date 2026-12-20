import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/sync/sync_manager.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/repositories/collection_repository.dart';
import '../../insights_profile/viewmodels/insights_profile_viewmodel.dart';

class CollectionsViewModel extends AsyncNotifier<List<MovieCollectionModel>> {
  @override
  Future<List<MovieCollectionModel>> build() async {
    return ref.watch(collectionRepositoryProvider).fetchCollections();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(collectionRepositoryProvider).fetchCollections(),
    );
  }

  Future<void> createCollection({
    required String name,
    String? description,
  }) async {
    await ref.read(collectionRepositoryProvider).createCollection(
          name: name,
          description: description,
        );
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await refresh();
    ref.invalidate(insightsProfileViewModelProvider);
  }

  Future<void> updateCollection({
    required MovieCollectionModel collection,
    required String name,
    String? description,
  }) async {
    await ref.read(collectionRepositoryProvider).updateCollection(
          collection: collection,
          name: name,
          description: description,
        );
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await refresh();
  }

  Future<void> deleteCollection(MovieCollectionModel collection) async {
    await ref.read(collectionRepositoryProvider).deleteCollection(collection);
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await refresh();
    ref.invalidate(insightsProfileViewModelProvider);
  }

  Future<void> addMovie(MovieCollectionModel collection, MovieModel movie) async {
    await ref
        .read(collectionRepositoryProvider)
        .addMovieToCollection(collection, movie);
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await refresh();
  }

  Future<void> removeMovie(MovieCollectionModel collection, int movieId) async {
    await ref
        .read(collectionRepositoryProvider)
        .removeMovieFromCollection(collection, movieId);
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await refresh();
  }
}

final collectionsViewModelProvider =
    AsyncNotifierProvider<CollectionsViewModel, List<MovieCollectionModel>>(
  CollectionsViewModel.new,
);
