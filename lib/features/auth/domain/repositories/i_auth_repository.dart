import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/auth/domain/entities/user.dart';

/// Interface for authentication repository
abstract class IAuthRepository {
  /// Sign in with Google
  Future<Either<Failure, User>> signInWithGoogle();

  /// Sign out
  Future<Either<Failure, void>> signOut();

  /// Get current user
  Future<Either<Failure, User?>> getCurrentUser();

  /// Stream of authentication state changes
  Stream<User?> get authStateChanges;
}
