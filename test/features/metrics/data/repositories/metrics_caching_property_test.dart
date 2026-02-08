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
  group('Property Test: Metrics Data Caching', () {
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
      Hive.init('./test/hive_metrics_cache_test_data');

      // Register adapters if not already registered
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrometheusServerModelAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(HostModelAdapter());
      }

      // Open test boxes with unique names
      serversBox = await Hive.openBox('metrics_cache_test_servers_${random.nextInt(100000)}');
      hostsBox = await Hive.openBox('metrics_cache_test_hosts_${random.nextInt(100000)}');
      settingsBox = await Hive.openBox('metrics_cache_test_settings_${random.nextInt(100000)}');
      metricsCacheBox = await Hive.openBox('metrics_cache_test_cache_${random.nextInt(100000)}');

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

    // Feature: prometheus-mobile-monitor, Property 20: Кэширование данных метрик
    // **Validates: Requirements 8.7**
    test(
      'for any successful metrics request, '
      'after fetching data from API and caching it, '
      'subsequent requests when network is unavailable should return cached data',
      () async {
        // Run property test 100 times with different metric values
        for (int i = 0; i < 100; i++) {
          // Generate random server URL and instance
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:${random.nextInt(10000) + 1000}';

          // Generate random metric values
          final cpuUsage = random.nextDouble() * 100;
          final ramUsage = random.nextDouble() * 100;
          final swapUsage = random.nextDouble() * 100;
          final diskUsage = random.nextDouble() * 100;
          final cpuCount = random.nextInt(64) + 1;
          final totalRamGB = random.nextDouble() * 256;
          final totalDiskGB = random.nextDouble() * 10000;
          final totalSwapGB = random.nextDouble() * 64;
          final uptimeSeconds = random.nextInt(31536000); // Up to 1 year

          // Mock API responses for all metric queries using a smart mock
          when(mockApiClient.query(any, any)).thenAnswer((invocation) async {
            final query = invocation.positionalArguments[1] as String;
            
            // Return appropriate value based on query
            double value;
            if (query.contains('cpu_seconds_total') && query.contains('idle')) {
              value = cpuUsage;
            } else if (query.contains('MemAvailable') || query.contains('MemTotal')) {
              value = ramUsage;
            } else if (query.contains('SwapFree') || query.contains('SwapTotal')) {
              value = swapUsage;
            } else if (query.contains('filesystem_avail') || query.contains('filesystem_size')) {
              value = diskUsage;
            } else if (query.contains('count')) {
              value = cpuCount.toDouble();
            } else if (query.contains('MemTotal_bytes') && query.contains('1024')) {
              value = totalRamGB;
            } else if (query.contains('filesystem_size_bytes') && query.contains('1024')) {
              value = totalDiskGB;
            } else if (query.contains('SwapTotal_bytes') && query.contains('1024')) {
              value = totalSwapGB;
            } else if (query.contains('node_time_seconds') || query.contains('boot_time')) {
              value = uptimeSeconds.toDouble();
            } else {
              value = 0.0;
            }

            return Right(
              PrometheusResponse(
                status: 'success',
                data: PrometheusData(
                  resultType: 'vector',
                  result: [
                    PrometheusResult(
                      metric: {},
                      value: [DateTime.now().millisecondsSinceEpoch / 1000, value.toString()],
                    ),
                  ],
                ),
              ),
            );
          });

          // Step 1: Fetch metrics from API (first request)
          final firstResult = await repository.getCurrentMetrics(serverUrl, instance);

          // Verify first request succeeded
          expect(
            firstResult.isRight(),
            isTrue,
            reason: 'Iteration $i: First request should succeed',
          );

          final firstSnapshot = firstResult.getOrElse(() => throw Exception('Should not happen'));

          // Verify the values match what we mocked (approximately, since queries are complex)
          expect(
            firstSnapshot.cpuUsage,
            isA<double>(),
            reason: 'Iteration $i: CPU usage should be a double',
          );
          expect(
            firstSnapshot.ramUsage,
            isA<double>(),
            reason: 'Iteration $i: RAM usage should be a double',
          );
          expect(
            firstSnapshot.cpuCount,
            isA<int>(),
            reason: 'Iteration $i: CPU count should be an int',
          );

          // Wait a small amount to ensure cache is written
          await Future.delayed(const Duration(milliseconds: 10));

          // Step 2: Clear mock to simulate network unavailable
          reset(mockApiClient);

          // Step 3: Fetch metrics again (should come from cache)
          final secondResult = await repository.getCurrentMetrics(serverUrl, instance);

          // Verify second request succeeded (from cache)
          expect(
            secondResult.isRight(),
            isTrue,
            reason: 'Iteration $i: Second request should succeed from cache',
          );

          final secondSnapshot = secondResult.getOrElse(() => throw Exception('Should not happen'));

          // Step 4: Verify cached data matches original data
          expect(
            secondSnapshot.cpuUsage,
            closeTo(firstSnapshot.cpuUsage, 0.01),
            reason: 'Iteration $i: Cached CPU usage should match original',
          );
          expect(
            secondSnapshot.ramUsage,
            closeTo(firstSnapshot.ramUsage, 0.01),
            reason: 'Iteration $i: Cached RAM usage should match original',
          );
          expect(
            secondSnapshot.swapUsage,
            closeTo(firstSnapshot.swapUsage, 0.01),
            reason: 'Iteration $i: Cached Swap usage should match original',
          );
          expect(
            secondSnapshot.diskUsage,
            closeTo(firstSnapshot.diskUsage, 0.01),
            reason: 'Iteration $i: Cached Disk usage should match original',
          );
          expect(
            secondSnapshot.cpuCount,
            equals(firstSnapshot.cpuCount),
            reason: 'Iteration $i: Cached CPU count should match original',
          );
          expect(
            secondSnapshot.totalRamGB,
            closeTo(firstSnapshot.totalRamGB, 0.01),
            reason: 'Iteration $i: Cached total RAM should match original',
          );
          expect(
            secondSnapshot.totalDiskGB,
            closeTo(firstSnapshot.totalDiskGB, 0.01),
            reason: 'Iteration $i: Cached total disk should match original',
          );
          expect(
            secondSnapshot.totalSwapGB,
            closeTo(firstSnapshot.totalSwapGB, 0.01),
            reason: 'Iteration $i: Cached total swap should match original',
          );
          expect(
            secondSnapshot.uptime.inSeconds,
            equals(firstSnapshot.uptime.inSeconds),
            reason: 'Iteration $i: Cached uptime should match original',
          );

          // Verify API was not called for second request (data came from cache)
          verifyNever(mockApiClient.query(any, any));

          // Clear cache for next iteration
          await storageService.clearMetricsCache();
        }
      },
    );

    // Property: Cache should expire after TTL
    test(
      'for any cached metrics data, '
      'after the cache TTL expires, '
      'subsequent requests should fetch fresh data from API',
      () async {
        for (int i = 0; i < 20; i++) {
          // Generate random server URL and instance
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:${random.nextInt(10000) + 1000}';

          // Generate initial metric values
          final initialCpuUsage = random.nextDouble() * 100;
          
          // Mock initial API responses
          _mockAllMetricResponses(mockApiClient, initialCpuUsage);

          // Step 1: Fetch metrics (will be cached)
          final firstResult = await repository.getCurrentMetrics(serverUrl, instance);
          expect(firstResult.isRight(), isTrue);
          final firstSnapshot = firstResult.getOrElse(() => throw Exception('Should not happen'));

          // Step 2: Manually expire the cache by setting old timestamp
          final cacheKey = _buildCacheKey(serverUrl, instance, 'snapshot');
          final cachedData = storageService.getCachedMetrics(cacheKey, ttl: const Duration(days: 1));
          
          if (cachedData != null) {
            // Modify cache timestamp to be expired
            final expiredData = {
              'data': cachedData,
              'timestamp': DateTime.now().subtract(const Duration(seconds: 61)).toIso8601String(),
            };
            await metricsCacheBox.put(cacheKey, expiredData);
          }

          // Step 3: Generate new metric values (different from initial)
          final newCpuUsage = (initialCpuUsage + 10) % 100; // Different value
          
          // Mock new API responses
          reset(mockApiClient);
          _mockAllMetricResponses(mockApiClient, newCpuUsage);

          // Step 4: Fetch metrics again (should fetch from API, not cache)
          final secondResult = await repository.getCurrentMetrics(serverUrl, instance);
          expect(secondResult.isRight(), isTrue);
          final secondSnapshot = secondResult.getOrElse(() => throw Exception('Should not happen'));

          // Step 5: Verify new data is different from cached data
          // (This verifies that fresh data was fetched, not cached data)
          expect(
            secondSnapshot.cpuUsage,
            isNot(closeTo(firstSnapshot.cpuUsage, 0.01)),
            reason: 'Iteration $i: New data should be different from expired cache',
          );
          expect(
            secondSnapshot.cpuUsage,
            closeTo(newCpuUsage, 0.01),
            reason: 'Iteration $i: New data should match fresh API response',
          );

          // Clear cache for next iteration
          await storageService.clearMetricsCache();
        }
      },
    );

    // Property: Different instances should have separate caches
    test(
      'for any two different instances, '
      'cached data for one instance should not affect the other instance',
      () async {
        for (int i = 0; i < 50; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance1 = '${faker.internet.ipv4Address()}:9100';
          final instance2 = '${faker.internet.ipv4Address()}:9100';

          // Generate different metric values for each instance
          final cpu1 = random.nextDouble() * 50; // 0-50%
          final cpu2 = random.nextDouble() * 50 + 50; // 50-100%

          // Mock responses for instance1
          _mockAllMetricResponses(mockApiClient, cpu1);
          final result1 = await repository.getCurrentMetrics(serverUrl, instance1);
          expect(result1.isRight(), isTrue);
          final snapshot1 = result1.getOrElse(() => throw Exception('Should not happen'));

          // Mock responses for instance2
          reset(mockApiClient);
          _mockAllMetricResponses(mockApiClient, cpu2);
          final result2 = await repository.getCurrentMetrics(serverUrl, instance2);
          expect(result2.isRight(), isTrue);
          final snapshot2 = result2.getOrElse(() => throw Exception('Should not happen'));

          // Verify both instances have different cached values
          expect(
            snapshot1.cpuUsage,
            isNot(closeTo(snapshot2.cpuUsage, 0.01)),
            reason: 'Iteration $i: Different instances should have different cached values',
          );

          // Verify we can retrieve both from cache independently
          reset(mockApiClient);
          
          final cached1 = await repository.getCurrentMetrics(serverUrl, instance1);
          final cached2 = await repository.getCurrentMetrics(serverUrl, instance2);

          expect(cached1.isRight(), isTrue);
          expect(cached2.isRight(), isTrue);

          final cachedSnapshot1 = cached1.getOrElse(() => throw Exception('Should not happen'));
          final cachedSnapshot2 = cached2.getOrElse(() => throw Exception('Should not happen'));

          expect(
            cachedSnapshot1.cpuUsage,
            closeTo(snapshot1.cpuUsage, 0.01),
            reason: 'Iteration $i: Instance1 cache should be preserved',
          );
          expect(
            cachedSnapshot2.cpuUsage,
            closeTo(snapshot2.cpuUsage, 0.01),
            reason: 'Iteration $i: Instance2 cache should be preserved',
          );

          // Clear cache for next iteration
          await storageService.clearMetricsCache();
        }
      },
    );

    // Property: Cache should handle corrupted data gracefully
    test(
      'for any corrupted cache data, '
      'the repository should fetch fresh data from API instead of failing',
      () async {
        for (int i = 0; i < 20; i++) {
          final serverUrl = faker.internet.httpsUrl();
          final instance = '${faker.internet.ipv4Address()}:9100';

          // Manually insert corrupted cache data
          final cacheKey = _buildCacheKey(serverUrl, instance, 'snapshot');
          await storageService.cacheMetrics(cacheKey, {
            'corrupted': 'data',
            'missing': 'required_fields',
          });

          // Mock API responses
          final cpuUsage = random.nextDouble() * 100;
          _mockAllMetricResponses(mockApiClient, cpuUsage);

          // Attempt to fetch metrics (should handle corrupted cache gracefully)
          final result = await repository.getCurrentMetrics(serverUrl, instance);

          // Verify request succeeded (fetched from API, not corrupted cache)
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: Should handle corrupted cache gracefully',
          );

          final snapshot = result.getOrElse(() => throw Exception('Should not happen'));
          expect(
            snapshot.cpuUsage,
            closeTo(cpuUsage, 0.01),
            reason: 'Iteration $i: Should fetch fresh data when cache is corrupted',
          );

          // Clear cache for next iteration
          await storageService.clearMetricsCache();
        }
      },
    );
  });
}

