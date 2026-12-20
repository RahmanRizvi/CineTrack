import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

class InsightsProfileViewModel extends AsyncNotifier<UserStatsModel> {
  @override
  Future<UserStatsModel> build() async {
    return ref.watch(profileRepositoryProvider).fetchStats();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).fetchStats(),
    );
  }

  Future<void> updateProfile({
    required String name,
    String? bio,
  }) async {
    final current = ref.read(authViewModelProvider).user;
    final updated = await ref.read(profileRepositoryProvider).updateProfile(
          name: name,
          bio: bio,
          preferredGenres: current?.preferredGenres ?? const [],
        );
    ref.read(authViewModelProvider.notifier).setUpdatedUser(updated);
  }
}

final insightsProfileViewModelProvider =
    AsyncNotifierProvider<InsightsProfileViewModel, UserStatsModel>(
  InsightsProfileViewModel.new,
);
