import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/auth/domain/entities/user.dart';
import 'package:prometheus_mobile_monitor/features/auth/domain/repositories/i_auth_repository.dart';
import 'package:prometheus_mobile_monitor/features/auth/presentation/providers/auth_provider.dart';
import 'package:prometheus_mobile_monitor/features/auth/presentation/screens/auth_screen.dart';

import 'auth_screen_test.mocks.dart';

@GenerateMocks([IAuthRepository])
void main() {
  late MockIAuthRepository mockAuthRepository;

  setUp(() {
    mockAuthRepository = MockIAuthRepository();
  });

  /// Helper function to create a widget with providers
  Widget createWidgetUnderTest() {
    return ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(mockAuthRepository),
      ],
      child: const MaterialApp(
        home: AuthScreen(),
      ),
    );
  }

  group('AuthScreen Widget Tests - Requirements 1.1, 1.4', () {
    testWidgets('should display app title and description', (tester) async {
      // Arrange
      when(mockAuthRepository.getCurrentUser()).thenAnswer(
        (_) async => const Right(null),
      );

      // Act
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Prometheus Mobile Monitor'), findsOneWidget);
      expect(find.text('Мониторинг серверов в реальном времени'), findsOneWidget);
      expect(find.byIcon(Icons.monitor_heart), findsOneWidget);
    });

    testWidgets('should display "Войти через Google" button', (tester) async {
      // Arrange
      when(mockAuthRepository.getCurrentUser()).thenAnswer(
        (_) async => const Right(null),
      );

      // Act
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Assert - Validates: Requirements 1.1
      expect(find.text('Войти через Google'), findsOneWidget);
    });

    testWidgets('should display loading indicator when signing in',
        (tester) async {
      // Arrange
      when(mockAuthRepository.getCurrentUser()).thenAnswer(
        (_) async => const Right(null),
      );
      when(mockAuthRepository.signInWithGoogle()).thenAnswer(
        (_) async {
          // Simulate a delay
          await Future.delayed(const Duration(milliseconds: 100));
          return const Right(
            User(
              id: '1',
              email: 'test@example.com',
              displayName: 'Test User',
            ),
          );
        },
      );

      // Act
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap the sign-in button
      await tester.tap(find.text('Войти через Google'));
      await tester.pump();

      // Assert - Validates: Requirements 1.4 (loading indicator)
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Выполняется вход...'), findsOneWidget);
      expect(find.text('Войти через Google'), findsNothing);
      
      // Wait for completion
      await tester.pumpAndSettle();
    });

    testWidgets('should display error message when authentication fails',
        (tester) async {
      // Arrange
      const errorMessage = 'Ошибка аутентификации';
      when(mockAuthRepository.getCurrentUser()).thenAnswer(
        (_) async => const Right(null),
      );
      when(mockAuthRepository.signInWithGoogle()).thenAnswer(
        (_) async => const Left(
          AuthFailure(errorMessage),
        ),
      );

      // Act
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap the sign-in button
      await tester.tap(find.text('Войти через Google'));
      await tester.pumpAndSettle();

      // Assert - Validates: Requirements 1.4 (error display)
      expect(find.text(errorMessage), findsAtLeastNWidgets(1));
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('should show error in SnackBar when authentication fails',
        (tester) async {
      // Arrange
      const errorMessage = 'Ошибка сети';
      when(mockAuthRepository.getCurrentUser()).thenAnswer(
        (_) async => const Right(null),
      );
      when(mockAuthRepository.signInWithGoogle()).thenAnswer(
        (_) async => const Left(
          NetworkFailure(errorMessage),
        ),
      );

      // Act
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap the sign-in button
      await tester.tap(find.text('Войти через Google'));
      await tester.pumpAndSettle();

      // Assert - Validates: Requirements 1.4 (error handling)
      expect(find.text(errorMessage), findsAtLeastNWidgets(1));
      expect(find.text('Повторить'), findsOneWidget);
    });

    testWidgets('should call signInWithGoogle when button is tapped',
        (tester) async {
      // Arrange
      when(mockAuthRepository.getCurrentUser()).thenAnswer(
        (_) async => const Right(null),
      );
      when(mockAuthRepository.signInWithGoogle()).thenAnswer(
        (_) async => const Right(
          User(
            id: '1',
            email: 'test@example.com',
            displayName: 'Test User',
          ),
        ),
      );

      // Act
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap the sign-in button
      await tester.tap(find.text('Войти через Google'));
      await tester.pumpAndSettle();

      // Assert - Validates: Requirements 1.2 (authentication initiation)
      verify(mockAuthRepository.signInWithGoogle()).called(1);
    });
  });
}
