import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:hive/hive.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/repositories/metrics_repository.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_response.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_data.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_result.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';

import 'metrics_caching_property_test.mocks.dart';

@GenerateMocks([PrometheusApiClient])
void main() {
  group('Property Test: Time Series Period Data Requests', () {
    late MetricsRepository repository;
    late MockPrometheusApiClient mockApiClient;
    late LocalStorageService storageService;
    late Box serversBox;
    late Box hostsBox;
    late Box settingsBox;
    late Box metricsCacheBox;
    final faker = Faker();
    final random = Random();

    setUp(() async {
      // Initialize Hive for testing
      Hive.init('./test/hive_time_series_period_test_data');

      // Register adapters if not already registered
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrometheusServerModelAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(HostModelAdapter());
      }

      // Open test boxes with unique names
      serversBox = await Hive.openBox('period_test_servers_${random.nextInt(100000)}');
      hostsBox = await Hive.openBox('period_test_hosts_${random.nextInt(100000)}');
      settingsBox = await Hive.openBox('period_test_settings_${random.nextInt(100000)}');
      metricsCacheBox = await Hive.openBox('period_test_cache_${random.nextInt(100000)}');

      // Create storage service
      storageService = LocalStorageService(
        serversBox: serversBox,
        hostsBox: hostsBox,
        settingsBox: settingsBox,
        metricsCacheBox: metricsCacheBox,
      );

      // Create mock API client
      mockApiClient = MockPrometheusApiClient();

      // Create repository
      repository = MetricsRepository(
        apiClient: mockApiClient,
        storageService: storageService,
      );
    });

    tearDown(() async {
      // Clear and close all boxes
      await serversBox.clear();
      await hostsBox.clear();
      await settingsBox.clear();
      await metricsCacheBox.clear();
      await serversBox.close();
      await hostsBox.close();
      await settingsBox.close();
      await metricsCacheBox.close();
      await Hive.deleteFromDisk();
    });

    // Feature: prometheus-mobile-monitor, Property 15: Запрос данных за выбранный период
    // **Validates: Requirements 7.3**
    test(
      'for any selected time period (1h, 6h, 24h, 7d), '
      'the API request should contain correct start, end, and step parameters for that period',
      () async {
        // Test periods: 1h, 6h, 24h, 7d
        final testPeriods = [
          Duration(hours: 1),
          Duration(hours: 6),
          Duration(hours: 24),
          Duration(days: 7),
        ];

        // Run property test 100+ times with different periods and metric names
        for (int i = 0; i < 100; i++) {
          // Select a random period from the test periods
          final period = testPeriods[random.nextInt(testPeriods.length)];
          
          // Generate random server URL and instance
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:${random.nextInt(10000) + 1000}';
          
          // Generate random metric name
          final metricNames = ['cpu_usage', 'ram_usage', 'swap_usage', 'disk_usage'];
          final metricName = metricNames[random.nextInt(metricNames.length)];

          // Track if queryRange was called with correct parameters
          bool queryRangeCalled = false;
          DateTime? capturedStart;
          DateTime? capturedEnd;
          String? capturedStep;
          
          // Mock queryRange response with time series data
          when(mockApiClient.queryRange(
            any,
            any,
            start: anyNamed('start'),
            end: anyNamed('end'),
            step: anyNamed('step'),
          )).thenAnswer((invocation) async {
            queryRangeCalled = true;
            
            // Extract parameters from the invocation
            final actualServerUrl = invocation.positionalArguments[0] as String;
            final query = invocation.positionalArguments[1] as String;
            capturedStart = invocation.namedArguments[#start] as DateTime;
            capturedEnd = invocation.namedArguments[#end] as DateTime;
            capturedStep = invocation.namedArguments[#step] as String;

            // Verify server URL matches
            expect(
              actualServerUrl,
              equals(serverUrl),
              reason: 'Iteration $i: Server URL should match',
            );

            // Verify query contains the metric name or related terms
            expect(
              query.toLowerCase(),
              anyOf(
                contains('cpu'),
                contains('memory'),
                contains('ram'),
                contains('swap'),
                contains('disk'),
                contains('filesystem'),
              ),
              reason: 'Iteration $i: Query should contain metric-related terms',
            );

            // Return mock response
            return Right(_mockTimeSeriesResponse(metricName, period));
          });

          // Execute the request
          final result = await repository.getTimeSeriesData(
            serverUrl,
            instance,
            metricName,
            period,
          );

          // Verify queryRange was called
          expect(
            queryRangeCalled,
            isTrue,
            reason: 'Iteration $i: queryRange should be called',
          );

          // Verify the request succeeded
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: Request should succeed',
          );

          // Verify captured parameters
          expect(
            capturedStart,
            isNotNull,
            reason: 'Iteration $i: Start time should be captured',
          );
          expect(
            capturedEnd,
            isNotNull,
            reason: 'Iteration $i: End time should be captured',
          );
          expect(
            capturedStep,
            isNotNull,
            reason: 'Iteration $i: Step should be captured',
          );

          if (capturedStart != null && capturedEnd != null) {
            // Verify start time is approximately period duration before end time
            final actualPeriod = capturedEnd!.difference(capturedStart!);
            expect(
              actualPeriod.inSeconds,
              closeTo(period.inSeconds, 60), // Allow 60 seconds tolerance
              reason: 'Iteration $i: Period duration should match (${period.inHours}h)',
            );

            // Verify end time is close to now (within 5 minutes)
            final now = DateTime.now();
            final endDiff = now.difference(capturedEnd!).abs();
            expect(
              endDiff.inMinutes,
              lessThan(5),
              reason: 'Iteration $i: End time should be close to now',
            );
          }

          if (capturedStep != null) {
            // Verify step is appropriate for the period
            final actualStepSeconds = _parseStep(capturedStep!);
            
            expect(
              actualStepSeconds,
              greaterThan(0),
              reason: 'Iteration $i: Step should be positive',
            );
            
            // Step should be reasonable (between 1 second and period duration)
            expect(
              actualStepSeconds,
              lessThanOrEqualTo(period.inSeconds),
              reason: 'Iteration $i: Step should not exceed period duration',
            );
          }

          // Verify the returned data
          final timeSeriesData = result.getOrElse(() => throw Exception('Should not happen'));
          
          expect(
            timeSeriesData.metricName,
            equals(metricName),
            reason: 'Iteration $i: Metric name should match',
          );

          // Reset mock for next iteration
          reset(mockApiClient);
        }
      },
    );

    // Property: Different periods should result in different step sizes
    test(
      'for any two different time periods, '
      'longer periods should have equal or larger step sizes than shorter periods',
      () async {
        for (int i = 0; i < 50; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:9100';
          final metricName = 'cpu_usage';

          // Test with two different periods
          final shortPeriod = Duration(hours: 1);
          final longPeriod = Duration(days: 7);

          String? shortStep;
          String? longStep;

          // Mock for short period
          when(mockApiClient.queryRange(
            any,
            any,
            start: anyNamed('start'),
            end: anyNamed('end'),
            step: anyNamed('step'),
          )).thenAnswer((invocation) async {
            shortStep = invocation.namedArguments[#step] as String;
            return Right(_mockTimeSeriesResponse(metricName, shortPeriod));
          });

          await repository.getTimeSeriesData(serverUrl, instance, metricName, shortPeriod);

          // Mock for long period
          reset(mockApiClient);
          when(mockApiClient.queryRange(
            any,
            any,
            start: anyNamed('start'),
            end: anyNamed('end'),
            step: anyNamed('step'),
          )).thenAnswer((invocation) async {
            longStep = invocation.namedArguments[#step] as String;
            return Right(_mockTimeSeriesResponse(metricName, longPeriod));
          });

          await repository.getTimeSeriesData(serverUrl, instance, metricName, longPeriod);

          // Verify both steps were captured
          expect(shortStep, isNotNull, reason: 'Iteration $i: Short step should be set');
          expect(longStep, isNotNull, reason: 'Iteration $i: Long step should be set');

          // Parse step values
          final shortStepSeconds = _parseStep(shortStep!);
          final longStepSeconds = _parseStep(longStep!);

          // Verify long period has equal or larger step than short period
          expect(
            longStepSeconds,
            greaterThanOrEqualTo(shortStepSeconds),
            reason: 'Iteration $i: Longer period should have equal or larger step (short: $shortStep, long: $longStep)',
          );

          // Verify steps are reasonable
          expect(
            shortStepSeconds,
            greaterThan(0),
            reason: 'Iteration $i: Short step should be positive',
          );
          expect(
            longStepSeconds,
            greaterThan(0),
            reason: 'Iteration $i: Long step should be positive',
          );

          reset(mockApiClient);
        }
      },
    );

    // Property: Empty period should be handled gracefully
    test(
      'for any request with zero period, '
      'the repository should still make a valid API call',
      () async {
        for (int i = 0; i < 20; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:9100';
          final metricName = 'cpu_usage';

          // Test with zero duration
          final zeroPeriod = Duration.zero;
          
          // Mock the API response
          when(mockApiClient.queryRange(
            any,
            any,
            start: anyNamed('start'),
            end: anyNamed('end'),
            step: anyNamed('step'),
          )).thenAnswer((invocation) async {
            return Right(_mockTimeSeriesResponse(metricName, zeroPeriod));
          });

          final result = await repository.getTimeSeriesData(
            serverUrl,
            instance,
            metricName,
            zeroPeriod,
          );

          // Should succeed (API call is made even with zero period)
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: Zero period should still make API call',
          );

          // Verify queryRange was called
          verify(mockApiClient.queryRange(
            any,
            any,
            start: anyNamed('start'),
            end: anyNamed('end'),
            step: anyNamed('step'),
          )).called(1);

          reset(mockApiClient);
        }
      },
    );

    // Property: Very large periods should be handled correctly
    test(
      'for any very large time period (e.g., 30 days), '
      'the request should still contain valid parameters',
      () async {
        for (int i = 0; i < 20; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:9100';
          final metricName = 'cpu_usage';
          final largePeriod = Duration(days: 30);

          when(mockApiClient.queryRange(
            any,
            any,
            start: anyNamed('start'),
            end: anyNamed('end'),
            step: anyNamed('step'),
          )).thenAnswer((invocation) async {
            final start = invocation.namedArguments[#start] as DateTime;
            final end = invocation.namedArguments[#end] as DateTime;
            final step = invocation.namedArguments[#step] as String;

            // Verify period is correct
            final actualPeriod = end.difference(start);
            expect(
              actualPeriod.inDays,
              closeTo(30, 1),
              reason: 'Iteration $i: Period should be ~30 days',
            );

            // Verify step is reasonable for large period
            final stepSeconds = _parseStep(step);
            expect(
              stepSeconds,
              greaterThan(60), // At least 1 minute for 30-day period
              reason: 'Iteration $i: Step should be reasonable for large period',
            );

            return Right(_mockTimeSeriesResponse(metricName, largePeriod));
          });

          final result = await repository.getTimeSeriesData(
            serverUrl,
            instance,
            metricName,
            largePeriod,
          );

          expect(result.isRight(), isTrue);
          verify(mockApiClient.queryRange(
            any,
            any,
            start: anyNamed('start'),
            end: anyNamed('end'),
            step: anyNamed('step'),
          )).called(1);
          reset(mockApiClient);
        }
      },
    );
  });
}

// Helper function to parse step string (e.g., "30s", "1m", "1h") to seconds
int _parseStep(String step) {
  final regex = RegExp(r'(\d+)([smhd])');
  final match = regex.firstMatch(step);
  
  if (match == null) return 0;
  
  final value = int.parse(match.group(1)!);
  final unit = match.group(2)!;
  
  switch (unit) {
    case 's':
      return value;
    case 'm':
      return value * 60;
    case 'h':
      return value * 3600;
    case 'd':
      return value * 86400;
    default:
      return 0;
  }
}

// Helper function to create mock time series response
PrometheusResponse _mockTimeSeriesResponse(String metricName, Duration period) {
  final random = Random();
  final now = DateTime.now();
  final startTime = now.subtract(period);
  final numPoints = 50;
  
  final values = <List<dynamic>>[];
  for (int i = 0; i < numPoints; i++) {
    final timestamp = startTime.add(
      Duration(seconds: (period.inSeconds * i) ~/ numPoints),
    );
    final value = random.nextDouble() * 100;
    values.add([
      timestamp.millisecondsSinceEpoch / 1000,
      value.toString(),
    ]);
  }

  return PrometheusResponse(
    status: 'success',
    data: PrometheusData(
      resultType: 'matrix',
      result: [
        PrometheusResult(
          metric: {'__name__': metricName},
          values: values,
        ),
      ],
    ),
  );
}
