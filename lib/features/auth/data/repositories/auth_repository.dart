import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/auth/data/datasources/google_auth_client.dart';
import 'package:prometheus_mobile_monitor/features/auth/domain/entities/user.dart';
import 'package:prometheus_mobile_monitor/features/auth/domain/repositories/i_auth_repository.dart';

/// Implementation of IAuthRepository using GoogleAuthClient
class AuthRepository implements IAuthRepository {
  final GoogleAuthClient _googleAuthClient;

  AuthRepository({required GoogleAuthClient googleAuthClient})
      : _googleAuthClient = googleAuthClient;

  @override
  Future<Either<Failure, User>> signInWithGoogle() async {
    try {
      final result = await _googleAuthClient.signIn();
      
      return result.fold(
        (failure) => Left(failure),
        (userModel) => Right(userModel),
      );
    } catch (e) {
      return Left(
        AuthFailure(
          'Неожиданная ошибка при входе: ${e.toString()}',
          code: 'UNEXPECTED_ERROR',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    try {
      final result = await _googleAuthClient.signOut();
      
      return result.fold(
        (failure) => Left(failure),
        (_) => const Right(null),
      );
    } catch (e) {
      return Left(
        AuthFailure(
          'Неожиданная ошибка при выходе: ${e.toString()}',
          code: 'UNEXPECTED_ERROR',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, User?>> getCurrentUser() async {
    try {
      final result = await _googleAuthClient.getCurrentUser();
      
      return result.fold(
        (failure) => Left(failure),
        (userModel) => Right(userModel),
      );
    } catch (e) {
      return Left(
        AuthFailure(
          'Неожиданная ошибка при получении пользователя: ${e.toString()}',
          code: 'UNEXPECTED_ERROR',
          originalError: e,
        ),
      );
    }
  }

  @override
  Stream<User?> get authStateChanges {
    return _googleAuthClient.authStateChanges;
  }
}
