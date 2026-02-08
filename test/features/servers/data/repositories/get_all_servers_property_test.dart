import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:hive/hive.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/server_repository.dart';

@GenerateMocks([PrometheusApiClient])
import 'get_all_servers_property_test.mocks.dart';

void main() {
  group('Property Test: Get All Servers', () {
    late ServerRepository repository;
    late LocalStorageService storageService;
    late MockPrometheusApiClient mockApiClient;
    late Box serversBox;
    late Box hostsBox;
    late Box settingsBox;
    late Box metricsCacheBox;
    final faker = Faker();
    final random = Random();

    setUp(() async {
      // Initialize Hive for testing
      Hive.init('./test/hive_get_servers_test_data');
      
      // Register adapters if not already registered
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrometheusServerModelAdapter());
      }

      // Open test boxes with unique names
      serversBox = await Hive.openBox('get_servers_test_servers_${random.nextInt(100000)}');
      hostsBox = await Hive.openBox('get_servers_test_hosts_${random.nextInt(100000)}');
      settingsBox = await Hive.openBox('get_servers_test_settings_${random.nextInt(100000)}');
      metricsCacheBox = await Hive.openBox('get_servers_test_metrics_cache_${random.nextInt(100000)}');

      // Create storage service with test boxes
      storageService = LocalStorageService(
        serversBox: serversBox,
        hostsBox: hostsBox,
        settingsBox: settingsBox,
        metricsCacheBox: metricsCacheBox,
      );

      // Create mock API client
      mockApiClient = MockPrometheusApiClient();

      // Create repository
      repository = ServerRepository(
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

    // Feature: prometheus-mobile-monitor, Property 6: Получение всех серверов
    // **Validates: Requirements 2.6**
    test(
      'for any storage state with N servers, '
      'requesting the list of servers should return exactly N servers',
      () async {
        // Run property test 100 times with different server counts
        for (int i = 0; i < 100; i++) {
          // Generate random number of servers (0 to 15)
          final serverCount = random.nextInt(16);
          
          // Generate random server data
          final servers = List.generate(
            serverCount,
            (index) {
              // Generate random availability status
              final isAvailable = random.nextBool();
              
              // Generate random lastChecked (50% chance of being null)
              final lastChecked = random.nextBool()
                  ? faker.date.dateTime(minYear: 2020, maxYear: 2024)
                  : null;
              
              return PrometheusServerModel(
                id: faker.guid.guid(),
                url: faker.internet.httpsUrl(),
                name: faker.company.name(),
                isAvailable: isAvailable,
                lastChecked: lastChecked,
              );
            },
          );

          // Save N servers to storage
          await storageService.saveServers(servers);

          // Request the list of servers
          final result = await repository.getServers();

          // Verify the result is successful
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: getServers should return Right',
          );

          // Extract the server list
          final loadedServers = result.getOrElse(() => []);

          // Property: Should return exactly N servers
          expect(
            loadedServers.length,
            equals(serverCount),
            reason: 'Iteration $i: Should return exactly $serverCount servers',
          );

          // Verify all server IDs are present
          for (final originalServer in servers) {
            final found = loadedServers.any((s) => s.id == originalServer.id);
            expect(
              found,
              isTrue,
              reason: 'Iteration $i: Server with id ${originalServer.id} should be present',
            );
          }

          // Verify no duplicate servers
          final uniqueIds = loadedServers.map((s) => s.id).toSet();
          expect(
            uniqueIds.length,
            equals(loadedServers.length),
            reason: 'Iteration $i: All server IDs should be unique',
          );

          // Clear storage for next iteration
          await storageService.saveServers([]);
        }
      },
    );

    // Additional property: Empty storage should return empty list
    test(
      'for empty storage (N=0), '
      'requesting the list of servers should return an empty list',
      () async {
        for (int i = 0; i < 100; i++) {
          // Ensure storage is empty
          await storageService.saveServers([]);

          // Request the list of servers
          final result = await repository.getServers();

          // Verify the result is successful
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: getServers should return Right even for empty storage',
          );

          // Extract the server list
          final loadedServers = result.getOrElse(() => []);

          // Property: Should return exactly 0 servers
          expect(
            loadedServers.length,
            equals(0),
            reason: 'Iteration $i: Should return empty list for empty storage',
          );

          expect(
            loadedServers,
            isEmpty,
            reason: 'Iteration $i: List should be empty',
          );
        }
      },
    );

    // Property: getServers should not modify storage
    test(
      'for any storage state with N servers, '
      'calling getServers multiple times should always return the same N servers '
      'without modifying storage',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate random number of servers (1 to 10)
          final serverCount = random.nextInt(10) + 1;
          
          // Generate random server data
          final servers = List.generate(
            serverCount,
            (index) => PrometheusServerModel(
              id: faker.guid.guid(),
              url: faker.internet.httpsUrl(),
              name: faker.company.name(),
              isAvailable: random.nextBool(),
              lastChecked: random.nextBool() ? faker.date.dateTime() : null,
            ),
          );

          // Save servers to storage
          await storageService.saveServers(servers);

          // Call getServers multiple times
          final result1 = await repository.getServers();
          final result2 = await repository.getServers();
          final result3 = await repository.getServers();

          // All calls should succeed
          expect(result1.isRight(), isTrue, reason: 'Iteration $i: First call should succeed');
          expect(result2.isRight(), isTrue, reason: 'Iteration $i: Second call should succeed');
          expect(result3.isRight(), isTrue, reason: 'Iteration $i: Third call should succeed');

          // Extract server lists
          final servers1 = result1.getOrElse(() => []);
          final servers2 = result2.getOrElse(() => []);
          final servers3 = result3.getOrElse(() => []);

          // All calls should return the same count
          expect(
            servers1.length,
            equals(serverCount),
            reason: 'Iteration $i: First call should return $serverCount servers',
          );
          expect(
            servers2.length,
            equals(serverCount),
            reason: 'Iteration $i: Second call should return $serverCount servers',
          );
          expect(
            servers3.length,
            equals(serverCount),
            reason: 'Iteration $i: Third call should return $serverCount servers',
          );

          // All calls should return the same server IDs
          final ids1 = servers1.map((s) => s.id).toSet();
          final ids2 = servers2.map((s) => s.id).toSet();
          final ids3 = servers3.map((s) => s.id).toSet();

          expect(
            ids1,
            equals(ids2),
            reason: 'Iteration $i: First and second calls should return same server IDs',
          );
          expect(
            ids2,
            equals(ids3),
            reason: 'Iteration $i: Second and third calls should return same server IDs',
          );

          // Clear storage for next iteration
          await storageService.saveServers([]);
        }
      },
    );

    // Property: getServers should preserve all server properties
    test(
      'for any list of servers in storage, '
      'getServers should return servers with all properties intact',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate random number of servers (1 to 8)
          final serverCount = random.nextInt(8) + 1;
          
          // Generate random server data with various property combinations
          final servers = List.generate(
            serverCount,
            (index) {
              return PrometheusServerModel(
                id: faker.guid.guid(),
                url: faker.internet.httpsUrl(),
                name: faker.company.name(),
                isAvailable: random.nextBool(),
                lastChecked: random.nextBool() ? faker.date.dateTime() : null,
              );
            },
          );

          // Save servers to storage
          await storageService.saveServers(servers);

          // Get servers from repository
          final result = await repository.getServers();
          final loadedServers = result.getOrElse(() => []);

          // Verify all properties are preserved for each server
          for (final originalServer in servers) {
            final loadedServer = loadedServers.firstWhere(
              (s) => s.id == originalServer.id,
              orElse: () => throw Exception('Server ${originalServer.id} not found'),
            );

            expect(
              loadedServer.id,
              equals(originalServer.id),
              reason: 'Iteration $i: Server ID should be preserved',
            );
            expect(
              loadedServer.url,
              equals(originalServer.url),
              reason: 'Iteration $i: Server URL should be preserved',
            );
            expect(
              loadedServer.name,
              equals(originalServer.name),
              reason: 'Iteration $i: Server name should be preserved',
            );
            expect(
              loadedServer.isAvailable,
              equals(originalServer.isAvailable),
              reason: 'Iteration $i: Server availability should be preserved',
            );

            // Handle DateTime comparison
            if (originalServer.lastChecked != null) {
              expect(
                loadedServer.lastChecked,
                isNotNull,
                reason: 'Iteration $i: lastChecked should not be null',
              );
              expect(
                loadedServer.lastChecked!.millisecondsSinceEpoch,
                equals(originalServer.lastChecked!.millisecondsSinceEpoch),
                reason: 'Iteration $i: lastChecked timestamp should be preserved',
              );
            } else {
              expect(
                loadedServer.lastChecked,
                isNull,
                reason: 'Iteration $i: lastChecked should be null',
              );
            }
          }

          // Clear storage for next iteration
          await storageService.saveServers([]);
        }
      },
    );

    // Property: getServers should return servers in consistent order
    test(
      'for any list of servers in storage, '
      'multiple calls to getServers should return servers in the same order',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate random number of servers (2 to 10)
          final serverCount = random.nextInt(9) + 2;
          
          // Generate random server data
          final servers = List.generate(
            serverCount,
            (index) => PrometheusServerModel(
              id: 'server_$index',
              url: faker.internet.httpsUrl(),
              name: faker.company.name(),
              isAvailable: random.nextBool(),
              lastChecked: random.nextBool() ? faker.date.dateTime() : null,
            ),
          );

          // Save servers to storage
          await storageService.saveServers(servers);

          // Get servers multiple times
          final result1 = await repository.getServers();
          final result2 = await repository.getServers();
          final result3 = await repository.getServers();

          final servers1 = result1.getOrElse(() => []);
          final servers2 = result2.getOrElse(() => []);
          final servers3 = result3.getOrElse(() => []);

          // Extract ID sequences
          final ids1 = servers1.map((s) => s.id).toList();
          final ids2 = servers2.map((s) => s.id).toList();
          final ids3 = servers3.map((s) => s.id).toList();

          // Verify order is consistent across calls
          expect(
            ids1,
            equals(ids2),
            reason: 'Iteration $i: First and second calls should return same order',
          );
          expect(
            ids2,
            equals(ids3),
            reason: 'Iteration $i: Second and third calls should return same order',
          );

          // Clear storage for next iteration
          await storageService.saveServers([]);
        }
      },
    );

    // Property: getServers with large number of servers
    test(
      'for storage with a large number of servers (up to 100), '
      'getServers should return all servers correctly',
      () async {
        // Test with progressively larger server counts
        final testCounts = [10, 25, 50, 75, 100];
        
        for (final serverCount in testCounts) {
          // Generate large list of servers
          final servers = List.generate(
            serverCount,
            (index) => PrometheusServerModel(
              id: 'server_$index',
              url: 'https://prometheus-$index.example.com',
              name: 'Server $index',
              isAvailable: random.nextBool(),
              lastChecked: random.nextBool() ? faker.date.dateTime() : null,
            ),
          );

          // Save servers to storage
          await storageService.saveServers(servers);

          // Get servers from repository
          final result = await repository.getServers();

          // Verify success
          expect(
            result.isRight(),
            isTrue,
            reason: 'getServers should succeed with $serverCount servers',
          );

          final loadedServers = result.getOrElse(() => []);

          // Verify count
          expect(
            loadedServers.length,
            equals(serverCount),
            reason: 'Should return all $serverCount servers',
          );

          // Verify all IDs are present
          final loadedIds = loadedServers.map((s) => s.id).toSet();
          final originalIds = servers.map((s) => s.id).toSet();
          
          expect(
            loadedIds,
            equals(originalIds),
            reason: 'All server IDs should be present for $serverCount servers',
          );

          // Clear storage for next iteration
          await storageService.saveServers([]);
        }
      },
    );
  });
}
