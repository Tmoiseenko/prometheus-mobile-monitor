import 'dart:math';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:hive/hive.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/host_repository.dart';

import 'fetch_hosts_property_test.mocks.dart';

@GenerateMocks([PrometheusApiClient])
void main() {
  group('Property Test: Fetching and Displaying Hosts from Prometheus', () {
    late LocalStorageService storageService;
    late MockPrometheusApiClient mockApiClient;
    late HostRepository repository;
    late Box serversBox;
    late Box hostsBox;
    late Box settingsBox;
    late Box metricsCacheBox;
    final faker = Faker();
    final random = Random();

    setUp(() async {
      // Initialize Hive for testing
      Hive.init('./test/hive_fetch_hosts_test_data');

      // Register adapters if not already registered
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrometheusServerModelAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(HostModelAdapter());
      }

      // Open test boxes with unique names
      serversBox = await Hive.openBox('fetch_test_servers_${random.nextInt(100000)}');
      hostsBox = await Hive.openBox('fetch_test_hosts_${random.nextInt(100000)}');
      settingsBox = await Hive.openBox('fetch_test_settings_${random.nextInt(100000)}');
      metricsCacheBox = await Hive.openBox('fetch_test_metrics_cache_${random.nextInt(100000)}');

      // Create services
      storageService = LocalStorageService(
        serversBox: serversBox,
        hostsBox: hostsBox,
        settingsBox: settingsBox,
        metricsCacheBox: metricsCacheBox,
      );

      mockApiClient = MockPrometheusApiClient();

      repository = HostRepository(
        storageService: storageService,
        apiClient: mockApiClient,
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

    /// Helper to generate random target data from Prometheus API
    List<Map<String, dynamic>> generateRandomTargets(int count) {
      return List.generate(count, (index) {
        final instance = '${faker.internet.ipv4Address()}:${faker.randomGenerator.integer(65535, min: 1024)}';
        final job = faker.lorem.word();

        return {
          'labels': {
            'instance': instance,
            'job': job,
            '__address__': instance,
            'env': faker.randomGenerator.element(['prod', 'dev', 'staging']),
          },
          'health': faker.randomGenerator.element(['up', 'down', 'unknown']),
          'lastError': '',
          'lastScrape': DateTime.now().toIso8601String(),
        };
      });
    }

    // Feature: prometheus-mobile-monitor, Property 9: Отображение полученных хостов
    // **Validates: Requirements 3.4**
    test(
      'for any list of hosts obtained from Prometheus API, '
      'all hosts from the list should be available for user selection',
      () async {
        // Run property test 100 times
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();

          // Generate random number of targets (0 to 20)
          final targetCount = random.nextInt(21);
          final targets = generateRandomTargets(targetCount);

          // Mock API response
          when(mockApiClient.getTargets(serverUrl))
              .thenAnswer((_) async => Right(targets));

          // Fetch hosts from Prometheus
          final result = await repository.fetchHostsFromPrometheus(serverUrl);

          // Should succeed
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: Should successfully fetch hosts from Prometheus',
          );

          result.fold(
            (failure) => fail('Should not return failure'),
            (fetchedHosts) {
              // Verify all valid targets are converted to hosts
              // (targets without instance label should be skipped)
              final validTargets = targets.where((target) {
                final labels = target['labels'] as Map<String, dynamic>?;
                return labels != null && labels['instance'] != null;
              }).toList();

              expect(
                fetchedHosts.length,
                equals(validTargets.length),
                reason: 'Iteration $i: All valid targets should be converted to hosts',
              );

              // Verify each fetched host corresponds to a target
              for (int j = 0; j < fetchedHosts.length; j++) {
                final host = fetchedHosts[j];
                final target = validTargets[j];
                final targetLabels = target['labels'] as Map<String, dynamic>;

                // Verify instance matches
                expect(
                  host.instance,
                  equals(targetLabels['instance']),
                  reason: 'Iteration $i, Host $j: Instance should match target',
                );

                // Verify job name is used as host name
                expect(
                  host.name,
                  equals(targetLabels['job']),
                  reason: 'Iteration $i, Host $j: Job should be used as host name',
                );

                // Verify labels are preserved
                expect(
                  host.labels['instance'],
                  equals(targetLabels['instance']),
                  reason: 'Iteration $i, Host $j: Instance label should be preserved',
                );

                expect(
                  host.labels['job'],
                  equals(targetLabels['job']),
                  reason: 'Iteration $i, Host $j: Job label should be preserved',
                );

                // Verify host has a unique ID
                expect(
                  host.id,
                  isNotEmpty,
                  reason: 'Iteration $i, Host $j: Host should have a unique ID',
                );
              }

              // Verify all hosts are selectable (have required fields)
              for (final host in fetchedHosts) {
                expect(
                  host.id,
                  isNotEmpty,
                  reason: 'Iteration $i: Host should have an ID for selection',
                );

                expect(
                  host.name,
                  isNotEmpty,
                  reason: 'Iteration $i: Host should have a name for display',
                );

                expect(
                  host.instance,
                  isNotEmpty,
                  reason: 'Iteration $i: Host should have an instance identifier',
                );
              }
            },
          );

          // Reset mock for next iteration
          reset(mockApiClient);
        }
      },
    );

    // Property: Empty target list should result in empty host list
    test(
      'for an empty list of targets from Prometheus, '
      'the fetched host list should also be empty',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();

          // Mock empty response
          when(mockApiClient.getTargets(serverUrl))
              .thenAnswer((_) async => const Right([]));

          // Fetch hosts
          final result = await repository.fetchHostsFromPrometheus(serverUrl);

          expect(result.isRight(), isTrue);

          result.fold(
            (failure) => fail('Should not return failure'),
            (fetchedHosts) {
              expect(
                fetchedHosts,
                isEmpty,
                reason: 'Iteration $i: Empty target list should result in empty host list',
              );
            },
          );

          reset(mockApiClient);
        }
      },
    );

    // Property: Targets without instance label should be skipped
    test(
      'for any list of targets where some lack the instance label, '
      'only targets with valid instance labels should be converted to hosts',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();

          // Generate mix of valid and invalid targets
          final validCount = random.nextInt(10) + 1;
          final invalidCount = random.nextInt(5);

          final validTargets = generateRandomTargets(validCount);
          final invalidTargets = List.generate(invalidCount, (index) {
            return {
              'labels': {
                // Missing instance label
                'job': faker.lorem.word(),
                'env': 'test',
              },
              'health': 'up',
            };
          });

          final allTargets = [...validTargets, ...invalidTargets];
          // Shuffle to mix valid and invalid
          allTargets.shuffle(random);

          // Mock API response
          when(mockApiClient.getTargets(serverUrl))
              .thenAnswer((_) async => Right(allTargets));

          // Fetch hosts
          final result = await repository.fetchHostsFromPrometheus(serverUrl);

          expect(result.isRight(), isTrue);

          result.fold(
            (failure) => fail('Should not return failure'),
            (fetchedHosts) {
              // Should only have valid hosts
              expect(
                fetchedHosts.length,
                equals(validCount),
                reason: 'Iteration $i: Only valid targets should be converted to hosts',
              );

              // All fetched hosts should have instance
              for (final host in fetchedHosts) {
                expect(
                  host.instance,
                  isNotEmpty,
                  reason: 'Iteration $i: All fetched hosts should have instance',
                );
              }
            },
          );

          reset(mockApiClient);
        }
      },
    );

    // Property: All labels from targets should be preserved in hosts
    test(
      'for any target with multiple labels, '
      'all labels should be preserved in the fetched host',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();

          // Generate target with many labels
          final labelCount = random.nextInt(10) + 3; // 3 to 12 labels
          final labels = <String, dynamic>{
            'instance': '${faker.internet.ipv4Address()}:9100',
            'job': faker.lorem.word(),
          };

          // Add random labels
          for (int j = 0; j < labelCount - 2; j++) {
            labels['label_$j'] = faker.lorem.word();
          }

          final target = {
            'labels': labels,
            'health': 'up',
          };

          // Mock API response
          when(mockApiClient.getTargets(serverUrl))
              .thenAnswer((_) async => Right([target]));

          // Fetch hosts
          final result = await repository.fetchHostsFromPrometheus(serverUrl);

          expect(result.isRight(), isTrue);

          result.fold(
            (failure) => fail('Should not return failure'),
            (fetchedHosts) {
              expect(fetchedHosts.length, equals(1));

              final host = fetchedHosts[0];

              // Verify all labels are preserved
              for (final key in labels.keys) {
                expect(
                  host.labels.containsKey(key),
                  isTrue,
                  reason: 'Iteration $i: Label "$key" should be preserved',
                );

                expect(
                  host.labels[key],
                  equals(labels[key].toString()),
                  reason: 'Iteration $i: Label value for "$key" should match',
                );
              }
            },
          );

          reset(mockApiClient);
        }
      },
    );

    // Property: Fetched hosts should have unique IDs
    test(
      'for any list of targets from Prometheus, '
      'all fetched hosts should have unique IDs',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();

          // Generate multiple targets
          final targetCount = random.nextInt(20) + 2; // 2 to 21 targets
          final targets = generateRandomTargets(targetCount);

          // Mock API response
          when(mockApiClient.getTargets(serverUrl))
              .thenAnswer((_) async => Right(targets));

          // Fetch hosts
          final result = await repository.fetchHostsFromPrometheus(serverUrl);

          expect(result.isRight(), isTrue);

          result.fold(
            (failure) => fail('Should not return failure'),
            (fetchedHosts) {
              // Collect all IDs
              final ids = fetchedHosts.map((h) => h.id).toList();

              // Verify all IDs are unique
              final uniqueIds = ids.toSet();
              expect(
                uniqueIds.length,
                equals(ids.length),
                reason: 'Iteration $i: All host IDs should be unique',
              );

              // Verify no empty IDs
              for (final id in ids) {
                expect(
                  id,
                  isNotEmpty,
                  reason: 'Iteration $i: Host IDs should not be empty',
                );
              }
            },
          );

          reset(mockApiClient);
        }
      },
    );

    // Property: API failure should be propagated
    test(
      'for any API failure when fetching targets, '
      'the failure should be propagated to the caller',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();

          // Mock API failure
          final failures = [
            Left<Failure, List<Map<String, dynamic>>>(NetworkFailure('Connection timeout')),
            Left<Failure, List<Map<String, dynamic>>>(NetworkFailure('Connection error')),
            Left<Failure, List<Map<String, dynamic>>>(ServerFailure('Server error', code: '500')),
            Left<Failure, List<Map<String, dynamic>>>(ServerFailure('Not found', code: '404')),
          ];

          final failure = failures[random.nextInt(failures.length)];

          when(mockApiClient.getTargets(serverUrl))
              .thenAnswer((_) async => failure);

          // Fetch hosts
          final result = await repository.fetchHostsFromPrometheus(serverUrl);

          // Should return failure
          expect(
            result.isLeft(),
            isTrue,
            reason: 'Iteration $i: API failure should be propagated',
          );

          reset(mockApiClient);
        }
      },
    );

    // Property: Targets with special characters in labels should be handled correctly
    test(
      'for any target with special characters in labels, '
      'the labels should be preserved correctly in the fetched host',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();

          // Generate target with special characters
          final target = {
            'labels': {
              'instance': '${faker.internet.ipv4Address()}:9100',
              'job': 'node-exporter',
              'label_with_spaces': 'value with spaces',
              'label-with-dashes': 'value-with-dashes',
              'label.with.dots': 'value.with.dots',
              'label_with_unicode': 'значение_на_русском',
              'label_with_numbers_123': 'value_456',
            },
            'health': 'up',
          };

          // Mock API response
          when(mockApiClient.getTargets(serverUrl))
              .thenAnswer((_) async => Right([target]));

          // Fetch hosts
          final result = await repository.fetchHostsFromPrometheus(serverUrl);

          expect(result.isRight(), isTrue);

          result.fold(
            (failure) => fail('Should not return failure'),
            (fetchedHosts) {
              expect(fetchedHosts.length, equals(1));

              final host = fetchedHosts[0];
              final targetLabels = target['labels'] as Map<String, dynamic>;

              // Verify all labels with special characters are preserved
              for (final key in targetLabels.keys) {
                expect(
                  host.labels.containsKey(key),
                  isTrue,
                  reason: 'Iteration $i: Label "$key" with special characters should be preserved',
                );

                expect(
                  host.labels[key],
                  equals(targetLabels[key]),
                  reason: 'Iteration $i: Label value for "$key" should match exactly',
                );
              }
            },
          );

          reset(mockApiClient);
        }
      },
    );

    // Property: Duplicate instances in targets should result in multiple hosts
    test(
      'for any list of targets with duplicate instances, '
      'each target should result in a separate host (even with same instance)',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = faker.internet.httpsUrl();

          // Generate targets with duplicate instances
          final duplicateInstance = '${faker.internet.ipv4Address()}:9100';
          final targetCount = random.nextInt(5) + 2; // 2 to 6 targets

          final targets = List.generate(targetCount, (index) {
            return {
              'labels': {
                'instance': duplicateInstance, // Same instance
                'job': 'job_$index', // Different jobs
                'replica': 'replica_$index',
              },
              'health': 'up',
            };
          });

          // Mock API response
          when(mockApiClient.getTargets(serverUrl))
              .thenAnswer((_) async => Right(targets));

          // Fetch hosts
          final result = await repository.fetchHostsFromPrometheus(serverUrl);

          expect(result.isRight(), isTrue);

          result.fold(
            (failure) => fail('Should not return failure'),
            (fetchedHosts) {
              // Should have one host per target
              expect(
                fetchedHosts.length,
                equals(targetCount),
                reason: 'Iteration $i: Each target should result in a host, even with duplicate instances',
              );

              // All hosts should have the same instance
              for (final host in fetchedHosts) {
                expect(
                  host.instance,
                  equals(duplicateInstance),
                  reason: 'Iteration $i: All hosts should have the duplicate instance',
                );
              }

              // But different IDs
              final ids = fetchedHosts.map((h) => h.id).toSet();
              expect(
                ids.length,
                equals(targetCount),
                reason: 'Iteration $i: All hosts should have unique IDs',
              );
            },
          );

          reset(mockApiClient);
        }
      },
    );
  });
}
