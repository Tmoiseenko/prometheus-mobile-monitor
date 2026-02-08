import 'package:google_sign_in/google_sign_in.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/auth/data/models/user_model.dart';
import 'package:dartz/dartz.dart';

/// Client for handling Google Sign-In authentication
class GoogleAuthClient {
  final GoogleSignIn _googleSignIn;

  GoogleAuthClient({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ?? 
          GoogleSignIn(
            // Используем автоматическую конфигурацию из google-services.json
            // После добавления SHA-1 это должно работать
            scopes: [
              'email',
              'profile',
            ],
          );

  /// Sign in with Google
  /// Returns Either with Failure or UserModel with user data on success
  Future<Either<Failure, UserModel>> signIn() async {
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();

      if (account == null) {
        // User cancelled the sign-in
        return const Left(
          AuthFailure('Вход отменен пользователем', code: 'SIGN_IN_CANCELLED'),
        );
      }

      // Convert GoogleSignInAccount to UserModel
      final userModel = UserModel(
        id: account.id,
        email: account.email,
        displayName: account.displayName ?? '',
        photoUrl: account.photoUrl,
      );

      return Right(userModel);
    } catch (e) {

      return Left(
        AuthFailure(
          'Ошибка при входе через Google: ${e.toString()}',
          code: 'SIGN_IN_ERROR',
          originalError: e,
        ),
      );
    }
  }

  /// Sign out from Google
  /// Returns Either with Failure or void on completion
  Future<Either<Failure, void>> signOut() async {
    try {
      await _googleSignIn.signOut();
      return const Right(null);
    } catch (e) {
      return Left(
        AuthFailure(
          'Ошибка при выходе: ${e.toString()}',
          code: 'SIGN_OUT_ERROR',
          originalError: e,
        ),
      );
    }
  }

  /// Get currently signed in user
  /// Returns Either with Failure or UserModel (or null if not signed in)
  Future<Either<Failure, UserModel?>> getCurrentUser() async {
    try {
      final GoogleSignInAccount? account = _googleSignIn.currentUser;

      if (account == null) {
        // Try to sign in silently
        final silentAccount = await _googleSignIn.signInSilently();
        
        if (silentAccount == null) {
          return const Right(null);
        }

        final userModel = UserModel(
          id: silentAccount.id,
          email: silentAccount.email,
          displayName: silentAccount.displayName ?? '',
          photoUrl: silentAccount.photoUrl,
        );

        return Right(userModel);
      }

      final userModel = UserModel(
        id: account.id,
        email: account.email,
        displayName: account.displayName ?? '',
        photoUrl: account.photoUrl,
      );

      return Right(userModel);
    } catch (e) {
      return Left(
        AuthFailure(
          'Ошибка при получении текущего пользователя: ${e.toString()}',
          code: 'GET_USER_ERROR',
          originalError: e,
        ),
      );
    }
  }

  /// Stream of authentication state changes
  Stream<UserModel?> get authStateChanges {
    return _googleSignIn.onCurrentUserChanged.map((account) {
      if (account == null) return null;
      
      return UserModel(
        id: account.id,
        email: account.email,
        displayName: account.displayName ?? '',
        photoUrl: account.photoUrl,
      );
    });
  }
}