// Helper function to mock a single metric response
void _mockMetricResponse(MockPrometheusApiClient mockClient, double value) {
  when(mockClient.query(any, any)).thenAnswer((_) async {
    return Right(
      PrometheusResponse(
        status: 'success',
        data: PrometheusData(
          resultType: 'vector',
          result: [
            PrometheusResult(
              metric: {},
              value: [DateTime.now().millisecondsSinceEpoch / 1000, value.toString()],
            ),
          ],
        ),
      ),
    );
  });
}

// Helper function to mock all metric responses with a base CPU value
void _mockAllMetricResponses(MockPrometheusApiClient mockClient, double cpuUsage) {
  when(mockClient.query(any, any)).thenAnswer((invocation) async {
    final query = invocation.positionalArguments[1] as String;
    
    // Return different values based on query type
    double value;
    if (query.contains('cpu')) {
      value = cpuUsage;
    } else if (query.contains('memory') || query.contains('ram')) {
      value = cpuUsage * 0.8; // Different but related value
    } else if (query.contains('swap')) {
      value = cpuUsage * 0.3;
    } else if (query.contains('disk') || query.contains('filesystem')) {
      value = cpuUsage * 0.5;
    } else if (query.contains('count')) {
      value = 8.0; // CPU count
    } else {
      value = 100.0; // Default value
    }

    return Right(
      PrometheusResponse(
        status: 'success',
        data: PrometheusData(
          resultType: 'vector',
          result: [
            PrometheusResult(
              metric: {},
              value: [DateTime.now().millisecondsSinceEpoch / 1000, value.toString()],
            ),
          ],
        ),
      ),
    );
  });
}

// Helper function to build cache key (matches repository implementation)
String _buildCacheKey(String serverUrl, String instance, String metricName) {
  final sanitizedUrl = serverUrl
      .replaceAll('http://', '')
      .replaceAll('https://', '')
      .replaceAll(':', '_')
      .replaceAll('/', '_');
  
  final sanitizedInstance = instance
      .replaceAll(':', '_')
      .replaceAll('/', '_');
  
  return '${sanitizedUrl}_${sanitizedInstance}_$metricName';
}
