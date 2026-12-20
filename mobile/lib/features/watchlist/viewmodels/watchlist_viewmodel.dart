import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/sync/sync_manager.dart';
import '../../../data/models/watchlist_model.dart';
import '../../../data/repositories/watchlist_repository.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../../insights_profile/viewmodels/insights_profile_viewmodel.dart';

class WatchlistViewModel extends AsyncNotifier<List<WatchlistItemModel>> {
  @override
  Future<List<WatchlistItemModel>> build() async {
    return ref.watch(watchlistRepositoryProvider).fetchWatchlist();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(watchlistRepositoryProvider).fetchWatchlist(),
    );
  }

  Future<void> updateStatus(
    WatchlistItemModel item, {
    required String status,
    String? priority,
    bool? isFavorite,
    String? personalNote,
  }) async {
    if (item.movie == null) return;
    await ref.read(watchlistRepositoryProvider).upsertWatchlistItem(
          movie: item.movie!,
          status: status,
          priority: priority ?? item.priority,
          isFavorite: isFavorite ?? item.isFavorite,
          personalNote: personalNote ?? item.personalNote,
          watchedAt: status == 'watched'
              ? (item.watchedAt ?? DateTime.now().toIso8601String().split('T').first)
              : null,
        );
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await refresh();
    ref.invalidate(homeViewModelProvider);
    ref.invalidate(insightsProfileViewModelProvider);
  }

  Future<void> remove(WatchlistItemModel item) async {
    await ref.read(watchlistRepositoryProvider).removeWatchlistItem(item);
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    await refresh();
    ref.invalidate(homeViewModelProvider);
    ref.invalidate(insightsProfileViewModelProvider);
  }
}

final watchlistViewModelProvider =
    AsyncNotifierProvider<WatchlistViewModel, List<WatchlistItemModel>>(
  WatchlistViewModel.new,
);
