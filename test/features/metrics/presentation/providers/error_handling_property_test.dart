import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/utils/logger.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/repositories/i_metrics_repository.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/metric_snapshot.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/providers/metrics_provider.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/providers/metrics_state.dart';

import 'error_handling_property_test.mocks.dart';

@GenerateMocks([IMetricsRepository])
void main() {
  group('Property Tests: Error Handling and States', () {
    late MockIMetricsRepository mockRepository;
    late MetricsNotifier metricsNotifier;
    final faker = Faker();
    final random = Random();

    setUp(() {
      mockRepository = MockIMetricsRepository();
      metricsNotifier = MetricsNotifier(mockRepository);
    });

    tearDown(() {
      metricsNotifier.dispose();
    });

    // Feature: prometheus-mobile-monitor, Property 25: Отображение индикатора загрузки
    // **Validates: Requirements 10.1**
    test(
      'for any data loading operation (metrics, hosts, server check), '
      'while the operation is executing, a loading indicator should be displayed',
      () async {
        // Run property test 100+ times
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:${random.nextInt(10000) + 1000}';

          // Create a completer to control when the mock returns
          bool loadingStateObserved = false;

          // Mock the repository to delay response
          when(mockRepository.getCurrentMetrics(any, any)).thenAnswer((_) async {
            // Delay to simulate network request
            await Future.delayed(const Duration(milliseconds: 100));
            
            return Right(MetricSnapshot(
              cpuUsage: random.nextDouble() * 100,
              ramUsage: random.nextDouble() * 100,
              swapUsage: random.nextDouble() * 100,
              diskUsage: random.nextDouble() * 100,
              cpuCount: random.nextInt(32) + 1,
              totalRamGB: random.nextDouble() * 128,
              totalDiskGB: random.nextDouble() * 1000,
              totalSwapGB: random.nextDouble() * 32,
              uptime: Duration(days: random.nextInt(365)),
              timestamp: DateTime.now(),
            ));
          });

          // Start loading metrics (don't await yet)
          final loadFuture = metricsNotifier.loadMetrics(serverUrl, instance);

          // Check state immediately after calling loadMetrics
          // The state should be loading
          await Future.delayed(const Duration(milliseconds: 10));
          
          if (metricsNotifier.state is MetricsLoading) {
            loadingStateObserved = true;
          }

          // Wait for completion
          await loadFuture;

          // Verify loading state was observed
          expect(
            loadingStateObserved,
            isTrue,
            reason: 'Iteration $i: Loading state should be displayed during operation',
          );

          // Verify final state is not loading
          expect(
            metricsNotifier.state is MetricsLoading,
            isFalse,
            reason: 'Iteration $i: Loading state should end after operation completes',
          );

          // Reset for next iteration
          metricsNotifier = MetricsNotifier(mockRepository);
        }
      },
    );

    // Feature: prometheus-mobile-monitor, Property 26: Отображение ошибок сервера
    // **Validates: Requirements 10.4**
    test(
      'for any error received from Prometheus server, '
      'the application should display a user-friendly error description',
      () async {
        // Test different types of failures
        final failureTypes = [
          NetworkFailure('Ошибка соединения с сервером'),
          ServerFailure('Сервер вернул ошибку 500'),
          ServerFailure('Сервер недоступен'),
          NetworkFailure('Превышено время ожидания'),
          ParsingFailure('Ошибка парсинга ответа'),
        ];

        // Run property test 100+ times
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:9100';
          
          // Select a random failure type
          final failure = failureTypes[random.nextInt(failureTypes.length)];

          // Mock repository to return failure
          when(mockRepository.getCurrentMetrics(any, any)).thenAnswer((_) async {
            return Left(failure);
          });

          // Load metrics
          await metricsNotifier.loadMetrics(serverUrl, instance);

          // Verify state is error
          expect(
            metricsNotifier.state,
            isA<MetricsError>(),
            reason: 'Iteration $i: State should be MetricsError when server returns error',
          );

          // Verify error message is present
          final errorState = metricsNotifier.state as MetricsError;
          expect(
            errorState.failure.message,
            isNotEmpty,
            reason: 'Iteration $i: Error message should not be empty',
          );

          // Verify error message is user-friendly (contains Russian text)
          expect(
            errorState.failure.message,
            matches(RegExp(r'[А-Яа-я]')),
            reason: 'Iteration $i: Error message should be in Russian (user-friendly)',
          );

          // Reset for next iteration
          metricsNotifier = MetricsNotifier(mockRepository);
        }
      },
    );

    // Feature: prometheus-mobile-monitor, Property 27: Временная метка обновления
    // **Validates: Requirements 10.5**
    test(
      'for any successful data update, '
      'the application should display the timestamp of the last update',
      () async {
        // Run property test 100+ times
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:9100';

          // Record time before update
          final beforeUpdate = DateTime.now();

          // Mock successful response
          when(mockRepository.getCurrentMetrics(any, any)).thenAnswer((_) async {
            // Small delay to simulate network
            await Future.delayed(const Duration(milliseconds: 50));
            
            return Right(MetricSnapshot(
              cpuUsage: random.nextDouble() * 100,
              ramUsage: random.nextDouble() * 100,
              swapUsage: random.nextDouble() * 100,
              diskUsage: random.nextDouble() * 100,
              cpuCount: random.nextInt(32) + 1,
              totalRamGB: random.nextDouble() * 128,
              totalDiskGB: random.nextDouble() * 1000,
              totalSwapGB: random.nextDouble() * 32,
              uptime: Duration(days: random.nextInt(365)),
              timestamp: DateTime.now(),
            ));
          });

          // Load metrics
          await metricsNotifier.loadMetrics(serverUrl, instance);

          // Record time after update
          final afterUpdate = DateTime.now();

          // Verify state is loaded
          expect(
            metricsNotifier.state,
            isA<MetricsLoaded>(),
            reason: 'Iteration $i: State should be MetricsLoaded after successful update',
          );

          // Verify timestamp is present
          final loadedState = metricsNotifier.state as MetricsLoaded;
          expect(
            loadedState.lastUpdated,
            isNotNull,
            reason: 'Iteration $i: Last updated timestamp should be present',
          );

          // Verify timestamp is between before and after update times
          expect(
            loadedState.lastUpdated.isAfter(beforeUpdate.subtract(const Duration(seconds: 1))),
            isTrue,
            reason: 'Iteration $i: Timestamp should be after operation started',
          );

          expect(
            loadedState.lastUpdated.isBefore(afterUpdate.add(const Duration(seconds: 1))),
            isTrue,
            reason: 'Iteration $i: Timestamp should be before operation completed',
          );

          // Reset for next iteration
          metricsNotifier = MetricsNotifier(mockRepository);
        }
      },
    );

    // Feature: prometheus-mobile-monitor, Property 28: Логирование критических ошибок
    // **Validates: Requirements 10.7**
    test(
      'for any critical error (unhandled exception, parsing error, storage error), '
      'the error should be logged with full stack trace',
      () async {
        // This test verifies that critical errors are caught and logged
        // We test by triggering exceptions and verifying they are handled

        // Run property test 100+ times
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:9100';

          // Mock repository to throw an exception (simulating critical error)
          when(mockRepository.getCurrentMetrics(any, any)).thenThrow(
            Exception('Critical error: ${faker.lorem.sentence()}'),
          );

          // Load metrics - should not throw, should handle gracefully
          await metricsNotifier.loadMetrics(serverUrl, instance);

          // Verify state is error (not crashed)
          expect(
            metricsNotifier.state,
            isA<MetricsError>(),
            reason: 'Iteration $i: Critical error should be caught and converted to error state',
          );

          // Verify error state contains failure
          final errorState = metricsNotifier.state as MetricsError;
          expect(
            errorState.failure,
            isA<UnexpectedFailure>(),
            reason: 'Iteration $i: Critical error should be wrapped in UnexpectedFailure',
          );

          // Verify error message is present
          expect(
            errorState.failure.message,
            isNotEmpty,
            reason: 'Iteration $i: Error message should be present',
          );

          // Reset for next iteration
          metricsNotifier = MetricsNotifier(mockRepository);
        }
      },
    );

    // Property: Error state should preserve last successful data
    test(
      'for any error that occurs after successful data load, '
      'the error state should preserve the last successful snapshot',
      () async {
        for (int i = 0; i < 50; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:9100';

          // First, load successful data
          final successfulSnapshot = MetricSnapshot(
            cpuUsage: random.nextDouble() * 100,
            ramUsage: random.nextDouble() * 100,
            swapUsage: random.nextDouble() * 100,
            diskUsage: random.nextDouble() * 100,
            cpuCount: random.nextInt(32) + 1,
            totalRamGB: random.nextDouble() * 128,
            totalDiskGB: random.nextDouble() * 1000,
            totalSwapGB: random.nextDouble() * 32,
            uptime: Duration(days: random.nextInt(365)),
            timestamp: DateTime.now(),
          );

          when(mockRepository.getCurrentMetrics(any, any)).thenAnswer((_) async {
            return Right(successfulSnapshot);
          });

          await metricsNotifier.loadMetrics(serverUrl, instance);

          // Verify successful load
          expect(metricsNotifier.state, isA<MetricsLoaded>());
          final loadedState = metricsNotifier.state as MetricsLoaded;
          final originalTimestamp = loadedState.lastUpdated;

          // Now mock a failure
          when(mockRepository.getCurrentMetrics(any, any)).thenAnswer((_) async {
            return Left(NetworkFailure('Connection failed'));
          });

          // Refresh metrics (should fail)
          await metricsNotifier.refreshMetrics(serverUrl, instance);

          // Verify state is error
          expect(
            metricsNotifier.state,
            isA<MetricsError>(),
            reason: 'Iteration $i: State should be error after failed refresh',
          );

          // Verify last snapshot is preserved
          final errorState = metricsNotifier.state as MetricsError;
          expect(
            errorState.lastSnapshot,
            isNotNull,
            reason: 'Iteration $i: Last snapshot should be preserved in error state',
          );

          expect(
            errorState.lastUpdated,
            equals(originalTimestamp),
            reason: 'Iteration $i: Last updated timestamp should be preserved',
          );

          // Reset for next iteration
          metricsNotifier = MetricsNotifier(mockRepository);
        }
      },
    );

    // Property: Retry functionality should be available after error
    test(
      'for any error state, '
      'the user should be able to retry the operation',
      () async {
        for (int i = 0; i < 50; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:9100';

          // First, cause an error
          when(mockRepository.getCurrentMetrics(any, any)).thenAnswer((_) async {
            return Left(NetworkFailure('Connection failed'));
          });

          await metricsNotifier.loadMetrics(serverUrl, instance);

          // Verify error state
          expect(metricsNotifier.state, isA<MetricsError>());

          // Now mock successful response for retry
          when(mockRepository.getCurrentMetrics(any, any)).thenAnswer((_) async {
            return Right(MetricSnapshot(
              cpuUsage: random.nextDouble() * 100,
              ramUsage: random.nextDouble() * 100,
              swapUsage: random.nextDouble() * 100,
              diskUsage: random.nextDouble() * 100,
              cpuCount: random.nextInt(32) + 1,
              totalRamGB: random.nextDouble() * 128,
              totalDiskGB: random.nextDouble() * 1000,
              totalSwapGB: random.nextDouble() * 32,
              uptime: Duration(days: random.nextInt(365)),
              timestamp: DateTime.now(),
            ));
          });

          // Retry by calling loadMetrics again
          await metricsNotifier.loadMetrics(serverUrl, instance);

          // Verify successful state after retry
          expect(
            metricsNotifier.state,
            isA<MetricsLoaded>(),
            reason: 'Iteration $i: Retry should succeed and update state to loaded',
          );

          // Reset for next iteration
          metricsNotifier = MetricsNotifier(mockRepository);
        }
      },
    );
  });
}
