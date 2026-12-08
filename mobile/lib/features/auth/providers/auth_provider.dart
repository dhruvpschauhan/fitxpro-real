import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/main_shell.dart';
import '../data/auth_repository.dart';

class AuthState {
  final bool isInitialized;
  final bool isLoading;
  final bool isAuthenticated;
  final String? username;
  final String? role;
  final String? error;

  const AuthState({
    this.isInitialized = false,
    this.isLoading = false,
    this.isAuthenticated = false,
    this.username,
    this.role,
    this.error,
  });

  AuthState copyWith({
    bool? isInitialized,
    bool? isLoading,
    bool? isAuthenticated,
    String? username,
    String? role,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      username: username ?? this.username,
      role: role ?? this.role,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<void> restoreSession() async {
    final repo = ref.read(authRepositoryProvider);
    final session = await repo.restoreSession();
    if (session != null) {
      state = AuthState(
        isInitialized: true,
        isAuthenticated: true,
        username: session.username,
        role: session.role,
      );
    } else {
      state = const AuthState(isInitialized: true, isAuthenticated: false);
    }
  }

  Future<bool> login(String username, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      final session = await repo.login(username: username, password: password);
      state = AuthState(
        isInitialized: true,
        isLoading: false,
        isAuthenticated: true,
        username: session.username,
        role: session.role,
      );
      ref.invalidate(selectedTabProvider);
      return true;
    } on MemberOnlyAccessException catch (e) {
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: false,
        error: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: false,
        error: extractApiError(e, fallback: 'Invalid credentials'),
      );
      return false;
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState(isInitialized: true, isAuthenticated: false);
    ref.invalidate(selectedTabProvider);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
