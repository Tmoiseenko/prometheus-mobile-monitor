import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/features/auth/data/datasources/google_auth_client.dart';
import 'package:prometheus_mobile_monitor/features/auth/data/repositories/auth_repository.dart';
import 'package:prometheus_mobile_monitor/features/auth/data/models/user_model.dart';

import 'auth_token_persistence_property_test.mocks.dart';

@GenerateMocks([GoogleSignIn, GoogleSignInAccount])
void main() {
  group('Property Test: Token Authentication Persistence', () {
    late MockGoogleSignIn mockGoogleSignIn;
    final faker = Faker();
    final random = Random();

    setUp(() {
      mockGoogleSignIn = MockGoogleSignIn();
    });

    // Feature: prometheus-mobile-monitor, Property 1: Сохранение токена аутентификации
    // Validates: Requirements 1.3
    test(
      'for any valid authentication token from Google, '
      'after saving and app restart, token should remain accessible '
      'and user should stay authenticated',
      () async {
        // Run property test 100 times with different user data
        for (int i = 0; i < 100; i++) {
          // Generate random user data
          final userId = faker.guid.guid();
          final userEmail = faker.internet.email();
          final userName = faker.person.name();
          final userPhotoUrl = random.nextBool() 
              ? faker.internet.httpsUrl() 
              : null;

          // Create mock account with generated data
          final mockAccount = MockGoogleSignInAccount();
          when(mockAccount.id).thenReturn(userId);
          when(mockAccount.email).thenReturn(userEmail);
          when(mockAccount.displayName).thenReturn(userName);
          when(mockAccount.photoUrl).thenReturn(userPhotoUrl);

          // Simulate successful sign-in
          when(mockGoogleSignIn.signIn()).thenAnswer((_) async => mockAccount);

          // Create auth client and repository
          final authClient = GoogleAuthClient(googleSignIn: mockGoogleSignIn);
          final authRepository = AuthRepository(googleAuthClient: authClient);

          // Step 1: Sign in with Google
          final signInResult = await authRepository.signInWithGoogle();

          // Verify sign-in was successful
          expect(signInResult.isRight(), isTrue);
          
          final signedInUser = signInResult.getOrElse(() => throw Exception('Sign in failed'));
          expect(signedInUser.id, equals(userId));
          expect(signedInUser.email, equals(userEmail));
          expect(signedInUser.displayName, equals(userName));
          expect(signedInUser.photoUrl, equals(userPhotoUrl));

          // Step 2: Simulate app restart by creating new instances
          // In real scenario, Google Sign-In SDK persists the token
          // We simulate this by setting up currentUser to return the account
          when(mockGoogleSignIn.currentUser).thenReturn(mockAccount);
          
          final newAuthClient = GoogleAuthClient(googleSignIn: mockGoogleSignIn);
          final newAuthRepository = AuthRepository(googleAuthClient: newAuthClient);

          // Step 3: Get current user after "restart"
          final getCurrentUserResult = await newAuthRepository.getCurrentUser();

          // Verify user is still authenticated with same data
          expect(getCurrentUserResult.isRight(), isTrue);
          
          final currentUser = getCurrentUserResult.getOrElse(() => throw Exception('Get current user failed'));
          expect(currentUser, isNotNull);
          expect(currentUser!.id, equals(userId));
          expect(currentUser.email, equals(userEmail));
          expect(currentUser.displayName, equals(userName));
          expect(currentUser.photoUrl, equals(userPhotoUrl));

          // Verify the token/authentication persisted correctly (round-trip property)
          expect(currentUser.id, equals(signedInUser.id));
          expect(currentUser.email, equals(signedInUser.email));
          expect(currentUser.displayName, equals(signedInUser.displayName));
          expect(currentUser.photoUrl, equals(signedInUser.photoUrl));
        }
      },
    );

    // Additional property: Silent sign-in should work after initial authentication
    test(
      'for any authenticated user, '
      'silent sign-in should retrieve the same user data',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate random user data
          final userId = faker.guid.guid();
          final userEmail = faker.internet.email();
          final userName = faker.person.name();
          final userPhotoUrl = random.nextBool() 
              ? faker.internet.httpsUrl() 
              : null;

          final mockAccount = MockGoogleSignInAccount();
          when(mockAccount.id).thenReturn(userId);
          when(mockAccount.email).thenReturn(userEmail);
          when(mockAccount.displayName).thenReturn(userName);
          when(mockAccount.photoUrl).thenReturn(userPhotoUrl);

          // Simulate no current user but successful silent sign-in
          when(mockGoogleSignIn.currentUser).thenReturn(null);
          when(mockGoogleSignIn.signInSilently()).thenAnswer((_) async => mockAccount);

          final authClient = GoogleAuthClient(googleSignIn: mockGoogleSignIn);
          final authRepository = AuthRepository(googleAuthClient: authClient);

          // Get current user (should trigger silent sign-in)
          final result = await authRepository.getCurrentUser();

          // Verify silent sign-in worked and returned correct user
          expect(result.isRight(), isTrue);
          
          final user = result.getOrElse(() => throw Exception('Silent sign-in failed'));
          expect(user, isNotNull);
          expect(user!.id, equals(userId));
          expect(user.email, equals(userEmail));
          expect(user.displayName, equals(userName));
          expect(user.photoUrl, equals(userPhotoUrl));
        }
      },
    );

    // Property: Authentication state should be null when no user is signed in
    test(
      'for any state where user is not signed in, '
      'getCurrentUser should return null',
      () async {
        for (int i = 0; i < 100; i++) {
          // Simulate no user signed in
          when(mockGoogleSignIn.currentUser).thenReturn(null);
          when(mockGoogleSignIn.signInSilently()).thenAnswer((_) async => null);

          final authClient = GoogleAuthClient(googleSignIn: mockGoogleSignIn);
          final authRepository = AuthRepository(googleAuthClient: authClient);

          // Get current user
          final result = await authRepository.getCurrentUser();

          // Verify no user is returned
          expect(result.isRight(), isTrue);
          final user = result.getOrElse(() => throw Exception('Should return Right(null)'));
          expect(user, isNull);
        }
      },
    );
  });
}
