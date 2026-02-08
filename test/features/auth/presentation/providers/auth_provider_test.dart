import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/auth/domain/entities/user.dart';
import 'package:prometheus_mobile_monitor/features/auth/domain/repositories/i_auth_repository.dart';
import 'package:prometheus_mobile_monitor/features/auth/presentation/providers/auth_provider.dart';
import 'package:prometheus_mobile_monitor/features/auth/presentation/providers/auth_state.dart';

import 'auth_provider_test.mocks.dart';

@GenerateMocks([IAuthRepository])
void main() {
  late MockIAuthRepository mockAuthRepository;

  setUp(() {
    mockAuthRepository = MockIAuthRepository();
  });

  const tUser = User(
    id: '123',
    email: 'test@example.com',
    displayName: 'Test User',
    photoUrl: 'https://example.com/photo.jpg',
  );

  const tAuthFailure = AuthFailure(
    'Authentication failed',
    code: 'AUTH_ERROR',
  );

  group('AuthNotifier', () {
    group('initialization', () {
      test('should start with AuthInitial state when no user is authenticated',
          () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(null));

        // act
        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Allow async initialization

        // assert
        expect(authNotifier.state, isA<AuthInitial>());
      });

      test('should start with AuthAuthenticated state when user is authenticated',
          () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(tUser));

        // act
        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Allow async initialization

        // assert
        expect(authNotifier.state, isA<AuthAuthenticated>());
        expect((authNotifier.state as AuthAuthenticated).user, tUser);
      });

      test('should stay in AuthInitial state when getCurrentUser fails',
          () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Left(tAuthFailure));

        // act
        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Allow async initialization

        // assert
        expect(authNotifier.state, isA<AuthInitial>());
      });
    });

    group('signInWithGoogle', () {
      test('should emit [AuthLoading, AuthAuthenticated] when sign in succeeds',
          () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(null));
        when(mockAuthRepository.signInWithGoogle())
            .thenAnswer((_) async => const Right(tUser));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization

        // assert later
        final expected = [
          const AuthLoading(),
          const AuthAuthenticated(tUser),
        ];
        expectLater(
          authNotifier.stream,
          emitsInOrder(expected),
        );

        // act
        await authNotifier.signInWithGoogle();
      });

      test('should emit [AuthLoading, AuthError] when sign in fails', () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(null));
        when(mockAuthRepository.signInWithGoogle())
            .thenAnswer((_) async => const Left(tAuthFailure));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization

        // assert later
        final expected = [
          const AuthLoading(),
          const AuthError(tAuthFailure),
        ];
        expectLater(
          authNotifier.stream,
          emitsInOrder(expected),
        );

        // act
        await authNotifier.signInWithGoogle();
      });

      test('should call repository signInWithGoogle method', () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(null));
        when(mockAuthRepository.signInWithGoogle())
            .thenAnswer((_) async => const Right(tUser));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization

        // act
        await authNotifier.signInWithGoogle();

        // assert
        verify(mockAuthRepository.signInWithGoogle()).called(1);
      });
    });

    group('signOut', () {
      test('should emit [AuthLoading, AuthInitial] when sign out succeeds',
          () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(tUser));
        when(mockAuthRepository.signOut())
            .thenAnswer((_) async => const Right(null));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization

        // assert later
        final expected = [
          const AuthLoading(),
          const AuthInitial(),
        ];
        expectLater(
          authNotifier.stream,
          emitsInOrder(expected),
        );

        // act
        await authNotifier.signOut();
      });

      test('should emit [AuthLoading, AuthError] when sign out fails',
          () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(tUser));
        when(mockAuthRepository.signOut())
            .thenAnswer((_) async => const Left(tAuthFailure));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization

        // assert later
        final expected = [
          const AuthLoading(),
          const AuthError(tAuthFailure),
        ];
        expectLater(
          authNotifier.stream,
          emitsInOrder(expected),
        );

        // act
        await authNotifier.signOut();
      });

      test('should call repository signOut method', () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(tUser));
        when(mockAuthRepository.signOut())
            .thenAnswer((_) async => const Right(null));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization

        // act
        await authNotifier.signOut();

        // assert
        verify(mockAuthRepository.signOut()).called(1);
      });
    });

    group('resetError', () {
      test('should change state from AuthError to AuthInitial', () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(null));
        when(mockAuthRepository.signInWithGoogle())
            .thenAnswer((_) async => const Left(tAuthFailure));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization

        await authNotifier.signInWithGoogle();
        expect(authNotifier.state, isA<AuthError>());

        // act
        authNotifier.resetError();

        // assert
        expect(authNotifier.state, isA<AuthInitial>());
      });

      test('should not change state if not in AuthError state', () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(null));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization
        expect(authNotifier.state, isA<AuthInitial>());

        // act
        authNotifier.resetError();

        // assert
        expect(authNotifier.state, isA<AuthInitial>());
      });
    });

    group('state management', () {
      test('should maintain state transitions correctly', () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(null));
        when(mockAuthRepository.signInWithGoogle())
            .thenAnswer((_) async => const Right(tUser));
        when(mockAuthRepository.signOut())
            .thenAnswer((_) async => const Right(null));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization

        // Initial state
        expect(authNotifier.state, isA<AuthInitial>());

        // Sign in
        await authNotifier.signInWithGoogle();
        expect(authNotifier.state, isA<AuthAuthenticated>());
        expect((authNotifier.state as AuthAuthenticated).user, tUser);

        // Sign out
        await authNotifier.signOut();
        expect(authNotifier.state, isA<AuthInitial>());
      });

      test('should handle multiple sign in attempts', () async {
        // arrange
        when(mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(null));
        when(mockAuthRepository.signInWithGoogle())
            .thenAnswer((_) async => const Right(tUser));

        final authNotifier = AuthNotifier(mockAuthRepository);
        await Future.delayed(Duration.zero); // Wait for initialization

        // act
        await authNotifier.signInWithGoogle();
        expect(authNotifier.state, isA<AuthAuthenticated>());

        await authNotifier.signInWithGoogle();
        expect(authNotifier.state, isA<AuthAuthenticated>());

        // assert
        verify(mockAuthRepository.signInWithGoogle()).called(2);
      });
    });
  });
}
