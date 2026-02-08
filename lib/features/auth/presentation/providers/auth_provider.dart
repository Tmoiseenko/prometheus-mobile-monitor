import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prometheus_mobile_monitor/features/auth/data/datasources/google_auth_client.dart';
import 'package:prometheus_mobile_monitor/features/auth/data/repositories/auth_repository.dart';
import 'package:prometheus_mobile_monitor/features/auth/domain/repositories/i_auth_repository.dart';
import 'package:prometheus_mobile_monitor/features/auth/presentation/providers/auth_state.dart';
import 'package:prometheus_mobile_monitor/core/storage/hive_service.dart';

/// StateNotifier for managing authentication state
class AuthNotifier extends StateNotifier<AuthState> {
  final IAuthRepository _authRepository;

  AuthNotifier(this._authRepository) : super(const AuthInitial()) {
    // Check if user is already authenticated on initialization
    _checkAuthStatus();
  }

  /// Check current authentication status
  Future<void> _checkAuthStatus() async {
    final result = await _authRepository.getCurrentUser();

    result.fold(
      (failure) {
        // If there's an error checking auth status, stay in initial state
        state = const AuthInitial();
      },
      (user) {
        if (user != null) {
          state = AuthAuthenticated(user);
        } else {
          state = const AuthInitial();
        }
      },
    );
  }

  /// Sign in with Google
  Future<void> signInWithGoogle() async {
    state = const AuthLoading();
    
    final result = await _authRepository.signInWithGoogle();

    result.fold(
      (failure) {
        state = AuthError(failure);
      },
      (user) {
        state = AuthAuthenticated(user);
      },
    );
  }

  /// Sign out and clear all local data
  /// This includes:
  /// - Authentication tokens
  /// - All Hive boxes (servers, hosts, settings, metrics cache)
  /// - Encryption keys
  Future<void> signOut() async {
    state = const AuthLoading();
    
    // Sign out from authentication provider
    final result = await _authRepository.signOut();
    
    result.fold(
      (failure) {
        state = AuthError(failure);
      },
      (_) async {
        // Clear all local data
        try {
          await HiveService.deleteAll();
          state = const AuthInitial();
        } catch (e) {
          // If clearing data fails, still sign out but log the error
          state = const AuthInitial();
        }
      },
    );
  }

  /// Reset error state back to initial
  void resetError() {
    if (state is AuthError) {
      state = const AuthInitial();
    }
  }
}

/// Provider for GoogleAuthClient
final googleAuthClientProvider = Provider<GoogleAuthClient>((ref) {
  return GoogleAuthClient();
});

/// Provider for AuthRepository
final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  final googleAuthClient = ref.watch(googleAuthClientProvider);
  return AuthRepository(googleAuthClient: googleAuthClient);
});

/// Provider for AuthNotifier
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return AuthNotifier(authRepository);
});
