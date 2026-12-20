import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/repositories/movie_repository.dart';

class HomeViewModel extends AsyncNotifier<HomeFeedModel> {
  @override
  Future<HomeFeedModel> build() async {
    return ref.watch(movieRepositoryProvider).fetchHomeFeed();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(movieRepositoryProvider).fetchHomeFeed(),
    );
  }
}

final homeViewModelProvider =
    AsyncNotifierProvider<HomeViewModel, HomeFeedModel>(HomeViewModel.new);
