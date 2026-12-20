import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/app_database.dart';
import '../../core/storage/local_cache_service.dart';
import '../../core/storage/secure_token_storage.dart';
import '../models/user_model.dart';

class AuthRepository {
  AuthRepository(
    this._dioClient,
    this._tokenStorage,
    this._cache,
    this._appDb,
  );

  final DioClient _dioClient;
  final SecureTokenStorage _tokenStorage;
  final LocalCacheService _cache;
  final AppDatabase _appDb;

  Future<UserModel?> restoreSession() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) return null;

    // Try refreshing user from server; if offline, return cached profile
    try {
      final res = await _dioClient.dio.get<Map<String, dynamic>>('/auth/me');
      final user = UserModel.fromJson(res.data!['data'] as Map<String, dynamic>);
      await _tokenStorage.saveUserJson(user.toJson());
      await _cache.cacheUserProfile(user);
      return user;
    } catch (e) {
      final apiErr = DioClient.mapDioError(e);
      if (apiErr.statusCode == 401) {
        await _tokenStorage.clearAll();
        await _appDb.clearUserScopedData();
        return null;
      }
      final cachedJson = await _tokenStorage.readUserJson();
      if (cachedJson != null) {
        return UserModel.fromJson(cachedJson);
      }
      return _cache.getCachedUserProfile();
    }
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _dioClient.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
          'device_name': 'cinetrack-flutter',
        },
      );
      final data = res.data!['data'] as Map<String, dynamic>;
      final token = data['token'] as String;
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      await _appDb.clearUserScopedData();
      await _tokenStorage.saveToken(token);
      await _tokenStorage.saveUserJson(user.toJson());
      await _cache.cacheUserProfile(user);
      return user;
    } catch (e) {
      throw DioClient.mapDioError(e);
    }
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final res = await _dioClient.dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
          'device_name': 'cinetrack-flutter',
        },
      );
      final data = res.data!['data'] as Map<String, dynamic>;
      final token = data['token'] as String;
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      await _appDb.clearUserScopedData();
      await _tokenStorage.saveToken(token);
      await _tokenStorage.saveUserJson(user.toJson());
      await _cache.cacheUserProfile(user);
      return user;
    } catch (e) {
      throw DioClient.mapDioError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dioClient.dio.post<void>('/auth/logout');
    } catch (_) {
      // Clear local session even if offline
    } finally {
      await _tokenStorage.clearAll();
      await _appDb.clearUserScopedData();
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(dioClientProvider),
    ref.watch(secureTokenStorageProvider),
    ref.watch(localCacheServiceProvider),
    ref.watch(appDatabaseProvider),
  );
});
