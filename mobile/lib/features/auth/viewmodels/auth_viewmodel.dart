import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/sync/sync_manager.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isInitialized = false,
    this.isLoading = false,
    this.errorMessage,
  });

  final UserModel? user;
  final bool isInitialized;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => user != null;
  bool get isAdmin => user?.isAdmin ?? false;

  AuthState copyWith({
    UserModel? user,
    bool clearUser = false,
    bool? isInitialized,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthViewModel extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(restoreSession);
    return const AuthState();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> restoreSession() async {
    try {
      final user = await _repo.restoreSession();
      state = state.copyWith(
        user: user,
        clearUser: user == null,
        isInitialized: true,
        isLoading: false,
        clearError: true,
      );
      if (user != null) {
        Future.microtask(
          () => ref.read(syncManagerProvider.notifier).syncNow(currentUserId: user.id),
        );
      }
    } catch (_) {
      state = state.copyWith(isInitialized: true, isLoading: false);
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.login(email: email, password: password);
      state = state.copyWith(
        user: user,
        isInitialized: true,
        isLoading: false,
        clearError: true,
      );
      Future.microtask(
        () => ref.read(syncManagerProvider.notifier).syncNow(currentUserId: user.id),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      state = state.copyWith(
        user: user,
        isInitialized: true,
        isLoading: false,
        clearError: true,
      );
      Future.microtask(
        () => ref.read(syncManagerProvider.notifier).syncNow(currentUserId: user.id),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  void setUpdatedUser(UserModel user) {
    state = state.copyWith(user: user);
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    await _repo.logout();
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    state = const AuthState(isInitialized: true, isLoading: false);
  }
}

final authViewModelProvider = NotifierProvider<AuthViewModel, AuthState>(
  AuthViewModel.new,
);
