import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/local_cache_service.dart';
import '../../core/storage/secure_token_storage.dart';
import '../models/user_model.dart';

class ProfileRepository {
  ProfileRepository(this._dioClient, this._cache, this._tokenStorage);

  final DioClient _dioClient;
  final LocalCacheService _cache;
  final SecureTokenStorage _tokenStorage;

  Future<UserStatsModel> fetchStats() async {
    try {
      final res = await _dioClient.dio.get<Map<String, dynamic>>('/profile/stats');
      return UserStatsModel.fromJson(res.data!['data'] as Map<String, dynamic>);
    } catch (_) {
      return _cache.computeLocalStats();
    }
  }

  Future<UserModel> updateProfile({
    required String name,
    String? bio,
    List<int> preferredGenres = const [],
  }) async {
    try {
      final res = await _dioClient.dio.put<Map<String, dynamic>>(
        '/profile',
        data: {
          'name': name.trim(),
          'bio': bio?.trim().isEmpty == true ? null : bio?.trim(),
          'preferred_genres': preferredGenres,
        },
      );
      final updated = UserModel.fromJson(res.data!['data'] as Map<String, dynamic>);
      await _cache.cacheUserProfile(updated);
      await _tokenStorage.saveUserJson(updated.toJson());
      return updated;
    } catch (e) {
      throw DioClient.mapDioError(e);
    }
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(
    ref.watch(dioClientProvider),
    ref.watch(localCacheServiceProvider),
    ref.watch(secureTokenStorageProvider),
  );
});
